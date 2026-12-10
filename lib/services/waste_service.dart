import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../constants/ingredient_options.dart';
import '../models/ingredient.dart';
import '../models/waste_data.dart';
import 'ingredient_service.dart' show ServiceException;
import 'company_service.dart';

class WasteService {
  WasteService._();
  static final WasteService instance = WasteService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('wastes');
  CollectionReference<Map<String, dynamic>> get _ingredientsCol =>
      _db.collection('ingredients');

  bool _syncingExpired = false;

  /// Stream seluruh data waste diurutkan dari yang terbaru.
  Stream<List<WasteItem>> watchAll() =>
      CompanyService.instance.scope(_col).snapshots().map((s) {
        final list = s.docs.map(WasteItem.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  /// Catat waste manual (hanya untuk keterangan 'Rusak' atau 'Tumpah').
  /// Mengurangi stok batch & totalStock bahan secara atomik dalam transaksi.
  Future<String> addManualWaste({
    required Ingredient ingredient,
    required Batch batch,
    required double quantity,
    required String reason,
    required String photoUrl,
  }) async {
    if (reason != 'Rusak' && reason != 'Tumpah') {
      throw ServiceException(
        'Pencatatan manual hanya untuk bahan Rusak atau Tumpah.',
      );
    }
    if (quantity <= 0) {
      throw ServiceException('Jumlah waste harus lebih dari 0.');
    }
    if (photoUrl.trim().isEmpty) {
      throw ServiceException('Foto bukti wajib dilampirkan.');
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw ServiceException('Sesi login berakhir, masuk lagi.');
    }

    final baseQty = (quantity * ingredient.unit.factor).round();
    if (baseQty <= 0) {
      throw ServiceException('Jumlah waste terlalu kecil.');
    }

    try {
      final me = await _db.collection('users').doc(uid).get();
      final userName = (me.data()?['name'] as String?) ?? 'Kitchen Staff';

      final ingRef = _ingredientsCol.doc(ingredient.id);
      final batchRef = ingRef.collection('batches').doc(batch.id);
      final wasteRef = _col.doc();

      // Ambil daftar batch aktif sebelum transaksi agar nearestExpiry bisa dihitung akurat.
      final activeBatchSnaps = await ingRef
          .collection('batches')
          .where('quantity', isGreaterThan: 0)
          .get();

      await _db.runTransaction((tx) async {
        final ingSnap = await tx.get(ingRef);
        if (!ingSnap.exists) {
          throw ServiceException('Bahan tidak ditemukan.');
        }

        final batchSnap = await tx.get(batchRef);
        if (!batchSnap.exists) {
          throw ServiceException('Batch persediaan tidak ditemukan.');
        }

        final currentBatchQty =
        (batchSnap.data()?['quantity'] as num? ?? 0).toInt();
        if (baseQty > currentBatchQty) {
          throw ServiceException('Jumlah melebihi stok batch.');
        }

        // Baca semua batch aktif lain di dalam transaksi untuk hitung total & nearestExpiry.
        final otherSnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final doc in activeBatchSnaps.docs) {
          if (doc.id == batch.id) continue;
          otherSnaps.add(await tx.get(doc.reference));
        }

        final newBatchQty = currentBatchQty - baseQty;
        var newTotalStock = newBatchQty;
        DateTime? nearestExpiry = newBatchQty > 0
            ? (batchSnap.data()?['expiryDate'] as Timestamp?)?.toDate()
            : null;

        for (final s in otherSnaps) {
          final q = (s.data()?['quantity'] as num? ?? 0).toInt();
          if (q <= 0) continue;
          newTotalStock += q;
          final exp = (s.data()?['expiryDate'] as Timestamp?)?.toDate();
          if (exp != null &&
              (nearestExpiry == null || exp.isBefore(nearestExpiry))) {
            nearestExpiry = exp;
          }
        }

        tx.update(batchRef, {'quantity': newBatchQty});
        tx.update(ingRef, {
          'totalStock': newTotalStock,
          if (nearestExpiry != null)
            'nearestExpiry': Timestamp.fromDate(nearestExpiry)
          else
            'nearestExpiry': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        tx.set(wasteRef, {
          'ownerId': CompanyService.instance.id,
          'ingredientId': ingredient.id,
          'ingredientName': ingredient.name,
          'categoryKey': ingredient.categoryKey,
          'unitKey': ingredient.unitKey,
          'batchId': batch.id,
          'batchNumber': batch.batchNumber,
          'batchLabel': batch.label,
          'quantity': baseQty,
          'reason': reason,
          'photoUrl': photoUrl,
          'createdBy': uid,
          'createdByName': userName,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      return wasteRef.id;
    } on ServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal mencatat waste: ${e.message ?? e.code}');
    }
  }

  /// Otomatis memindahkan batch yang sudah kadaluwarsa (expiryDate < hari ini)
  /// menjadi record waste dengan alasan 'Expired' dan mengosongkan stok batch tersebut.
  /// Idempoten menggunakan ID dokumen deterministik `exp_{ingredientId}_{batchId}`.
  Future<int> syncExpiredBatches() async {
    if (_syncingExpired) return 0;
    if (FirebaseAuth.instance.currentUser == null) return 0;

    _syncingExpired = true;
    var recorded = 0;

    try {
      final now = DateTime.now();
      final startOfToday = DateTime(now.year, now.month, now.day);

      // Hanya bahan milik perusahaan ini. Filter stok > 0 dilakukan di sini
      // (bukan di query) supaya tidak butuh indeks komposit tambahan.
      final ingSnaps = await CompanyService.instance
          .scope(_ingredientsCol)
          .where('isActive', isEqualTo: true)
          .get();

      for (final ingDoc in ingSnaps.docs) {
        final ingData = ingDoc.data();
        if (((ingData['totalStock'] as num?) ?? 0) <= 0) continue;
        final nearest = (ingData['nearestExpiry'] as Timestamp?)?.toDate();
        // Jika nearestExpiry masih >= hari ini, berarti belum ada batch expired.
        if (nearest != null && !nearest.isBefore(startOfToday)) continue;

        final batchSnaps = await ingDoc.reference
            .collection('batches')
            .where('quantity', isGreaterThan: 0)
            .get();

        final expiredDocs = batchSnaps.docs.where((b) {
          final exp = (b.data()['expiryDate'] as Timestamp?)?.toDate();
          return exp != null && exp.isBefore(startOfToday);
        }).toList();

        if (expiredDocs.isEmpty) continue;

        await _db.runTransaction((tx) async {
          final freshIng = await tx.get(ingDoc.reference);
          if (!freshIng.exists) return;

          final freshData = freshIng.data()!;
          final unit = unitByKey((freshData['unitKey'] as String?) ?? 'pcs');
          final freshBatches = <DocumentSnapshot<Map<String, dynamic>>>[];
          for (final b in batchSnaps.docs) {
            freshBatches.add(await tx.get(b.reference));
          }

          var newTotalStock = 0;
          DateTime? newNearest;
          final toWaste = <DocumentSnapshot<Map<String, dynamic>>>[];

          for (final b in freshBatches) {
            final bData = b.data();
            if (bData == null) continue;
            final qty = (bData['quantity'] as num? ?? 0).toInt();
            if (qty <= 0) continue;

            final exp = (bData['expiryDate'] as Timestamp?)?.toDate();
            if (exp != null && exp.isBefore(startOfToday)) {
              toWaste.add(b);
            } else {
              newTotalStock += qty;
              if (exp != null &&
                  (newNearest == null || exp.isBefore(newNearest))) {
                newNearest = exp;
              }
            }
          }

          if (toWaste.isEmpty) return;

          final uid = FirebaseAuth.instance.currentUser?.uid;
          for (final b in toWaste) {
            final bData = b.data()!;
            final qty = (bData['quantity'] as num? ?? 0).toInt();
            final batchNum = (bData['batchNumber'] as num? ?? 0).toInt();
            final batchLabel = 'Batch ${batchNum.toString().padLeft(2, '0')}';

            tx.update(b.reference, {'quantity': 0});

            final wasteRef = _col.doc('exp_${ingDoc.id}_${b.id}');
            tx.set(wasteRef, {
              'ownerId': CompanyService.instance.id,
              'ingredientId': ingDoc.id,
              'ingredientName': (freshData['name'] as String?) ?? '',
              'categoryKey': (freshData['categoryKey'] as String?) ?? 'lainnya',
              'unitKey': unit.key,
              'batchId': b.id,
              'batchNumber': batchNum,
              'batchLabel': batchLabel,
              'quantity': qty,
              'reason': 'Expired',
              'photoUrl': null,
              'createdBy': uid ?? 'system',
              'createdByName': 'Sistem',
              'createdAt': FieldValue.serverTimestamp(),
            });
            recorded++;
          }

          tx.update(ingDoc.reference, {
            'totalStock': newTotalStock,
            if (newNearest != null)
              'nearestExpiry': Timestamp.fromDate(newNearest)
            else
              'nearestExpiry': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
      }
    } catch (e) {
      debugPrint('Gagal sinkronisasi batch expired: $e');
    } finally {
      _syncingExpired = false;
    }

    return recorded;
  }
}
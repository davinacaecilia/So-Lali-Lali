import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../constants/ingredient_options.dart';
import '../models/ingredient.dart';
import '../models/opname_data.dart';
import 'ingredient_service.dart' show ServiceException;
import 'company_service.dart';

class OpnameService {
  OpnameService._();
  static final OpnameService instance = OpnameService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('opnames');
  CollectionReference<Map<String, dynamic>> get _ingredientsCol =>
      _db.collection('ingredients');

  String? _cachedUid;
  String? _cachedUserName;

  Future<String?> currentUserName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    if (_cachedUid == uid && _cachedUserName != null) {
      return _cachedUserName;
    }
    final me = await _db.collection('users').doc(uid).get();
    final name = (me.data()?['name'] as String?)?.trim();
    _cachedUid = uid;
    _cachedUserName = (name != null && name.isNotEmpty) ? name : null;
    return _cachedUserName;
  }

  Stream<List<OpnameSession>> watchAll() =>
      CompanyService.instance.scope(_col).snapshots().map((s) {
        final list = s.docs.map(OpnameSession.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  Stream<OpnameSession?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? OpnameSession.fromDoc(d) : null);

  /// Menghitung rentang minggu berjalan (Senin s/d Minggu) berdasarkan [date].
  static (DateTime monday, DateTime sunday) weekRangeFor(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    final sunday = monday.add(const Duration(days: 6));
    return (monday, sunday);
  }

  /// Memastikan sesi opname mingguan (Senin–Minggu) untuk minggu ini sudah ada.
  /// Jika belum ada, otomatis membuat satu sesi draft baru berisi seluruh bahan aktif.
  /// Mengembalikan ID dokumen sesi minggu ini, atau `null` jika belum ada bahan aktif.
  Future<String?> ensureCurrentWeekSession() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    try {
      final (monday, sunday) = weekRangeFor(DateTime.now());
      await CompanyService.instance.ensureLoaded();
      if (!CompanyService.instance.ready) return null;

      final weekKey =
          'week_${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
      final docId = CompanyService.instance.prefixed(weekKey);
      final docRef = _col.doc(docId);

      final existing = await docRef.get();
      if (existing.exists) return docId;

      // Cegah duplikasi jika sesi minggu berjalan sudah ada (termasuk ID lama
      // tanpa prefix ownerId atau perbedaan zona waktu).
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final companySessions = await CompanyService.instance.scope(_col).get();
      for (final d in companySessions.docs) {
        final data = d.data();
        final start = (data['startDate'] as Timestamp?)?.toDate().toLocal();
        final end = (data['endDate'] as Timestamp?)?.toDate().toLocal();
        if (start == null || end == null) continue;
        final startDay = DateTime(start.year, start.month, start.day);
        final endDay = DateTime(end.year, end.month, end.day);
        if (!today.isBefore(startDay) && !today.isAfter(endDay)) {
          return d.id;
        }
      }

      final ingSnap =
      await CompanyService.instance.scope(_ingredientsCol).get();
      final activeIngredients = ingSnap.docs
          .map(Ingredient.fromDoc)
          .where((i) => i.isActive)
          .toList();

      if (activeIngredients.isEmpty) return null;

      final me = await _db.collection('users').doc(uid).get();
      final userName = (me.data()?['name'] as String?) ?? 'Staff';

      final items = activeIngredients
          .map(
            (i) => OpnameLineItem(
          ingredientId: i.id,
          code: i.code,
          name: i.name,
          categoryKey: i.categoryKey,
          unitKey: i.unitKey,
          systemStock: i.totalStock,
        ).toMap(),
      )
          .toList();

      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (snap.exists) return;
        tx.set(docRef, {
          'ownerId': CompanyService.instance.id,
          'title': 'Opname Mingguan',
          'startDate': Timestamp.fromDate(monday),
          'endDate': Timestamp.fromDate(sunday),
          'status': 'draft',
          'items': items,
          'createdBy': uid,
          'createdByName': userName,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      return docId;
    } on FirebaseException catch (e) {
      throw ServiceException(
        'Gagal menyiapkan opname mingguan: ${e.message ?? e.code}',
      );
    }
  }

  /// Menyimpan hasil hitung fisik satu bahan ke dalam draft sesi opname.
  Future<void> savePhysicalCount({
    required String sessionId,
    required String ingredientId,
    required int? physicalStock,
  }) async {
    try {
      final docRef = _col.doc(sessionId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw ServiceException('Sesi opname tidak ditemukan.');
        }
        final session = OpnameSession.fromDoc(snap);
        if (session.status != OpnameStatus.draft) {
          throw ServiceException(
            'Sesi opname sudah dikirim dan tidak dapat diubah.',
          );
        }

        final updatedItems = session.items
            .map(
              (item) => item.ingredientId == ingredientId
              ? item
              .copyWith(
            physicalStock: physicalStock,
            clearPhysical: physicalStock == null,
          )
              .toMap()
              : item.toMap(),
        )
            .toList();

        tx.update(docRef, {'items': updatedItems});
      });
    } on ServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceException(
        'Gagal menyimpan stok fisik: ${e.message ?? e.code}',
      );
    }
  }

  /// Mengirim hasil opname ke Owner untuk ditinjau.
  Future<void> submitOpname(String sessionId, {String? photoUrl}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw ServiceException('Sesi login berakhir, silakan masuk lagi.');
    }

    try {
      final me = await _db.collection('users').doc(uid).get();
      final userName = (me.data()?['name'] as String?) ?? 'Purchasing';
      final docRef = _col.doc(sessionId);

      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw ServiceException('Sesi opname tidak ditemukan.');
        }
        final session = OpnameSession.fromDoc(snap);
        if (session.status != OpnameStatus.draft) {
          throw ServiceException('Hasil opname ini sudah pernah dikirim.');
        }
        if (session.totalCount == 0 || session.countedCount < session.totalCount) {
          throw ServiceException(
            'Semua bahan (${session.totalCount}) wajib diisi sebelum mengirim hasil opname.',
          );
        }

        tx.update(docRef, {
          'status': 'menunggu',
          'submittedBy': uid,
          'submittedByName': userName,
          'submittedAt': FieldValue.serverTimestamp(),
          'note': FieldValue.delete(),
          if (photoUrl != null && photoUrl.isNotEmpty) 'photoUrl': photoUrl,
        });
      });
    } on ServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceException(
        'Gagal mengirim hasil opname: ${e.message ?? e.code}',
      );
    }
  }

  /// Owner menyetujui hasil opname dan memperbarui stok bahan di Firestore.
  Future<void> approveOpname(String sessionId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw ServiceException('Sesi login berakhir, silakan masuk lagi.');
    }

    try {
      final me = await _db.collection('users').doc(uid).get();
      final userName = (me.data()?['name'] as String?) ?? 'Owner';
      final docRef = _col.doc(sessionId);

      // Ambil sesi & batch aktif terlebih dahulu agar seluruh read di transaksi
      // dapat dijalankan sebelum write.
      final preSnap = await docRef.get();
      if (!preSnap.exists) {
        throw ServiceException('Sesi opname tidak ditemukan.');
      }
      final preSession = OpnameSession.fromDoc(preSnap);
      if (preSession.status != OpnameStatus.menunggu) {
        throw ServiceException('Sesi opname ini sudah diverifikasi.');
      }

      final countedItems = preSession.items
          .where((e) => e.physicalStock != null && e.ingredientId.isNotEmpty)
          .toList();

      final preBatchRefs = <String, List<DocumentReference<Map<String, dynamic>>>>{};
      for (final item in countedItems) {
        final q = await _ingredientsCol
            .doc(item.ingredientId)
            .collection('batches')
            .where('quantity', isGreaterThan: 0)
            .get();
        preBatchRefs[item.ingredientId] = q.docs.map((d) => d.reference).toList();
      }

      await _db.runTransaction((tx) async {
        // Phase 1: Semua tx.get
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw ServiceException('Sesi opname tidak ditemukan.');
        }
        final session = OpnameSession.fromDoc(snap);
        if (session.status != OpnameStatus.menunggu) {
          throw ServiceException('Sesi opname ini sudah diverifikasi.');
        }

        final ingSnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
        final batchSnaps = <String, List<DocumentSnapshot<Map<String, dynamic>>>>{};

        for (final item in session.items) {
          if (item.physicalStock == null || item.ingredientId.isEmpty) continue;
          final ingRef = _ingredientsCol.doc(item.ingredientId);
          ingSnaps[item.ingredientId] = await tx.get(ingRef);

          final refs = preBatchRefs[item.ingredientId] ?? const [];
          final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
          for (final r in refs) {
            snaps.add(await tx.get(r));
          }
          batchSnaps[item.ingredientId] = snaps;
        }

        // Phase 2: Semua tx.update / tx.set
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);

        for (final item in session.items) {
          if (item.physicalStock == null || item.ingredientId.isEmpty) continue;
          final ingSnap = ingSnaps[item.ingredientId];
          if (ingSnap == null || !ingSnap.exists) continue;

          final ingData = ingSnap.data()!;
          final currentTotal = (ingData['totalStock'] as num? ?? 0).toInt();
          final target = item.physicalStock!;
          if (target == currentTotal) continue;

          final ingRef = _ingredientsCol.doc(item.ingredientId);
          final batches = [...(batchSnaps[item.ingredientId] ?? const <DocumentSnapshot<Map<String, dynamic>>>[])];
          // Urutkan FEFO (expiryDate paling dekat di awal).
          batches.sort((a, b) {
            final ea = (a.data()?['expiryDate'] as Timestamp?)?.toDate();
            final eb = (b.data()?['expiryDate'] as Timestamp?)?.toDate();
            if (ea == null && eb == null) return 0;
            if (ea == null) return 1;
            if (eb == null) return -1;
            return ea.compareTo(eb);
          });

          DateTime? nearestExpiry;
          int? nextBatchCounter;

          if (target < currentTotal) {
            var remaining = currentTotal - target;
            for (final bSnap in batches) {
              final bQty = (bSnap.data()?['quantity'] as num? ?? 0).toInt();
              if (bQty <= 0) continue;
              final deduct = remaining < bQty ? remaining : bQty;
              final newQty = bQty - deduct;
              remaining -= deduct;
              if (deduct > 0) {
                tx.update(bSnap.reference, {'quantity': newQty});
              }
              if (newQty > 0) {
                final exp = (bSnap.data()?['expiryDate'] as Timestamp?)?.toDate();
                if (exp != null && (nearestExpiry == null || exp.isBefore(nearestExpiry))) {
                  nearestExpiry = exp;
                }
              }
            }
          } else {
            final toAdd = target - currentTotal;
            final nonZero = batches.where((b) => (b.data()?['quantity'] as num? ?? 0).toInt() > 0).toList();
            if (nonZero.isNotEmpty) {
              final latest = nonZero.last;
              final latestQty = (latest.data()?['quantity'] as num? ?? 0).toInt();
              tx.update(latest.reference, {'quantity': latestQty + toAdd});
              for (final bSnap in nonZero) {
                final exp = (bSnap.data()?['expiryDate'] as Timestamp?)?.toDate();
                if (exp != null && (nearestExpiry == null || exp.isBefore(nearestExpiry))) {
                  nearestExpiry = exp;
                }
              }
            } else {
              final next = ((ingData['batchCounter'] as num?) ?? 0).toInt() + 1;
              nextBatchCounter = next;
              final expiry = addShelfLife(
                today,
                ((ingData['shelfLifeValue'] as num?) ?? 0).toInt(),
                (ingData['shelfLifeUnit'] as String?) ?? 'hari',
              );
              nearestExpiry = expiry;
              tx.set(ingRef.collection('batches').doc(), {
                'batchNumber': next,
                'quantity': toAdd,
                'initialQuantity': toAdd,
                'expiryDate': Timestamp.fromDate(expiry),
                'receivedAt': FieldValue.serverTimestamp(),
              });
            }
          }

          tx.update(ingRef, {
            'totalStock': target,
            if (nextBatchCounter != null) 'batchCounter': nextBatchCounter,
            if (nearestExpiry != null)
              'nearestExpiry': Timestamp.fromDate(nearestExpiry)
            else
              'nearestExpiry': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.update(docRef, {
          'status': 'selesai',
          'reviewedBy': uid,
          'reviewedByName': userName,
          'reviewedAt': FieldValue.serverTimestamp(),
        });
      });
    } on ServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceException(
        'Gagal menyetujui opname: ${e.message ?? e.code}',
      );
    }
  }

  /// Owner menolak hasil opname (stok bahan tidak diubah).
  Future<void> rejectOpname(String sessionId, {String? note}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw ServiceException('Sesi login berakhir, silakan masuk lagi.');
    }

    try {
      final me = await _db.collection('users').doc(uid).get();
      final userName = (me.data()?['name'] as String?) ?? 'Owner';
      final docRef = _col.doc(sessionId);

      await _db.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (!snap.exists) {
          throw ServiceException('Sesi opname tidak ditemukan.');
        }
        final session = OpnameSession.fromDoc(snap);
        if (session.status != OpnameStatus.menunggu) {
          throw ServiceException('Sesi opname ini sudah diverifikasi.');
        }

        final trimmed = note?.trim() ?? '';
        tx.update(docRef, {
          'status': 'draft',
          'reviewedBy': uid,
          'reviewedByName': userName,
          'reviewedAt': FieldValue.serverTimestamp(),
          if (trimmed.isNotEmpty) 'note': trimmed,
        });
      });
    } on ServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceException(
        'Gagal menolak opname: ${e.message ?? e.code}',
      );
    }
  }
}
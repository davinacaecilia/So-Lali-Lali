import 'package:cloud_firestore/cloud_firestore.dart';

import 'ingredient_service.dart' show ServiceException;
import 'company_service.dart';

/// Status transaksi yang tersimpan di Firestore (field `status`).
class TrxStatus {
  static const diproses = 'diproses';
  static const selesai = 'selesai';
  static const dibatalkan = 'dibatalkan';
}

/// Alasan pembatalan (field `cancelReason`). Label ada di kasir_model.dart.
class CancelReason {
  static const belumDimasak = 'belum_dimasak';
  static const sudahDimasak = 'sudah_dimasak';
}

/// Kebutuhan bahan untuk satu transaksi (dalam satuan dasar: g / ml / pcs).
class StockNeed {
  final String ingredientId;
  final String name;
  final int qty;
  const StockNeed(this.ingredientId, this.name, this.qty);
}

class CreatedTrx {
  final String id;
  final String code;
  const CreatedTrx(this.id, this.code);
}

/// Koleksi `transactions`:
///   code, createdAt, cashierId, cashierName, paymentMethod,
///   status (diproses | selesai | dibatalkan), cancelReason?,
///   total, itemCount,
///   items: [{menuId, code, name, price, qty, photoUrl?}]
///   stockUsage: [{ingredientId, name, qty}]   // stok yang terpakai
///
/// Nomor urut harian ada di `counters/trx-yyMMdd` -> {last: n}.
class TransactionService {
  TransactionService._();
  static final TransactionService instance = TransactionService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('transactions');

  // ---------- BACA ----------

  /// Transaksi terbaru lebih dulu. Dibatasi supaya ringan.
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> watchRecent({
    int limit = 300,
  }) =>
      _col
          .where('ownerId', isEqualTo: CompanyService.instance.id)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => s.docs);

  // ---------- TULIS ----------

  /// Simpan transaksi baru (status awal: diproses) DAN kurangi stok bahan,
  /// semuanya dalam satu transaksi Firestore (berhasil semua atau batal semua).
  ///
  /// - Kode `TRX-yyMMdd-nnn` dibuat atomik lewat counter harian.
  /// - Stok dikurangi dari batch yang kedaluwarsanya paling dekat (FEFO).
  /// - Kalau stok salah satu bahan tidak cukup, transaksi ditolak.
  Future<CreatedTrx> create({
    required List<Map<String, dynamic>> items,
    required String paymentMethod,
    required int total,
    required int itemCount,
    required String cashierId,
    required String cashierName,
    String? customerName,
    List<StockNeed> needs = const [],
  }) async {
    if (items.isEmpty) throw ServiceException('Keranjang masih kosong.');

    final now = DateTime.now();
    final dayKey = '${(now.year % 100).toString().padLeft(2, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}';
    final counterRef = _db.collection('counters').doc(CompanyService.instance.counterId('trx-$dayKey'));
    final ref = _col.doc();
    var code = '';

    try {
      // 1) Cari batch kandidat per bahan (query tidak boleh di dalam
      //    transaksi). Urut kedaluwarsa terdekat; batch kosong dilewati.
      final ingRefs = <String, DocumentReference<Map<String, dynamic>>>{};
      final batchRefs = <String, List<DocumentReference<Map<String, dynamic>>>>{};
      for (final n in needs) {
        final ing = _db.collection('ingredients').doc(n.ingredientId);
        ingRefs[n.ingredientId] = ing;
        final snap = await ing.collection('batches').orderBy('expiryDate').get();
        batchRefs[n.ingredientId] = snap.docs
            .where((d) => ((d.data()['quantity'] as num?) ?? 0) > 0)
            .map((d) => d.reference)
            .toList();
      }

      await _db.runTransaction((tx) async {
        // 2) SEMUA pembacaan dulu (aturan Firestore: baca sebelum tulis).
        final counter = await tx.get(counterRef);

        final ingSnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
        final batchSnaps =
        <String, List<DocumentSnapshot<Map<String, dynamic>>>>{};
        for (final n in needs) {
          ingSnaps[n.ingredientId] = await tx.get(ingRefs[n.ingredientId]!);
          final list = <DocumentSnapshot<Map<String, dynamic>>>[];
          for (final b in batchRefs[n.ingredientId]!) {
            list.add(await tx.get(b));
          }
          batchSnaps[n.ingredientId] = list;
        }

        // 3) Hitung pengurangan per batch (FEFO) dari data terbaru.
        final batchWrites = <DocumentReference<Map<String, dynamic>>, int>{};
        final ingWrites = <String, Timestamp?>{}; // nearestExpiry baru
        for (final n in needs) {
          final ing = ingSnaps[n.ingredientId]!;
          final data = ing.data();
          if (!ing.exists || data == null || data['isActive'] == false) {
            throw ServiceException('Bahan "${n.name}" tidak ditemukan.');
          }
          final stok = ((data['totalStock'] as num?) ?? 0).toInt();
          if (stok < n.qty) {
            throw ServiceException(
              'Stok "${n.name}" tidak cukup (tersisa $stok, butuh ${n.qty}).',
            );
          }

          var sisa = n.qty;
          Timestamp? nearest;
          for (final b in batchSnaps[n.ingredientId]!) {
            final bd = b.data();
            if (bd == null) continue;
            final qty = ((bd['quantity'] as num?) ?? 0).toInt();
            if (qty <= 0) continue;
            final ambil = sisa > qty ? qty : sisa;
            final baru = qty - ambil;
            if (ambil > 0) batchWrites[b.reference] = baru;
            sisa -= ambil;
            if (baru > 0) {
              final exp = bd['expiryDate'] as Timestamp?;
              if (exp != null &&
                  (nearest == null || exp.compareTo(nearest) < 0)) {
                nearest = exp;
              }
            }
          }
          if (sisa > 0) {
            throw ServiceException(
              'Stok batch "${n.name}" baru saja berubah. Coba lagi.',
            );
          }
          ingWrites[n.ingredientId] = nearest;
        }

        // 4) Baru menulis.
        final next = ((counter.data()?['last'] as num?) ?? 0).toInt() + 1;
        code = 'TRX-$dayKey-${next.toString().padLeft(3, '0')}';

        batchWrites.forEach((batchRef, baru) {
          tx.update(batchRef, {'quantity': baru});
        });
        for (final n in needs) {
          final nearest = ingWrites[n.ingredientId];
          tx.update(ingRefs[n.ingredientId]!, {
            'totalStock': FieldValue.increment(-n.qty),
            if (nearest != null) 'nearestExpiry': nearest,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        tx.set(counterRef, {'last': next});
        tx.set(ref, {
          'ownerId': CompanyService.instance.id,
          'code': code,
          'cashierId': cashierId,
          'cashierName': cashierName,
          if (customerName != null && customerName.trim().isNotEmpty)
            'customerName': customerName.trim(),
          'paymentMethod': paymentMethod,
          'status': TrxStatus.diproses,
          'total': total,
          'itemCount': itemCount,
          'items': items,
          'stockUsage': needs
              .map((n) => {
            'ingredientId': n.ingredientId,
            'name': n.name,
            'qty': n.qty,
          })
              .toList(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      return CreatedTrx(ref.id, code);
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal menyimpan transaksi: ${e.message ?? e.code}');
    }
  }

  /// Tandai transaksi selesai. Hanya boleh dari status `diproses`.
  Future<void> complete(String id) => _changeStatus(id, TrxStatus.selesai);

  /// Batalkan transaksi. [reason] = CancelReason.* (wajib).
  Future<void> cancel(String id, String reason) {
    if (reason != CancelReason.belumDimasak &&
        reason != CancelReason.sudahDimasak) {
      throw ServiceException('Status pesanan wajib dipilih.');
    }
    return _changeStatus(id, TrxStatus.dibatalkan, cancelReason: reason);
  }

  Future<void> _changeStatus(
      String id,
      String status, {
        String? cancelReason,
      }) async {
    if (id.isEmpty) throw ServiceException('Transaksi tidak valid.');
    final ref = _col.doc(id);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) throw ServiceException('Transaksi tidak ditemukan.');
        final current = snap.data()?['status'];
        if (current != TrxStatus.diproses) {
          throw ServiceException(
            'Transaksi sudah $current, statusnya tidak bisa diubah lagi.',
          );
        }
        tx.update(ref, {
          'status': status,
          if (cancelReason != null) 'cancelReason': cancelReason,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal mengubah status: ${e.message ?? e.code}');
    }
  }
}
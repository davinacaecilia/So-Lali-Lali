import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/restock_data.dart';
import 'ingredient_service.dart' show ServiceException;
import 'company_service.dart';

class RestockService {
  RestockService._();
  static final RestockService instance = RestockService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('restock_requests');

  Stream<List<RestockRequest>> watchAll() =>
      CompanyService.instance.scope(_col).snapshots().map((s) {
        final list = s.docs.map(RestockRequest.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  Stream<RestockRequest?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? RestockRequest.fromDoc(d) : null);

  /// Dipakai Kitchen. Mengembalikan id dokumen request.
  Future<String> createRequest({
    required List<RestockLine> items,
    required DateTime neededBy,
  }) async {
    if (items.isEmpty) throw ServiceException('Tambahkan minimal satu bahan.');
    if (items.any((i) => i.qty <= 0)) {
      throw ServiceException('Jumlah bahan harus lebih dari 0.');
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw ServiceException('Sesi login berakhir, masuk lagi.');

    try {
      final me = await _db.collection('users').doc(uid).get();
      await CompanyService.instance.ensureLoaded();
      final ref = _col.doc();

      // Kode format RR-yymmdd-001, nomor urut per hari per perusahaan
      // (counter, bukan count query, supaya tidak butuh indeks tambahan).
      final now = DateTime.now();
      String dua(int n) => n.toString().padLeft(2, '0');
      final tgl = '${dua(now.year % 100)}${dua(now.month)}${dua(now.day)}';
      final counterRef = _db
          .collection('counters')
          .doc(CompanyService.instance.counterId('rr-$tgl'));

      await _db.runTransaction((tx) async {
        final c = await tx.get(counterRef);
        final seq = ((c.data()?['last'] as num?) ?? 0).toInt() + 1;
        final code = 'RR-$tgl-${seq.toString().padLeft(3, '0')}';
        tx.set(counterRef, {'last': seq});
        tx.set(ref, {
          'ownerId': CompanyService.instance.id,
          'code': code,
          'status': RestockStatus.diajukan,
          'requestedBy': uid,
          'requestedByName': me.data()?['name'] ?? '',
          'neededBy': Timestamp.fromDate(neededBy),
          'items': items.map((i) => i.toMap()).toList(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      return ref.id;
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal mengajukan request: ${e.message ?? e.code}');
    }
  }

  /// Dipakai Owner (UI persetujuan dikerjakan di langkah berikutnya).
  Future<void> decide(String id, {required bool approve, String? reason}) async {
    try {
      await _col.doc(id).update({
        'status': approve ? RestockStatus.disetujui : RestockStatus.ditolak,
        'decidedBy': FirebaseAuth.instance.currentUser?.uid,
        'decidedAt': FieldValue.serverTimestamp(),
        if (!approve && reason != null && reason.trim().isNotEmpty)
          'rejectReason': reason.trim(),
      });
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal menyimpan keputusan: ${e.message ?? e.code}');
    }
  }
}
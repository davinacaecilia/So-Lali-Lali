import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/restock_data.dart';
import 'ingredient_service.dart' show ServiceException;

class RestockService {
  RestockService._();
  static final RestockService instance = RestockService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('restock_requests');

  Stream<List<RestockRequest>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(RestockRequest.fromDoc).toList());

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
      final ref = _col.doc();
      final counterRef = _db.collection('counters').doc('restock_requests');

      await _db.runTransaction((tx) async {
        final counter = await tx.get(counterRef);
        final next = ((counter.data()?['last'] as num?) ?? 0).toInt() + 1;

        tx.set(counterRef, {'last': next});
        tx.set(ref, {
          'code': 'REQ-${next.toString().padLeft(3, '0')}',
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
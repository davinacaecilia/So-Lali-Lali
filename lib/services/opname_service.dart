import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/ingredient.dart';
import '../models/opname_data.dart';
import 'ingredient_service.dart' show ServiceException;

class OpnameService {
  OpnameService._();
  static final OpnameService instance = OpnameService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('opnames');
  CollectionReference<Map<String, dynamic>> get _ingredientsCol =>
      _db.collection('ingredients');

  Stream<List<OpnameSession>> watchAll() => _col
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(OpnameSession.fromDoc).toList());

  Stream<OpnameSession?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? OpnameSession.fromDoc(d) : null);

  /// Membuat sesi opname baru dengan mengambil snapshot seluruh bahan aktif.
  Future<String> createSession({
    String title = 'Opname Mingguan',
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw ServiceException('Sesi login berakhir, silakan masuk lagi.');
    }

    try {
      final me = await _db.collection('users').doc(uid).get();
      final userName = (me.data()?['name'] as String?) ?? 'Purchasing';

      final ingSnap = await _ingredientsCol.orderBy('name').get();
      final activeIngredients = ingSnap.docs
          .map(Ingredient.fromDoc)
          .where((i) => i.isActive)
          .toList();

      if (activeIngredients.isEmpty) {
        throw ServiceException('Belum ada data bahan aktif untuk di-opname.');
      }

      final now = DateTime.now();
      final start = startDate ?? DateTime(now.year, now.month, now.day);
      final end = endDate ?? start.add(const Duration(days: 6));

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

      final ref = _col.doc();
      await ref.set({
        'title': title,
        'startDate': Timestamp.fromDate(start),
        'endDate': Timestamp.fromDate(end),
        'status': 'draft',
        'items': items,
        'createdBy': uid,
        'createdByName': userName,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    } on ServiceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceException(
        'Gagal membuat sesi opname: ${e.message ?? e.code}',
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
  Future<void> submitOpname(String sessionId) async {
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
        if (session.countedCount == 0) {
          throw ServiceException('Isi minimal satu bahan sebelum mengirim.');
        }

        tx.update(docRef, {
          'status': 'menunggu',
          'submittedBy': uid,
          'submittedByName': userName,
          'submittedAt': FieldValue.serverTimestamp(),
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
}

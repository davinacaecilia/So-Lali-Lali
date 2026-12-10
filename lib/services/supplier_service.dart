import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/supplier_options.dart';
import '../models/supplier_data.dart';
import 'ingredient_service.dart' show ServiceException;
import 'company_service.dart';

/// Satu bahan yang akan disuplai (input untuk addSupplier).
class SupplierItemInput {
  final String ingredientId;
  final int price; // rupiah per satuan bahan
  final bool isMain; // jadikan supplier utama untuk bahan ini

  const SupplierItemInput({
    required this.ingredientId,
    required this.price,
    this.isMain = false,
  });
}

class SupplierService {
  SupplierService._();
  static final SupplierService instance = SupplierService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('suppliers');

  // ---------- BACA ----------

  Stream<List<SupplierData>> watchAll() =>
      CompanyService.instance.scope(_col).snapshots().map(
            (s) => s.docs
            .map(SupplierData.fromDoc)
            .where((x) => !x.isDeleted)
            .toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
      );

  Stream<SupplierData?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? SupplierData.fromDoc(d) : null);

  Stream<List<SupplierItem>> watchItems(String supplierId) => _col
      .doc(supplierId)
      .collection('items')
      .snapshots()
      .map((s) => s.docs.map(SupplierItem.fromDoc).toList());

  // ---------- TULIS ----------

  /// Menambah supplier beserta bahan yang disuplai. Kode (mis. SPJ-001)
  /// dibuat otomatis. Semua ditulis dalam satu transaksi.
  Future<String> addSupplier({
    required String name,
    required String pic,
    required String phone,
    required String email,
    required String address,
    required String paymentTerm,
    bool isActive = true,
    List<SupplierItemInput> items = const [],
  }) async {
    if (name.trim().isEmpty) throw ServiceException('Nama supplier wajib diisi.');
    if (pic.trim().isEmpty) throw ServiceException('Nama PIC wajib diisi.');

    // buang duplikat bahan (ambil yang terakhir)
    final unique = <String, SupplierItemInput>{
      for (final it in items) it.ingredientId: it,
    }.values.toList();
    for (final it in unique) {
      if (it.price <= 0) throw ServiceException('Harga bahan harus lebih dari 0.');
    }

    final ref = _col.doc();
    final counterRef = _db.collection('counters').doc(CompanyService.instance.counterId('suppliers'));
    final prefix = supplierPrefix(name);

    try {
      await _db.runTransaction((tx) async {
        // ---- semua baca dulu ----
        final counter = await tx.get(counterRef);
        final next = ((counter.data()?['last'] as num?) ?? 0).toInt() + 1;
        final code = '$prefix-${next.toString().padLeft(3, '0')}';

        final categoryKeys = <String>{};
        for (final it in unique) {
          final snap = await tx.get(_db.collection('ingredients').doc(it.ingredientId));
          final data = snap.data();
          if (!snap.exists || data == null || data['isActive'] == false) {
            throw ServiceException('Ada bahan yang tidak ditemukan atau sudah dihapus.');
          }
          categoryKeys.add((data['categoryKey'] as String?) ?? 'lainnya');
        }

        // ---- lalu tulis ----
        tx.set(counterRef, {'last': next});
        tx.set(ref, {
          'ownerId': CompanyService.instance.id,
          'code': code,
          'name': name.trim(),
          'pic': pic.trim(),
          'phone': phone.trim(),
          'email': email.trim(),
          'address': address.trim(),
          'paymentTerm': paymentTerm,
          'isActive': isActive,
          'isDeleted': false,
          'categoryKeys': (categoryKeys.toList()..sort()),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        for (final it in unique) {
          tx.set(ref.collection('items').doc(it.ingredientId), {
            'ingredientId': it.ingredientId,
            'price': it.price,
            'createdAt': FieldValue.serverTimestamp(),
          });
          if (it.isMain) {
            tx.update(_db.collection('ingredients').doc(it.ingredientId), {
              'mainSupplierId': ref.id,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      });
      return ref.id;
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal menyimpan supplier: ${e.message ?? e.code}');
    }
  }

  // ---------- UBAH ----------

  /// Ubah data supplier. `code` dan `createdAt` tidak berubah.
  Future<void> updateSupplier(
      String id, {
        required String name,
        required String pic,
        required String phone,
        required String email,
        required String address,
        required String paymentTerm,
        required bool isActive,
      }) async {
    if (name.trim().isEmpty) throw ServiceException('Nama supplier wajib diisi.');
    if (pic.trim().isEmpty) throw ServiceException('Nama PIC wajib diisi.');
    if (name.trim().length > 100) throw ServiceException('Nama supplier maksimal 100 karakter.');
    if (pic.trim().length > 100) throw ServiceException('Nama PIC maksimal 100 karakter.');
    if (phone.trim().length > 30) throw ServiceException('Nomor telepon terlalu panjang.');
    if (email.trim().length > 150) throw ServiceException('Email maksimal 150 karakter.');
    if (address.trim().length > 300) throw ServiceException('Alamat maksimal 300 karakter.');
    if (paymentTerm.length > 50) throw ServiceException('Termin pembayaran terlalu panjang.');

    final ref = _col.doc(id);
    try {
      // Transaksi supaya supplier yang sudah dihapus (soft delete) tidak
      // bisa diubah lagi, mis. kalau dihapus dari perangkat lain.
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists || snap.data()?['isDeleted'] == true) {
          throw ServiceException('Supplier tidak ditemukan.');
        }
        tx.update(ref, {
          'name': name.trim(),
          'pic': pic.trim(),
          'phone': phone.trim(),
          'email': email.trim(),
          'address': address.trim(),
          'paymentTerm': paymentTerm,
          'isActive': isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (e) {
      throw ServiceException(switch (e.code) {
        'not-found' => 'Supplier tidak ditemukan.',
        'permission-denied' => 'Anda tidak punya izin untuk mengubah supplier ini.',
        _ => 'Gagal menyimpan perubahan: ${e.message ?? e.code}',
      });
    }
  }

  /// Hapus supplier (soft delete: `isDeleted = true`, dokumen tidak benar-benar dihapus).
  /// `mainSupplierId` pada bahan yang menunjuk supplier ini ikut dikosongkan.
  Future<void> deleteSupplier(String id) async {
    final ref = _col.doc(id);
    final items = await ref.collection('items').get();
    final ingredientIds = items.docs.map((d) => d.id).toList();

    try {
      await _db.runTransaction((tx) async {
        final sup = await tx.get(ref);
        if (!sup.exists || sup.data()?['isDeleted'] == true) {
          throw ServiceException('Supplier tidak ditemukan.');
        }

        final ings = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final iid in ingredientIds) {
          ings.add(await tx.get(_db.collection('ingredients').doc(iid)));
        }

        tx.update(ref, {
          'isDeleted': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        for (final s in ings) {
          if (s.exists && s.data()?['mainSupplierId'] == id) {
            tx.update(s.reference, {
              'mainSupplierId': FieldValue.delete(), // rules: tidak boleh null / kosong
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      });
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal menghapus supplier: ${e.message ?? e.code}');
    }
  }

  /// Tambah / ubah harga bahan, dan hapus bahan, dalam satu transaksi.
  /// Juga menjaga `categoryKeys` supplier dan `mainSupplierId` bahan.
  Future<void> saveItems(
      String supplierId, {
        List<SupplierItemInput> upserts = const [],
        Set<String> removes = const {},
      }) async {
    final byId = {for (final u in upserts) u.ingredientId: u};
    for (final u in byId.values) {
      if (u.price <= 0) throw ServiceException('Harga bahan harus lebih dari 0.');
    }
    final hapus = {...removes}..removeAll(byId.keys);
    if (byId.isEmpty && hapus.isEmpty) return;

    final supRef = _col.doc(supplierId);
    final existing = await supRef.collection('items').get();
    final finalIds = {for (final d in existing.docs) d.id}
      ..removeAll(hapus)
      ..addAll(byId.keys);
    if (finalIds.isEmpty && hapus.isNotEmpty) {
      throw ServiceException('Supplier harus punya minimal satu bahan.');
    }

    try {
      await _db.runTransaction((tx) async {
        // ---- semua baca dulu ----
        final sup = await tx.get(supRef);
        if (!sup.exists || sup.data()?['isDeleted'] == true) {
          throw ServiceException('Supplier tidak ditemukan.');
        }

        final ing = <String, Map<String, dynamic>?>{};
        for (final id in {...finalIds, ...hapus}) {
          ing[id] = (await tx.get(_db.collection('ingredients').doc(id))).data();
        }
        final itemSnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
        for (final id in byId.keys) {
          itemSnaps[id] = await tx.get(supRef.collection('items').doc(id));
        }
        for (final id in byId.keys) {
          final d = ing[id];
          if (d == null || d['isActive'] == false) {
            throw ServiceException('Ada bahan yang tidak ditemukan atau sudah dihapus.');
          }
        }

        // ---- lalu tulis ----
        final categoryKeys = <String>{
          for (final id in finalIds)
            if (ing[id] != null && ing[id]!['isActive'] != false)
              (ing[id]!['categoryKey'] as String?) ?? 'lainnya',
        };
        tx.update(supRef, {
          'categoryKeys': (categoryKeys.toList()..sort()),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        for (final u in byId.values) {
          final itemRef = supRef.collection('items').doc(u.ingredientId);
          if (itemSnaps[u.ingredientId]!.exists) {
            tx.update(itemRef, {'price': u.price}); // createdAt & ingredientId tetap
          } else {
            tx.set(itemRef, {
              'ingredientId': u.ingredientId,
              'price': u.price,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          final ingRef = _db.collection('ingredients').doc(u.ingredientId);
          final isMainNow = ing[u.ingredientId]!['mainSupplierId'] == supplierId;
          if (u.isMain && !isMainNow) {
            tx.update(ingRef, {
              'mainSupplierId': supplierId,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } else if (!u.isMain && isMainNow) {
            tx.update(ingRef, {
              'mainSupplierId': FieldValue.delete(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }

        for (final id in hapus) {
          tx.delete(supRef.collection('items').doc(id));
          if (ing[id] != null && ing[id]!['mainSupplierId'] == supplierId) {
            tx.update(_db.collection('ingredients').doc(id), {
              'mainSupplierId': FieldValue.delete(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      });
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal menyimpan bahan supplier: ${e.message ?? e.code}');
    }
  }

  /// Ubah harga (dan status supplier utama) satu bahan.
  Future<void> updatePrice(String supplierId, String ingredientId, int price,
      {required bool isMain}) =>
      saveItems(supplierId,
          upserts: [SupplierItemInput(ingredientId: ingredientId, price: price, isMain: isMain)]);

  /// Hapus satu bahan dari supplier.
  Future<void> removeItem(String supplierId, String ingredientId) =>
      saveItems(supplierId, removes: {ingredientId});
}
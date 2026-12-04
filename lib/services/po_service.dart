import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../kitchen/kitchen_model.dart' show KitchenStore;
import '../../models/purchase_order.dart';

/// Data PO dari Firestore (koleksi `purchase_orders`, doc id = kode PO)
/// + supplier & harga dari koleksi `suppliers`.
class PoService extends ChangeNotifier {
  PoService._();
  static final PoService instance = PoService._();

  final List<PurchaseOrder> _orders = [];
  StreamSubscription? _sub;
  Object? error;

  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('purchase_orders');

  List<PurchaseOrder> get orders {
    _mulai();
    return _orders;
  }

  void _mulai() {
    if (_sub != null || Firebase.apps.isEmpty) return;
    _sub = _col.snapshots().listen((s) {
      error = null;
      _orders
        ..clear()
        ..addAll(s.docs.map(_dariDoc))
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    }, onError: (Object e) {
      error = e;
      debugPrint('Gagal baca purchase_orders: $e');
      notifyListeners();
    });
  }

  PurchaseOrder _dariDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    DateTime? t(String k) => (d[k] as Timestamp?)?.toDate();
    return PurchaseOrder(
      code: (d['code'] as String?) ?? doc.id,
      supplierId: (d['supplierId'] as String?) ?? '',
      supplier: (d['supplierName'] as String?) ?? '-',
      status: PoStatus.values.firstWhere((s) => s.name == d['status'], orElse: () => PoStatus.draft),
      createdAt: t('createdAt') ?? DateTime.now(),
      requestedBy: (d['requestedByName'] as String?) ?? 'Purchasing',
      requestCode: d['requestCode'] as String?,
      rejectReason: d['rejectReason'] as String?,
      receivedAt: t('receivedAt'),
      items: [
        for (final e in (d['items'] as List? ?? const []))
          if (e is Map)
            PoLine((e['name'] ?? '') as String, (e['unit'] ?? '') as String,
                (e['qty'] as num? ?? 0).toDouble(), (e['price'] as num? ?? 0).toInt(),
                ingredientId: (e['ingredientId'] ?? '') as String),
      ],
    );
  }

  /// Nama supplier kalau item pada request ini sudah masuk PO (selain yang ditolak).
  String? supplierUntuk(String requestCode, String namaItem) {
    for (final po in orders) {
      if (po.requestCode != requestCode || po.status == PoStatus.ditolak) continue;
      if (po.items.any((i) => i.name == namaItem)) return po.supplier;
    }
    return null;
  }

  /// Supplier yang aktif dan belum dihapus.
  Future<List<PoSupplier>> loadSuppliers() async {
    final s = await _db.collection('suppliers').get();
    final list = <PoSupplier>[
      for (final doc in s.docs)
        if (doc.data()['isDeleted'] != true && doc.data()['isActive'] != false)
          PoSupplier(
            id: doc.id,
            code: (doc.data()['code'] ?? '') as String,
            name: (doc.data()['name'] ?? doc.id) as String,
          ),
    ]..sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  /// Harga per bahan dari suppliers/{id}/items -> {ingredientId: price}.
  Future<Map<String, int>> loadHarga(String supplierId) async {
    final s = await _db.collection('suppliers').doc(supplierId).collection('items').get();
    return {
      for (final d in s.docs) (d.data()['ingredientId'] ?? d.id) as String: (d.data()['price'] as num? ?? 0).toInt(),
    };
  }

  /// Buat satu PO per supplier (status `menunggu` review owner).
  /// Dari request: request jadi `diproses`, lalu `selesai` setelah semua itemnya punya PO.
  Future<void> ajukan(List<PoDraft> drafts, {String? requestCode}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (Firebase.apps.isEmpty) throw 'Firebase belum diinisialisasi';
    if (user == null) throw 'Belum login';

    // Nama diambil dari users/{uid} (wajib ada di rules).
    final me = await _db.collection('users').doc(user.uid).get();
    final nama = (me.data()?['name'] as String?) ?? '';

    // Kode PO-yymmdd-001, nomor urut per hari (hitung dari server, bukan list lokal).
    final now = DateTime.now();
    final awalHari = DateTime(now.year, now.month, now.day);
    String dua(int n) => n.toString().padLeft(2, '0');
    final tgl = '${dua(now.year % 100)}${dua(now.month)}${dua(now.day)}';
    final hariIni = await _col
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(awalHari))
        .count()
        .get();
    var seq = (hariIni.count ?? 0) + 1;

    final batch = _db.batch();
    final baru = <String>{};
    for (final g in drafts) {
      final kode = 'PO-$tgl-${(seq++).toString().padLeft(3, '0')}';
      batch.set(_col.doc(kode), {
        'code': kode,
        'supplierId': g.supplierId,
        'supplierName': g.supplierName,
        'status': 'menunggu',
        'requestedBy': user.uid,
        'requestedByName': nama,
        'requestCode': requestCode,
        'createdAt': FieldValue.serverTimestamp(),
        'items': [
          for (final i in g.items)
            {'ingredientId': i.ingredientId, 'name': i.name, 'unit': i.unit, 'qty': i.qty, 'price': i.price},
        ],
        'total': g.total,
      });
      baru.addAll(g.items.map((i) => i.name));
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw e.code == 'permission-denied'
          ? 'Hanya Purchasing yang dapat membuat PO.'
          : 'Gagal menyimpan PO: ${e.message ?? e.code}';
    }

    if (requestCode != null) {
      final r = KitchenStore.instance.requests.where((x) => x.kode == requestCode).firstOrNull;
      if (r != null) {
        // Request tetap "diproses" sampai Owner menyetujui PO-nya (lihat putuskan).
        await KitchenStore.instance.tandaiPoRequest(r, selesai: false);
      }
    }
  }

  /// Draft -> Menunggu review owner (Purchasing).
  Future<void> ajukanDraft(PurchaseOrder po) => _ubah(po, {'status': 'menunggu'});

  /// Owner: setujui (-> diproses) atau tolak (-> ditolak, wajib alasan) PO yang menunggu.
  Future<void> putuskan(PurchaseOrder po, {required bool setuju, String? alasan}) async {
    if (po.status != PoStatus.menunggu) return;
    await _ubah(po, {
      'status': setuju ? 'diproses' : 'ditolak',
      'decidedBy': FirebaseAuth.instance.currentUser?.uid,
      'decidedAt': FieldValue.serverTimestamp(),
      if (!setuju && alasan != null && alasan.trim().isNotEmpty) 'rejectReason': alasan.trim(),
    });
    if (setuju && po.requestCode != null) await _selesaikanRequest(po);
  }

  /// Request jadi `selesai` bila semua itemnya sudah punya PO yang disetujui Owner.
  Future<void> _selesaikanRequest(PurchaseOrder disetujui) async {
    final r = KitchenStore.instance.requests
        .where((x) => x.kode == disetujui.requestCode)
        .firstOrNull;
    if (r == null) return;
    bool aman(String nama) =>
        disetujui.items.any((i) => i.name == nama) ||
            orders.any((o) =>
            o.requestCode == r.kode &&
                (o.status == PoStatus.diproses || o.status == PoStatus.diterima) &&
                o.items.any((i) => i.name == nama));
    if (r.items.every((it) => aman(it.bahan.nama))) {
      await KitchenStore.instance.tandaiPoRequest(r, selesai: true);
    }
  }

  /// Purchasing: barang diterima (diproses -> diterima).
  Future<void> terima(PurchaseOrder po) {
    if (po.status != PoStatus.diproses) return Future.value();
    return _ubah(po, {'status': 'diterima', 'receivedAt': FieldValue.serverTimestamp()});
  }

  Future<void> _ubah(PurchaseOrder po, Map<String, dynamic> data) async {
    try {
      await _col.doc(po.code).update(data);
    } on FirebaseException catch (e) {
      throw e.code == 'permission-denied'
          ? 'Anda tidak berhak melakukan aksi ini.'
          : 'Gagal menyimpan: ${e.message ?? e.code}';
    }
  }
}
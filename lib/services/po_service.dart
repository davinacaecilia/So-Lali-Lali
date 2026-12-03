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

    final now = DateTime.now();
    final tgl = '${(now.year % 100).toString().padLeft(2, '0')}'
        '${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    var seq = orders
        .where((o) => o.createdAt.year == now.year && o.createdAt.month == now.month && o.createdAt.day == now.day)
        .length +
        1;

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
        'requestedByName': user.displayName ?? 'Purchasing',
        'requestCode': requestCode,
        'createdAt': Timestamp.fromDate(now),
        'items': [
          for (final i in g.items)
            {'ingredientId': i.ingredientId, 'name': i.name, 'unit': i.unit, 'qty': i.qty, 'price': i.price},
        ],
        'total': g.total,
      });
      baru.addAll(g.items.map((i) => i.name));
    }
    await batch.commit();

    if (requestCode != null) {
      final r = KitchenStore.instance.requests.where((x) => x.kode == requestCode).firstOrNull;
      if (r != null) {
        final semua = r.items.every((it) =>
        baru.contains(it.bahan.nama) || supplierUntuk(requestCode, it.bahan.nama) != null);
        await KitchenStore.instance.tandaiPoRequest(r, selesai: semua);
      }
    }
  }

  /// Draft -> Menunggu review owner.
  Future<void> ajukanDraft(PurchaseOrder po) => _col.doc(po.code).update({'status': 'menunggu'});
}
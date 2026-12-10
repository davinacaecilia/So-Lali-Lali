import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import '../../models/purchase_order.dart';
import 'company_service.dart';

/// Data PO dari Firestore (koleksi `purchase_orders`, doc id = kode PO)
/// + supplier & harga dari koleksi `suppliers`.
class PoService extends ChangeNotifier {
  PoService._();
  static final PoService instance = PoService._();

  final List<PurchaseOrder> _orders = [];
  /// kode PO -> id dokumen Firestore (PO baru: `{ownerId}_{kode}`, PO lama: kode).
  final Map<String, String> _docIds = {};

  /// Id dokumen untuk sebuah PO (dipakai juga oleh ReceiptService).
  String docIdOf(String code) =>
      _docIds[code] ?? CompanyService.instance.prefixed(code);
  StreamSubscription? _sub;
  Object? error;
  bool siap = false; // true setelah snapshot pertama masuk

  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('purchase_orders');

  List<PurchaseOrder> get orders {
    _mulai();
    return _orders;
  }

  StreamSubscription? _authSub;
  Timer? _ulang;
  String? _uid;

  void _mulai() {
    if (Firebase.apps.isEmpty) return;
    // Mulai ulang listener tiap akun berganti (login/logout/ganti role).
    _authSub ??= FirebaseAuth.instance.authStateChanges().listen((u) {
      if (u?.uid == _uid) return;
      _sub?.cancel();
      _sub = null;
      _ulang?.cancel();
      _uid = null;
      siap = false;
      _orders.clear();
      notifyListeners();
      _mulai();
    });
    final user = FirebaseAuth.instance.currentUser;
    if (_sub != null || user == null || (_ulang?.isActive ?? false)) return;
    _uid = user.uid;
    if (!CompanyService.instance.ready) {
      // Profil/ownerId belum termuat: coba lagi sebentar lagi.
      CompanyService.instance.ensureLoaded().catchError((_) {}).whenComplete(() {
        _ulang?.cancel();
        _ulang = Timer(const Duration(seconds: 1), _mulai);
      });
      return;
    }
    _sub = CompanyService.instance.scope(_col).snapshots().listen((s) {
      error = null;
      siap = true;
      _docIds
        ..clear()
        ..addEntries(s.docs.map((d) => MapEntry((d.data()['code'] as String?) ?? d.id, d.id)));
      _orders
        ..clear()
        ..addAll(s.docs.map(_dariDoc))
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    }, onError: (Object e) {
      error = e;
      debugPrint('Gagal baca purchase_orders: $e');
      // Listener yang error otomatis mati; coba lagi.
      _sub?.cancel();
      _sub = null;
      _ulang?.cancel();
      _ulang = Timer(const Duration(seconds: 3), _mulai);
      notifyListeners();
    });
  }

  PurchaseOrder _dariDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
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
      decidedAt: t('decidedAt'),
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

  /// Request masih perlu dibuatkan PO (ada item tanpa PO aktif; PO ditolak tidak dihitung).
  bool butuhPo(RestockRequest r) =>
      r.items.any((it) => supplierUntuk(r.kode, it.bahan.nama) == null);

  /// Status request untuk tampilan Purchasing. `selesai` hanya berlaku bila semua item
  /// punya PO yang disetujui Owner; kalau tidak (mis. PO ditolak), dianggap masih diproses.
  RestockStatus statusEfektif(RestockRequest r) {
    if (r.status != RestockStatus.selesai || !siap) return r.status;
    final aman = r.items.every((it) => orders.any((o) =>
    o.requestCode == r.kode &&
        (o.status == PoStatus.diproses || o.status == PoStatus.diterima) &&
        o.items.any((i) => i.name == it.bahan.nama)));
    return aman ? RestockStatus.selesai : RestockStatus.diproses;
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
    final s = await CompanyService.instance
        .scope(_db.collection('suppliers'))
        .get();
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

    await CompanyService.instance.ensureLoaded();
    final cid = CompanyService.instance.id;

    // Kode PO-yymmdd-001, nomor urut per hari per perusahaan (counter di Firestore).
    final now = DateTime.now();
    String dua(int n) => n.toString().padLeft(2, '0');
    final tgl = '${dua(now.year % 100)}${dua(now.month)}${dua(now.day)}';
    final counterRef = _db
        .collection('counters')
        .doc(CompanyService.instance.counterId('po-$tgl'));

    try {
      await _db.runTransaction((tx) async {
        final c = await tx.get(counterRef);
        var seq = ((c.data()?['last'] as num?) ?? 0).toInt();
        for (final g in drafts) {
          seq++;
          final kode = 'PO-$tgl-${seq.toString().padLeft(3, '0')}';
          tx.set(_col.doc(CompanyService.instance.prefixed(kode)), {
            'ownerId': cid,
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
        }
        tx.set(counterRef, {'last': seq});
      });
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
      final docId = docIdOf(po.code);
      await _col.doc(docId).update(data);
      // Perbarui daftar lokal langsung, tidak menunggu snapshot.
      final baru = _dariDoc(await _col.doc(docId).get());
      final i = _orders.indexWhere((o) => o.code == po.code);
      if (i >= 0) {
        _orders[i] = baru;
        notifyListeners();
      }
    } on FirebaseException catch (e) {
      throw e.code == 'permission-denied'
          ? 'Anda tidak berhak melakukan aksi ini.'
          : 'Gagal menyimpan: ${e.message ?? e.code}';
    }
  }
}
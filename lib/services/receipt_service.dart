import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../constants/ingredient_options.dart';
import '../models/purchase_order.dart';
import '../models/receipt_data.dart';
import 'cloudinary_service.dart';
import 'ingredient_service.dart' show ServiceException;
import 'company_service.dart';
import 'po_service.dart' show PoService;

/// Penerimaan barang dari PO yang sudah disetujui Owner.
/// Data di purchase_orders/{poCode}/receipts. Tiap penerimaan menambah stok bahan
/// (batch baru) dan, bila semua barang sudah lengkap / ditutup, PO jadi `diterima`.
class ReceiptService extends ChangeNotifier {
  ReceiptService._();
  static final ReceiptService instance = ReceiptService._();

  final _db = FirebaseFirestore.instance;
  final Map<String, List<PoReceipt>> _byPo = {};
  StreamSubscription? _sub;
  StreamSubscription? _authSub;
  Timer? _ulang;
  String? _uid;
  Object? error;
  bool siap = false;

  /// Kunci pencocokan item PO <-> penerimaan.
  static String kunci(String ingredientId, String name) =>
      ingredientId.isNotEmpty ? ingredientId : name;

  /// Penerimaan satu PO, urut dari yang pertama.
  List<PoReceipt> of(String poCode) {
    _mulai();
    return _byPo[poCode] ?? const [];
  }

  void _mulai() {
    if (Firebase.apps.isEmpty) return;
    _authSub ??= FirebaseAuth.instance.authStateChanges().listen((u) {
      if (u?.uid == _uid) return;
      _sub?.cancel();
      _sub = null;
      _ulang?.cancel();
      _uid = null;
      siap = false;
      _byPo.clear();
      notifyListeners();
      _mulai();
    });
    final user = FirebaseAuth.instance.currentUser;
    if (_sub != null || user == null || (_ulang?.isActive ?? false)) return;
    _uid = user.uid;
    if (!CompanyService.instance.ready) {
      CompanyService.instance.ensureLoaded().catchError((_) {}).whenComplete(() {
        _ulang?.cancel();
        _ulang = Timer(const Duration(seconds: 1), _mulai);
      });
      return;
    }
    // Butuh indeks collection-group: receipts.ownerId (Ascending).
    _sub = _db
        .collectionGroup('receipts')
        .where('ownerId', isEqualTo: CompanyService.instance.id)
        .snapshots()
        .listen((s) {
      error = null;
      siap = true;
      _byPo.clear();
      for (final d in s.docs) {
        final r = PoReceipt.fromDoc(d);
        (_byPo[r.poCode] ??= []).add(r);
      }
      for (final l in _byPo.values) {
        l.sort((a, b) => a.number.compareTo(b.number));
      }
      notifyListeners();
    }, onError: (Object e) {
      error = e;
      debugPrint('Gagal baca receipts: $e');
      _sub?.cancel();
      _sub = null;
      _ulang?.cancel();
      _ulang = Timer(const Duration(seconds: 3), _mulai);
      notifyListeners();
    });
  }

  /// Catat satu penerimaan. [lines] = item yang diterima pada sesi ini.
  /// [susulan] = sisa barang akan dikirim susulan (PO tetap terbuka).
  Future<void> terima({
    required PurchaseOrder po,
    required List<ReceiptLine> lines,
    required File photo,
    required bool susulan,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw ServiceException('Sesi login berakhir, masuk lagi.');
    final masuk = lines.where((l) => l.received > 0).toList();
    if (masuk.isEmpty) throw ServiceException('Isi jumlah diterima minimal satu item.');
    if (masuk.any((l) => l.ingredientId.isEmpty)) {
      throw ServiceException('Ada item PO tanpa data bahan, tidak bisa menambah stok.');
    }

    // PO ditutup bila semua item lengkap, atau semua sudah tersentuh dan tidak ada susulan.
    final total = <String, double>{};
    final sebelumnya = of(po.code);
    for (final r in sebelumnya) {
      for (final l in r.items) {
        total[kunci(l.ingredientId, l.name)] =
            (total[kunci(l.ingredientId, l.name)] ?? 0) + l.received;
      }
    }
    for (final l in masuk) {
      total[kunci(l.ingredientId, l.name)] = (total[kunci(l.ingredientId, l.name)] ?? 0) + l.received;
    }
    double got(PoLine i) => total[kunci(i.ingredientId, i.name)] ?? 0;
    final lengkap = po.items.every((i) => got(i) + 1e-6 >= i.qty);
    final tersentuh = po.items.every((i) => got(i) > 0);
    final tutup = lengkap || (tersentuh && !susulan);

    final fotoUrl = await CloudinaryService.instance.uploadImage(photo);
    final me = await _db.collection('users').doc(user.uid).get();
    final nama = (me.data()?['name'] as String?) ?? '';

    await CompanyService.instance.ensureLoaded();
    final poRef =
    _db.collection('purchase_orders').doc(PoService.instance.docIdOf(po.code));
    final rcRef = poRef.collection('receipts').doc();

    try {
      await _db.runTransaction((tx) async {
        // ---- semua baca dulu ----
        final state = <String, Map<String, dynamic>>{};
        for (final id in masuk.map((l) => l.ingredientId).toSet()) {
          final snap = await tx.get(_db.collection('ingredients').doc(id));
          if (!snap.exists) throw ServiceException('Ada bahan yang tidak ditemukan.');
          state[id] = {...snap.data()!};
        }

        // ---- lalu tulis ----
        for (final l in masuk) {
          final d = state[l.ingredientId]!;
          final factor = unitByKey((d['unitKey'] ?? 'pcs') as String).factor;
          final base = (l.received * factor).round();
          if (base <= 0) throw ServiceException('Jumlah ${l.name} terlalu kecil.');
          final next = ((d['batchCounter'] as num?) ?? 0).toInt() + 1;
          final hasStock = ((d['totalStock'] as num?) ?? 0) > 0;
          final current = (d['nearestExpiry'] as Timestamp?)?.toDate();
          final nearest = (!hasStock || current == null || l.expiry.isBefore(current))
              ? l.expiry
              : current;

          tx.set(_db.collection('ingredients').doc(l.ingredientId).collection('batches').doc(), {
            'batchNumber': next,
            'quantity': base,
            'initialQuantity': base,
            'expiryDate': Timestamp.fromDate(l.expiry),
            'receivedAt': FieldValue.serverTimestamp(),
          });
          d['totalStock'] = ((d['totalStock'] as num?) ?? 0).toInt() + base;
          d['batchCounter'] = next;
          d['nearestExpiry'] = Timestamp.fromDate(nearest);
        }
        for (final e in state.entries) {
          tx.update(_db.collection('ingredients').doc(e.key), {
            'totalStock': e.value['totalStock'],
            'batchCounter': e.value['batchCounter'],
            'nearestExpiry': e.value['nearestExpiry'],
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        tx.set(rcRef, {
          'ownerId': CompanyService.instance.id,
          'number': sebelumnya.length + 1,
          'items': [for (final l in masuk) l.toMap()],
          'photoUrl': fotoUrl,
          'createdBy': user.uid,
          'createdByName': nama,
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (tutup) {
          tx.update(poRef, {'status': 'diterima', 'receivedAt': FieldValue.serverTimestamp()});
        }
      });
    } on FirebaseException catch (e) {
      throw ServiceException(e.code == 'permission-denied'
          ? 'Hanya Purchasing yang dapat mencatat penerimaan.'
          : 'Gagal mencatat penerimaan: ${e.message ?? e.code}');
    }
  }
}
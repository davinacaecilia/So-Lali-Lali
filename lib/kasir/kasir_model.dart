import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../constants/menu_options.dart';
import '../models/ingredient.dart';
import '../models/menu_data.dart';
import '../services/ingredient_service.dart';
import '../services/menu_service.dart';
import '../services/transaction_service.dart';

// ---------------------------------------------------------------------------
// Helper format
// ---------------------------------------------------------------------------

String rupiah(int v, {bool space = true}) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '${v < 0 ? '-' : ''}Rp${space ? ' ' : ''}$buf';
}

const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

bool isKemarin(DateTime d) {
  final k = DateTime.now().subtract(const Duration(days: 1));
  return d.year == k.year && d.month == k.month && d.day == k.day;
}

String formatTanggal(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

String formatWaktu(DateTime d) {
  final jam = d.hour.toString().padLeft(2, '0');
  final mnt = d.minute.toString().padLeft(2, '0');
  return '${formatTanggal(d)}, $jam:$mnt';
}

bool isToday(DateTime d) {
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

// String _kode(DateTime w, int seq) {
//   final yy = (w.year % 100).toString().padLeft(2, '0');
//   final mm = w.month.toString().padLeft(2, '0');
//   final dd = w.day.toString().padLeft(2, '0');
//   return 'TRX-$yy$mm$dd-${seq.toString().padLeft(3, '0')}';
// }

// ---------------------------------------------------------------------------
// Model
// ---------------------------------------------------------------------------

class Bahan {
  final String nama;
  final String takaran;
  final String? ingredientId;
  final double qty;

  const Bahan(
    this.nama,
    this.takaran, {
    this.ingredientId,
    this.qty = 0,
  });
}

String _fmtQty(double q) => q % 1 == 0 ? q.toInt().toString() : q.toString();

class MenuProduk {
  final String id;
  final String kode;
  final String nama;
  final String kategoriKey;
  final String kategori;
  final int harga;
  final bool tersedia;
  final String gambar; // nama file di assets/images/
  final List<Bahan> resep;

  const MenuProduk({
    required this.id,
    this.kode = '',
    required this.nama,
    this.kategoriKey = '',
    this.kategori = '',
    required this.harga,
    this.tersedia = true,
    this.gambar = '',
    this.resep = const [],
  });

  factory MenuProduk.fromData(MenuData m, {required bool tersedia}) {
    return MenuProduk(
      id: m.id,
      kode: m.code,
      nama: m.name,
      kategoriKey: m.categoryKey,
      kategori: menuCategoryByKey(m.categoryKey).label,
      harga: m.price,
      tersedia: tersedia,
      gambar: m.photoUrl ?? '',
      resep: m.recipe
          .map((r) => Bahan(
          r.name,
          '${_fmtQty(r.qty)} ${r.unit}',
          ingredientId: r.ingredientId,
          qty: r.qty,
        ))
          .toList(),
    );
  }
}

class CartItem {
  final MenuProduk menu;
  int qty;
  CartItem(this.menu, this.qty);
  int get subtotal => menu.harga * qty;
}

class Transaksi {
  final String id;
  final String kode;
  final DateTime waktu;
  final String kasir;
  final String? namaPembeli;
  final String metodeBayar;
  final String status;
  final String? alasanBatal; // CancelReason.*
  final List<CartItem> items;

  Transaksi({
    this.id = '',
    required this.kode,
    required this.waktu,
    required this.items,
    this.kasir = '-',
    this.namaPembeli,
    this.metodeBayar = 'Cash',
    this.status = TrxStatus.diproses,
    this.alasanBatal,
  });

    factory Transaksi.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final raw = (d['items'] as List?) ?? const [];
    return Transaksi(
      id: doc.id,
      kode: d['code'] ?? '',
      // createdAt masih null sesaat setelah disimpan (menunggu server).
      waktu: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      kasir: d['cashierName'] ?? '-',
      namaPembeli: (d['customerName'] as String?)?.trim(),
      metodeBayar: d['paymentMethod'] ?? '-',
      status: d['status'] ?? TrxStatus.diproses,
      alasanBatal: d['cancelReason'] as String?,
      items: raw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return CartItem(
          MenuProduk(
            id: m['menuId'] ?? '',
            kode: m['code'] ?? '',
            nama: m['name'] ?? '',
            harga: (m['price'] as num? ?? 0).toInt(),
            gambar: m['photoUrl'] ?? '',
          ),
          (m['qty'] as num? ?? 0).toInt(),
        );
      }).toList(),
    );
  }

  int get total => items.fold(0, (s, i) => s + i.subtotal);
  int get jumlahItem => items.fold(0, (s, i) => s + i.qty);

  bool get diproses => status == TrxStatus.diproses;
  bool get selesai => status == TrxStatus.selesai;
  bool get dibatalkan => status == TrxStatus.dibatalkan;
}

// ---------------------------------------------------------------------------
// State (ChangeNotifier) -- data diambil dari Firestore.
//
// KasirScreen memanggil start() saat dibuka dan stop() saat ditutup.
// ---------------------------------------------------------------------------

class KasirStore extends ChangeNotifier {
  KasirStore._();
  static final KasirStore instance = KasirStore._();

  /// Tab aktif di bottom navigation: 0 Beranda, 1 Menu, 2 Riwayat.
  final ValueNotifier<int> tab = ValueNotifier<int>(0);

  List<MenuProduk> menus = const [];
  final List<CartItem> cart = [];
  List<Transaksi> riwayat = const [];

  bool loading = true;
  String? error;
  String kasirNama = 'Kasir';

  /// Nama pembeli per kode transaksi (frontend-only, tanpa ubah backend).
  final Map<String, String> customerNames = {};

  String? customerNameFor(String kode) {
    final v = customerNames[kode]?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  void setCustomerName(String kode, String? name) {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) {
      customerNames.remove(kode);
    } else {
      customerNames[kode] = trimmed;
    }
    notifyListeners();
  }

  List<MenuData> _menuData = const [];
  Map<String, Ingredient>? _bahan; // null = belum termuat

  StreamSubscription<List<MenuData>>? _subMenu;
  StreamSubscription<List<Ingredient>>? _subBahan;
  StreamSubscription<List<QueryDocumentSnapshot<Map<String, dynamic>>>>?
      _subTrx;

  // ---- siklus hidup ----

  void start() {
    if (_subMenu != null) return; // sudah jalan
    loading = true;
    error = null;
    tab.value = 0;
    _loadNamaKasir();

    _subMenu = MenuService.instance.watchAll().listen((d) {
      _menuData = d;
      _susunMenu();
    }, onError: _onError);

    _subBahan = IngredientService.instance.watchAll().listen((list) {
      _bahan = {for (final i in list) i.id: i};
      _susunMenu();
    }, onError: _onError);

    _subTrx = TransactionService.instance.watchRecent().listen((docs) {
      riwayat = docs.map(Transaksi.fromDoc).toList();
      notifyListeners();
    }, onError: _onError);
  }

  /// Dipanggil saat layar kasir ditutup (mis. logout).
  void stop() {
    _subMenu?.cancel();
    _subBahan?.cancel();
    _subTrx?.cancel();
    _subMenu = _subBahan = _subTrx = null;
    _menuData = const [];
    _bahan = null;
    menus = const [];
    riwayat = const [];
    cart.clear();
  }

  Future<void> _loadNamaKasir() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(u.uid)
          .get();
      final nama = (doc.data()?['name'] as String?)?.trim();
      kasirNama = (nama == null || nama.isEmpty) ? (u.email ?? 'Kasir') : nama;
      notifyListeners();
    } catch (_) {
      kasirNama = u.email ?? 'Kasir';
    }
  }

  void _onError(Object e) {
    loading = false;
    error = 'Gagal memuat data: $e';
    notifyListeners();
  }

  /// Mengecek apakah satu bahan resep masih cukup stoknya.
  bool isBahanCukup(Bahan b) {
    final bahan = _bahan;
    if (bahan == null || b.ingredientId == null) return true;
    final ing = bahan[b.ingredientId!];
    return ing != null && ing.totalStock >= b.qty;
  }

  /// Menu "tersedia" kalau semua bahan di resepnya masih cukup stoknya.
  bool _cukupStok(MenuData m) {
    final bahan = _bahan;
    if (bahan == null) return true; // stok belum termuat, jangan blokir dulu
    for (final r in m.recipe) {
      final id = r.ingredientId;
      if (id == null) continue;
      final b = bahan[id];
      if (b == null || b.totalStock < r.qty) return false;
    }
    return true;
  }

  void _susunMenu() {
    menus = _menuData
        .map((m) => MenuProduk.fromData(m, tersedia: _cukupStok(m)))
        .toList();
    loading = false;
    error = null;
    notifyListeners();
  }

  // ---- menu ----

  /// Label kategori yang benar-benar dipakai menu (untuk chip & filter).
  List<String> get kategoriList {
    final set = <String>{for (final m in menus) m.kategori};
    return set.toList()..sort();
  }

  int countKategori(String? k) =>
      k == null ? menus.length : menus.where((m) => m.kategori == k).length;

  // ---- keranjang ----

  int get cartCount => cart.fold(0, (s, i) => s + i.qty);
  int get cartTotal => cart.fold(0, (s, i) => s + i.subtotal);

  void addToCart(MenuProduk m, int qty) {
    final i = cart.indexWhere((c) => c.menu.id == m.id);
    if (i >= 0) {
      cart[i].qty += qty;
    } else {
      cart.add(CartItem(m, qty));
    }
    notifyListeners();
  }

  void setQty(CartItem c, int qty) {
    c.qty = qty;
    notifyListeners();
  }

  void removeFromCart(CartItem c) {
    cart.remove(c);
    notifyListeners();
  }

  // ---- transaksi ----

  /// Transaksi terbaru berdasarkan id (detail transaksi ikut ter-update).
  Transaksi? transaksiById(String id) {
    for (final t in riwayat) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Simpan keranjang ke Firestore sebagai transaksi baru, lalu kosongkan
  /// keranjang. Melempar [ServiceException] kalau gagal.
  Future<Transaksi> checkout(String metodeBayar, {String? namaPembeli}) async {
    if (cart.isEmpty) throw ServiceException('Keranjang masih kosong.');
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw ServiceException('Sesi login habis. Silakan masuk lagi.');
    }

    final items = cart.map((c) => CartItem(c.menu, c.qty)).toList();

    // Total kebutuhan bahan = takaran resep x jumlah porsi, digabung per bahan.
    final perBahan = <String, double>{};
    final namaBahan = <String, String>{};
    for (final c in items) {
      for (final b in c.menu.resep) {
        final id = b.ingredientId;
        if (id == null || b.qty <= 0) continue;
        perBahan[id] = (perBahan[id] ?? 0) + b.qty * c.qty;
        namaBahan[id] = b.nama;
      }
    }
    final needs = perBahan.entries
        .map((e) => StockNeed(e.key, namaBahan[e.key] ?? '', e.value.round()))
        .where((n) => n.qty > 0)
        .toList();

    final created = await TransactionService.instance.create(
      items: items
          .map((c) => {
                'menuId': c.menu.id,
                'code': c.menu.kode,
                'name': c.menu.nama,
                'price': c.menu.harga, // harga saat transaksi
                'qty': c.qty,
                if (c.menu.gambar.isNotEmpty) 'photoUrl': c.menu.gambar,
              })
          .toList(),
      paymentMethod: metodeBayar,
      total: items.fold(0, (s, i) => s + i.subtotal),
      itemCount: items.fold(0, (s, i) => s + i.qty),
      cashierId: user.uid,
      cashierName: kasirNama,
      customerName: namaPembeli,
      needs: needs,
    );

    final trimmedBuyer = namaPembeli?.trim();
    cart.clear();
    notifyListeners();
    return Transaksi(
      id: created.id,
      kode: created.code,
      waktu: DateTime.now(),
      kasir: kasirNama,
      namaPembeli: (trimmedBuyer == null || trimmedBuyer.isEmpty)
          ? null
          : trimmedBuyer,
      metodeBayar: metodeBayar,
      items: items,
    );
  }

  Future<void> selesaikan(Transaksi t) =>
      TransactionService.instance.complete(t.id);

  Future<void> batalkan(Transaksi t, String alasan) =>
      TransactionService.instance.cancel(t.id, alasan);
}
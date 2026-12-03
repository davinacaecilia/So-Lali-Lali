import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/ingredient_options.dart';
import '../constants/menu_options.dart';
import '../kasir/kasir_model.dart' show MenuProduk;
import '../models/ingredient.dart';
import '../models/menu_data.dart';
import '../services/ingredient_service.dart';
import '../services/menu_service.dart';
import 'kitchen_model.dart' as km;

// ---------------------------------------------------------------------------
// Helper turunan dari data Ingredient (Firestore)
// ---------------------------------------------------------------------------

/// Hampir expired di Beranda = batch terdekat kedaluwarsa dalam N hari
/// (sesuai keterangan kartu "dalam 7 hari").
const int kHampirExpiredHari = 7;

/// Aman / Menipis / Habis, dihitung dari stok total vs stok minimal.
/// Aturan sama dengan halaman Owner (menipis = di bawah minimal, bukan sama).
km.StokStatus stokStatusOf(Ingredient i) {
  if (i.totalStock <= 0) return km.StokStatus.habis;
  if (i.totalStock < i.minStock) return km.StokStatus.menipis;
  return km.StokStatus.aman;
}

/// Masa simpan bahan dalam hari (mis. 6 bulan -> 180).
int masaSimpanHari(Ingredient i) =>
    i.shelfLifeValue * durationDays(i.shelfLifeUnit);

/// Ikon bahan di daftar stok (Firestore belum menyimpan ikon, jadi
/// ditentukan dari kategori).
IconData ikonKategoriBahan(String categoryKey) => switch (categoryKey) {
      'bahan_kering' => Icons.bakery_dining_outlined,
      'susu_olahan' => Icons.local_drink_outlined,
      'daging_unggas' => Icons.kebab_dining_outlined,
      'seafood' => Icons.set_meal_outlined,
      'telur' => Icons.egg_outlined,
      'sayur_buah' => Icons.eco_outlined,
      'bumbu_rempah' => Icons.grain,
      'minyak_lemak' => Icons.water_drop_outlined,
      'minuman_sirup' => Icons.coffee_outlined,
      'bahan_beku' => Icons.ac_unit,
      _ => Icons.inventory_2_outlined,
    };

/// Ubah Ingredient jadi BahanStok (model lama yang dipakai halaman Request
/// Restock milik teman). Satuan tampil = satuan bahan (kg, L, pcs, ...).
km.BahanStok toBahanStok(Ingredient i) {
  final f = i.unit.factor;
  return km.BahanStok(
    id: i.id,
    nama: i.name,
    kategori: i.category.label,
    satuan: i.unit.label,
    ikon: ikonKategoriBahan(i.categoryKey),
    minimum: i.minStock / f,
    batasKadaluwarsaHari: masaSimpanHari(i),
    batches: [
      km.Batch('Total', i.totalStock / f, i.nearestExpiry ?? DateTime.now()),
    ],
    gambar: i.photoUrl ?? '',
  );
}

// ---------------------------------------------------------------------------
// Store data Kitchen: Menu + Stok Bahan (live dari Firestore)
// ---------------------------------------------------------------------------

/// Dipakai tab Beranda (kartu statistik), Menu, dan Stok.
///
/// KitchenScreen memanggil [start] saat dibuka dan [stop] saat ditutup.
/// Waste, Opname, dan Request Restock tetap memakai KitchenStore.
class KitchenInventory extends ChangeNotifier {
  KitchenInventory._();
  static final KitchenInventory instance = KitchenInventory._();

  List<Ingredient> bahan = const [];
  List<MenuProduk> menus = const [];

  bool loading = true;
  String? error;

  List<MenuData> _menuData = const [];
  Map<String, Ingredient>? _bahanMap; // null = belum termuat
  bool _menuLoaded = false;

  StreamSubscription<List<MenuData>>? _subMenu;
  StreamSubscription<List<Ingredient>>? _subBahan;

  // ---- siklus hidup ----

  void start() {
    if (_subMenu != null) return; // sudah jalan
    loading = true;
    error = null;

    _subMenu = MenuService.instance.watchAll().listen((d) {
      _menuData = d;
      _menuLoaded = true;
      _susun();
    }, onError: _onError);

    _subBahan = IngredientService.instance.watchAll().listen((list) {
      bahan = list;
      _bahanMap = {for (final i in list) i.id: i};
      _susun();
    }, onError: _onError);
  }

  void stop() {
    _subMenu?.cancel();
    _subBahan?.cancel();
    _subMenu = _subBahan = null;
    _menuData = const [];
    _bahanMap = null;
    _menuLoaded = false;
    bahan = const [];
    menus = const [];
    loading = true;
    error = null;
  }

  /// Dipanggil tombol "Coba lagi" saat gagal memuat.
  void muatUlang() {
    stop();
    start();
    notifyListeners();
  }

  void _onError(Object e) {
    loading = false;
    error = 'Gagal memuat data: $e';
    notifyListeners();
  }

  // ---- menu ----

  /// Menu "tersedia" kalau semua bahan di resepnya masih cukup stoknya
  /// (aturan yang sama dengan Kasir).
  bool _cukupStok(MenuData m) {
    final map = _bahanMap;
    if (map == null) return true;
    for (final r in m.recipe) {
      final id = r.ingredientId;
      if (id == null) continue;
      final b = map[id];
      if (b == null || b.totalStock < r.qty) return false;
    }
    return true;
  }

  void _susun() {
    menus = _menuData
        .map((m) => MenuProduk.fromData(m, tersedia: _cukupStok(m)))
        .toList();
    loading = !(_menuLoaded && _bahanMap != null);
    error = null;
    notifyListeners();
  }

  /// Kategori menu yang benar-benar dipakai (urutan mengikuti kMenuCategories).
  List<String> get kategoriMenuList {
    final dipakai = {for (final m in menus) m.kategori};
    return [
      for (final c in kMenuCategories)
        if (dipakai.contains(c.label)) c.label,
    ];
  }

  int countKategoriMenu(String? label) => label == null
      ? menus.length
      : menus.where((m) => m.kategori == label).length;

  // ---- bahan ----

  Ingredient? bahanById(String id) => _bahanMap?[id];

  /// Kategori bahan yang benar-benar dipakai (urutan mengikuti kCategories).
  List<CategoryOption> get kategoriBahanList {
    final dipakai = {for (final b in bahan) b.categoryKey};
    return [
      for (final c in kCategories)
        if (dipakai.contains(c.key)) c,
    ];
  }

  int countKategoriBahan(String? key) => key == null
      ? bahan.length
      : bahan.where((b) => b.categoryKey == key).length;

  /// Bahan di bawah/sama dengan stok minimal (termasuk yang habis).
  int get jumlahMenipis =>
      bahan.where((b) => stokStatusOf(b) != km.StokStatus.aman).length;

  /// Bahan yang punya batch berstok dan kedaluwarsanya <= 7 hari
  /// (batch yang sudah lewat tanggal ikut dihitung).
  int get jumlahHampirExpired => bahan.where((b) {
        final d = b.daysToNearestExpiry;
        return d != null && d <= kHampirExpiredHari;
      }).length;
}

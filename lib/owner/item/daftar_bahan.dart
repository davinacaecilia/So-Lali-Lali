import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../partials/bottom_nav.dart' show OwnerBottomNav;
import '../../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../../kitchen/kitchen_widgets.dart'
    show FilterButtonWithBadge, RemovableFilterChip;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/ingredient_options.dart';
import '../../models/ingredient.dart';
import '../../services/ingredient_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import 'filter_bahan.dart';
import 'informasi_bahan.dart';
import 'tambah_bahan.dart';

// =====================================================
// MODEL TAMPILAN
// =====================================================
class BahanItem {
  final String id;
  final String name;
  final String category; // label untuk tampilan
  final String categoryKey; // kunci untuk filter
  final String quantity; // sudah termasuk satuan, mis. "16 kg"
  final StockStatus status;
  final IconData icon;
  final String? photoUrl; // link foto (opsional)
  final DateTime? expiry; // kedaluwarsa terdekat (untuk urutan)

  const BahanItem({
    this.id = '',
    required this.name,
    required this.category,
    this.categoryKey = '',
    required this.quantity,
    required this.status,
    required this.icon,
    this.photoUrl,
    this.expiry,
  });

  factory BahanItem.fromIngredient(Ingredient i) => BahanItem(
    id: i.id,
    name: i.name,
    category: i.category.label,
    categoryKey: i.categoryKey,
    quantity: formatQty(i.totalStock, i.unit),
    status: _statusOf(i),
    icon: _iconFor(i.categoryKey),
    photoUrl: i.photoUrl,
    expiry: i.nearestExpiry,
  );

  /// Angka dari "12,5 kg" -> 12.5 (dipakai untuk urut "Stok Tersedikit")
  double get stock {
    final m = RegExp(r'[\d.,]+').firstMatch(quantity);
    if (m == null) return 0;
    return double.tryParse(m.group(0)!.replaceAll(',', '.')) ?? 0;
  }
}

StockStatus _statusOf(Ingredient i) {
  if (i.totalStock <= 0) return StockStatus.habis;
  if (i.totalStock < i.minStock) return StockStatus.menipis;
  return StockStatus.aman;
}

IconData _iconFor(String categoryKey) {
  switch (categoryKey) {
    case 'bahan_kering':
      return Icons.grain;
    case 'susu_olahan':
      return Icons.local_drink_outlined;
    case 'daging_unggas':
      return Icons.kebab_dining;
    case 'seafood':
      return Icons.set_meal_outlined;
    case 'telur':
      return Icons.egg_outlined;
    case 'sayur_buah':
      return Icons.eco_outlined;
    case 'bumbu_rempah':
      return Icons.spa_outlined;
    case 'minyak_lemak':
      return Icons.water_drop_outlined;
    case 'minuman_sirup':
      return Icons.coffee_outlined;
    case 'bahan_beku':
      return Icons.ac_unit;
    default:
      return Icons.category_outlined;
  }
}


/// Fungsi yang membuka sheet filter dan mengembalikan pilihan user
/// (null jika ditutup tanpa menerapkan). Setiap "versi" halaman cukup
/// memberi fungsi yang berbeda; tampilan halamannya tetap sama.
typedef BahanFilterOpener =
Future<FilterBahan?> Function(
    BuildContext context, {
    required FilterBahan current,
    required Map<String, int> counts,
    });

// =====================================================
// KONTEN TAB "BAHAN"
// (dipakai di dalam ItemPage; tidak punya header / bottom nav sendiri)
// =====================================================
class DaftarBahan extends StatefulWidget {
  /// Sheet filter yang dipakai. Bawaan: filter owner.
  final BahanFilterOpener openFilter;

  final ValueNotifier<VoidCallback?>? fab; // tombol tambah ditaruh di Scaffold ItemPage
  final Widget? tabletTabBar;

  const DaftarBahan({
    super.key,
    this.openFilter = showFilterBahanSheet,
    this.fab,
    this.tabletTabBar,
  });

  @override
  State<DaftarBahan> createState() => _DaftarBahanState();
}

class _DaftarBahanState extends State<DaftarBahan>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  // Warna khusus halaman ini (diambil dari desain)
  static const _orange = KP.orange;
  static const _peach = AppColors.peach;
  static const _field = AppColors.fieldBg;
  static const _fieldBorder = AppColors.fieldBorder;
  static const _hint = AppColors.fieldHint;
  static const _iconMuted = AppColors.mutedIcon;
  static const _subtitle = AppColors.subtitle;
  static const _cube = AppColors.cube;

  // ------------------------------------------------------------
  // DATA dari Firestore (realtime)
  // ------------------------------------------------------------
  List<BahanItem> _bahan = [];
  bool _loading = true;
  String? _error;
  StreamSubscription<List<Ingredient>>? _sub;

  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  FilterBahan _filter = const FilterBahan();
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _sub = IngredientService.instance.watchAll().listen(
          (list) {
        if (!mounted) return;
        setState(() {
          _bahan = list.map(BahanItem.fromIngredient).toList();
          _loading = false;
          _error = null;
        });
      },
      onError: (e) {
        debugPrint('watchAll error: $e');
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Gagal memuat data bahan.';
        });
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<BahanItem> get _visible {
    final q = _query.trim().toLowerCase();

    final list = _bahan.where((e) {
      if (q.isNotEmpty && !e.name.toLowerCase().contains(q)) return false;
      if (_filter.categories.isNotEmpty &&
          !_filter.categories.contains(e.categoryKey)) {
        return false;
      }
      if (_filter.status != null && e.status != _filter.status) return false;
      return true;
    }).toList();

    switch (_filter.sort) {
      case BahanSort.nama:
        list.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        break;
      case BahanSort.stokTersedikit:
        list.sort((a, b) => a.stock.compareTo(b.stock));
        break;
      case BahanSort.kedaluwarsa:
        list.sort((a, b) {
          if (a.expiry == null && b.expiry == null) return 0;
          if (a.expiry == null) return 1;
          if (b.expiry == null) return -1;
          return a.expiry!.compareTo(b.expiry!);
        });
        break;
    }
    return list;
  }

  /// Jumlah bahan per kategori untuk sheet filter (key = kunci kategori).
  /// Hanya kategori yang punya bahan (atau sedang dipilih) yang ditampilkan.
  Map<String, int> _categoryCounts() {
    final counts = <String, int>{FilterBahan.semuaKategori: _bahan.length};
    for (final c in kCategories) {
      final n = _bahan.where((e) => e.categoryKey == c.key).length;
      if (n > 0 || _filter.categories.contains(c.key)) counts[c.key] = n;
    }
    return counts;
  }

  Future<void> _openFilter() async {
    final result = await widget.openFilter(
      context,
      current: _filter,
      counts: _categoryCounts(),
    );
    if (result != null) setState(() => _filter = result);
  }

  void _goTambah() {
    Navigator.push(
      context,
      slideFromRightRoute(const TambahBahanBaruPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final items = _visible;
    final layout = KasirAdaptive.of(context);

    final fab = widget.fab;
    if (fab != null) {
      final cb = _bahan.isNotEmpty ? _goTambah : null;
      WidgetsBinding.instance.addPostFrameCallback((_) => fab.value = cb);
    }

    if (layout.isTablet) {
      final clear = OwnerBottomNav.clearance(context);
      return AdaptiveStickyListLayout(
        bottomPadding: 100 + clear,
        scrollToTopBottom: 86 + clear,
        onRefresh: () async {
          setState(() {});
          await Future<void>.delayed(const Duration(milliseconds: 350));
        },
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchRow(),
            if (widget.tabletTabBar != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: widget.tabletTabBar!,
                ),
              ),
            ],
          ],
        ),
        body: _buildBody(items, tablet: true),
      );
    }

    return Stack(
      children: [
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(25, 0, 25, 100 + OwnerBottomNav.clearance(context)),
          child: Column(
            children: [
              _buildSearchRow(),
              const SizedBox(height: 24),
              _buildBody(items),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- Pilih tampilan: memuat / error / kosong / tidak ketemu / daftar ----------
  Widget _buildBody(
    List<BahanItem> items, {
    bool tablet = false,
    String? selectedId,
    ValueChanged<BahanItem>? onSelect,
  }) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 60),
        child: CircularProgressIndicator(color: _orange),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: _buildEmptyState(
          icon: Icons.error_outline,
          title: 'Gagal memuat',
          subtitle: _error!,
        ),
      );
    }

    // 1) Data memang belum ada
    if (_bahan.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: _buildEmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Belum ada bahan baku',
          subtitle: 'Tambahkan bahan pertama Anda untuk mulai memantau stok.',
          buttonLabel: 'Tambahkan Bahan',
        ),
      );
    }

    // 2) Ada data tetapi hasil pencarian kosong
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: _buildEmptyState(
          icon: Icons.search_off_rounded,
          title: 'Tidak ditemukan',
          subtitle: 'Tidak ada bahan yang sesuai dengan pencarian atau filter.',
        ),
      );
    }

    // 3) Tampilkan daftar
    if (tablet) {
      return AdaptiveCardGrid(
        children: items.map((e) => _BahanTile(item: e)).toList(),
      );
    }
    return Column(
      children: items
          .map((e) => _BahanTile(
                item: e,
                selected: tablet && selectedId == e.id,
                onTap: tablet && onSelect != null ? () => onSelect(e) : null,
              ))
          .toList(),
    );
  }

  // ---------- Search + filter ----------
  Widget _buildSearchRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 52,
                decoration: kCardDecoration(),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: ks(KT.body, c: KP.ink),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Cari nama bahan',
                    hintStyle: ks(KT.secondary, c: KP.inkSoft),
                    prefixIcon:
                        const Icon(Icons.search, color: KP.navy, size: 24),
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilterButtonWithBadge(
              activeCount: _filter.activeCount,
              onTap: _openFilter,
            ),
          ],
        ),
        if (!_filter.isDefault) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final k in _filter.categories)
                RemovableFilterChip(
                  label: categoryByKey(k).label,
                  onRemove: () =>
                      setState(() => _filter = _filter.toggleCategory(k)),
                ),
              if (_filter.status != null)
                RemovableFilterChip(
                  label: 'Status: ${_filter.status!.name}',
                  onRemove: () => setState(
                      () => _filter = _filter.copyWith(clearStatus: true)),
                ),
              if (_filter.sort != BahanSort.nama)
                RemovableFilterChip(
                  label: _filter.sort == BahanSort.stokTersedikit
                      ? 'Stok paling sedikit'
                      : 'Segera kedaluwarsa',
                  onRemove: () => setState(
                      () => _filter = _filter.copyWith(sort: BahanSort.nama)),
                ),
              TextButton(
                onPressed: () =>
                    setState(() => _filter = const FilterBahan()),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  'Hapus semua',
                  style: ks(12, w: FontWeight.w700, c: KP.navy),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }


  // ---------- Tombol tambah (+) ----------
  // ---------- Empty state ----------
  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? buttonLabel,
  }) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: _peach,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 32, color: _cube),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: ks(16, w: FontWeight.w700, c: KP.ink),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 270,
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: ks(13.5, c: _subtitle, h: 1.45),
          ),
        ),
        if (buttonLabel != null) ...[
          const SizedBox(height: 24),
          SizedBox(
            width: 220,
            height: 48,
            child: ElevatedButton.icon(
        onPressed: _goTambah,
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.add, size: 20),
              label: Text(
                buttonLabel,
                style: ks(14, w: FontWeight.w600, c: Colors.white),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// =====================================================
// BARIS BAHAN
// =====================================================
class _BahanTile extends StatelessWidget {
  final BahanItem item;
  final bool selected;
  final VoidCallback? onTap;
  const _BahanTile({
    required this.item,
    this.selected = false,
    this.onTap,
  });

  static const _peach = AppColors.peach;
  static const _subtitle = AppColors.lightSubtitle;
  static const _warnText = AppColors.warningStatusText;

  /// Foto bahan; kalau tidak ada / gagal dimuat, tampilkan ikon kategori.
  Widget _buildThumb() {
    final placeholder = Icon(item.icon, size: 28, color: KP.brown);
    final url = item.photoUrl;
    if (url == null || url.isEmpty) return placeholder;

    return Image.network(
      cloudinaryResize(url, width: 160, height: 160),
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) =>
      progress == null ? child : placeholder,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = _statusStyle(item.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap ??
            () {
              Navigator.push(
                context,
                slideFromRightRoute(InformasiBahanPage(ingredientId: item.id)),
              );
            },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: selected
              ? BoxDecoration(
                  color: KP.cream,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: KP.orange, width: 1.5),
                )
              : kCardDecoration(),
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Foto / ikon bahan
            Container(
              width: 56,
              height: 56,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: _peach,
                borderRadius: BorderRadius.circular(10),
              ),
              child: _buildThumb(),
            ),
            const SizedBox(width: 14),
            // Nama + kategori
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ks(16, w: FontWeight.w700, c: KP.ink, h: 1.3),
                  ),
                  Text(
                    item.category,
                    style: ks(12, c: _subtitle, h: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Badge status + jumlah
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: style.bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(style.icon, size: 12, color: style.fg),
                      const SizedBox(width: 4),
                      Text(
                        style.label,
                        style: ks(11.5, w: FontWeight.w600, c: style.fg),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.quantity,
                  style: ks(15, w: FontWeight.w700, c: style.qtyColor),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }

  _StatusStyle _statusStyle(StockStatus s) {
    switch (s) {
      case StockStatus.aman:
        return const _StatusStyle(
          label: 'Aman',
          icon: Icons.check_circle_outline,
          bg: AppColors.safeBg,
          fg: AppColors.green,
          qtyColor: KP.ink,
        );
      case StockStatus.menipis:
        return const _StatusStyle(
          label: 'Menipis',
          icon: Icons.warning_amber_rounded,
          bg: AppColors.warningStatusBg,
          fg: _warnText,
          qtyColor: _warnText,
        );
      case StockStatus.habis:
        return const _StatusStyle(
          label: 'Habis',
          icon: Icons.cancel_outlined,
          bg: AppColors.exhaustedStatusBg,
          fg: AppColors.red,
          qtyColor: AppColors.red,
        );
    }
  }
}

class _StatusStyle {
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final Color qtyColor;

  const _StatusStyle({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.qtyColor,
  });
}
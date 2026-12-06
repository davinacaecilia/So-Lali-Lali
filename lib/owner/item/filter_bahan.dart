import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show categoryByKey;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../kitchen/kitchen_widgets.dart'
    show
        FilterChipX,
        FilterSectionLabel,
        FilterSheetFrame,
        PurchaseTokens,
        SortOptionTile;
import '../../purchasing/purchase/purchase_widgets.dart' show PurchaseStatusColors;

// =====================================================
// MODEL HASIL FILTER
// =====================================================
/// Status stok bahan (dipakai juga oleh daftar_bahan_page.dart).
enum StockStatus { aman, menipis, habis }

enum BahanSort { nama, stokTersedikit, kedaluwarsa }

class FilterBahan {
  /// Nilai khusus untuk "tanpa filter kategori".
  static const semuaKategori = 'semua';

  /// Kunci kategori yang dipilih (kosong = semua kategori).
  final Set<String> categories;
  final StockStatus? status; // null = Semua
  final BahanSort sort;

  const FilterBahan({
    this.categories = const {},
    this.status,
    this.sort = BahanSort.nama,
  });

  String get category => categories.isEmpty ? semuaKategori : categories.first;

  bool get isDefault =>
      categories.isEmpty && status == null && sort == BahanSort.nama;

  int get activeCount =>
      categories.length +
      (status != null ? 1 : 0) +
      (sort != BahanSort.nama ? 1 : 0);

  FilterBahan copyWith({
    Set<String>? categories,
    StockStatus? status,
    bool clearStatus = false,
    BahanSort? sort,
  }) =>
      FilterBahan(
        categories: categories ?? this.categories,
        status: clearStatus ? null : (status ?? this.status),
        sort: sort ?? this.sort,
      );

  FilterBahan toggleCategory(String key) {
    final next = Set<String>.from(categories);
    if (!next.add(key)) next.remove(key);
    return copyWith(categories: next);
  }
}

/// Membuka sheet filter. Mengembalikan [FilterBahan] jika user menekan
/// "Tampilkan N bahan", atau null jika sheet ditutup tanpa menerapkan.
Future<FilterBahan?> showFilterBahanSheet(
  BuildContext context, {
  required FilterBahan current,
  required Map<String, int> counts,
}) {
  return showModalBottomSheet<FilterBahan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FilterBahanSheet(initial: current, counts: counts),
  );
}

// =====================================================
// SHEET
// =====================================================
class FilterBahanSheet extends StatefulWidget {
  final FilterBahan initial;
  final Map<String, int> counts;

  const FilterBahanSheet({
    super.key,
    required this.initial,
    required this.counts,
  });

  @override
  State<FilterBahanSheet> createState() => _FilterBahanSheetState();
}

class _FilterBahanSheetState extends State<FilterBahanSheet> {
  late FilterBahan _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  String _categoryLabel(String key) => key == FilterBahan.semuaKategori
      ? 'Semua'
      : categoryByKey(key).label;

  int get _matchCount {
    if (_draft.categories.isEmpty) {
      return widget.counts[FilterBahan.semuaKategori] ?? 0;
    }
    return _draft.categories
        .fold<int>(0, (sum, k) => sum + (widget.counts[k] ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    const sc = PurchaseStatusColors.standard;
    final totalAll = widget.counts[FilterBahan.semuaKategori] ?? 0;

    return FilterSheetFrame(
      title: 'Filter bahan',
      subtitle: 'Pilih kategori (bisa lebih dari 1) dan status stok',
      canReset: !_draft.isDefault,
      matchCount: _matchCount,
      onReset: () => setState(() => _draft = const FilterBahan()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Kategori'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in widget.counts.entries)
                FilterChipX(
                  label: _categoryLabel(e.key),
                  count: e.value,
                  selected: e.key == FilterBahan.semuaKategori
                      ? _draft.categories.isEmpty
                      : _draft.categories.contains(e.key),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (e.key == FilterBahan.semuaKategori) {
                        _draft = _draft.copyWith(categories: const {});
                      } else {
                        _draft = _draft.toggleCategory(e.key);
                      }
                    });
                  },
                ),
            ],
          ),
        ),
        const FilterSectionLabel('Status stok'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: totalAll,
                selected: _draft.status == null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.copyWith(clearStatus: true));
                },
              ),
              FilterChipX(
                label: 'Aman',
                count: totalAll,
                dotColor: sc.receivedFg,
                selected: _draft.status == StockStatus.aman,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                      () => _draft = _draft.copyWith(status: StockStatus.aman));
                },
              ),
              FilterChipX(
                label: 'Menipis',
                count: totalAll,
                dotColor: sc.waitingFg,
                selected: _draft.status == StockStatus.menipis,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StockStatus.menipis));
                },
              ),
              FilterChipX(
                label: 'Habis',
                count: totalAll,
                dotColor: sc.rejectedFg,
                selected: _draft.status == StockStatus.habis,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StockStatus.habis));
                },
              ),
            ],
          ),
        ),
        const FilterSectionLabel('Urutkan'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: PurchaseTokens.card(),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SortOptionTile(
                  label: 'Nama A-Z',
                  selected: _draft.sort == BahanSort.nama,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                        () => _draft = _draft.copyWith(sort: BahanSort.nama));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Stok paling sedikit',
                  selected: _draft.sort == BahanSort.stokTersedikit,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft =
                        _draft.copyWith(sort: BahanSort.stokTersedikit));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Segera kedaluwarsa',
                  selected: _draft.sort == BahanSort.kedaluwarsa,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: BahanSort.kedaluwarsa));
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

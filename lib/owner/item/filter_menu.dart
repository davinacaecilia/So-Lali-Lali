import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/menu_options.dart';
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../kitchen/kitchen_widgets.dart'
    show FilterChipX, FilterSectionLabel, FilterSheetFrame;

// =====================================================
// KOMPATIBILITAS (food cost sudah dihapus dari aplikasi)
// Dibiarkan karena halaman edit mungkin masih memakainya.
// Hapus setelah halaman edit dibersihkan.
// =====================================================
enum FoodCostStatus { aman, waspada, kritis }

const double kFoodCostAman = 30;
const double kFoodCostWaspada = 35;

FoodCostStatus foodCostStatusOf(double foodCost) {
  if (foodCost <= kFoodCostAman) return FoodCostStatus.aman;
  if (foodCost <= kFoodCostWaspada) return FoodCostStatus.waspada;
  return FoodCostStatus.kritis;
}

/// (Kompatibilitas) label kategori -> label kategori, diturunkan dari
/// [kMenuCategories]. Dipertahankan kalau ada halaman lain yang memakainya.
final Map<String, String> kKategoriMenuFilter = {
  for (final c in kMenuCategories) c.label: c.label,
};

// =====================================================
// MODEL FILTER
// =====================================================
class FilterMenu {
  /// Nilai khusus untuk "tanpa filter kategori".
  static const semuaKategori = 'semua';

  /// Kunci kategori yang dipilih (kosong = semua kategori).
  final Set<String> categories;

  const FilterMenu({this.categories = const {}});

  String get category => categories.isEmpty ? semuaKategori : categories.first;

  bool get isDefault => categories.isEmpty;

  int get activeCount => categories.length;

  FilterMenu toggleCategory(String key) {
    final next = Set<String>.from(categories);
    if (!next.add(key)) next.remove(key);
    return FilterMenu(categories: next);
  }
}

// =====================================================
// FUNGSI PEMBUKA SHEET
// =====================================================

Future<FilterMenu?> showFilterMenuSheet(
  BuildContext context, {
  required FilterMenu current,
  required Map<String, int> counts,
}) {
  return showModalBottomSheet<FilterMenu>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _FilterMenuSheet(current: current, counts: counts),
  );
}

// =====================================================
// SHEET
// =====================================================
class _FilterMenuSheet extends StatefulWidget {
  final FilterMenu current;
  final Map<String, int> counts;

  const _FilterMenuSheet({required this.current, required this.counts});

  @override
  State<_FilterMenuSheet> createState() => _FilterMenuSheetState();
}

class _FilterMenuSheetState extends State<_FilterMenuSheet> {
  late FilterMenu _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.current;
  }

  String _categoryLabel(String key) => key == FilterMenu.semuaKategori
      ? 'Semua'
      : menuCategoryByKey(key).label;

  int get _matchCount {
    if (_draft.categories.isEmpty) {
      return widget.counts[FilterMenu.semuaKategori] ?? 0;
    }
    return _draft.categories
        .fold<int>(0, (sum, k) => sum + (widget.counts[k] ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final keys = widget.counts.keys.toList();
    return FilterSheetFrame(
      title: 'Filter menu',
      subtitle: 'Pilih kategori (bisa lebih dari 1)',
      canReset: !_draft.isDefault,
      matchCount: _matchCount,
      itemUnitLabel: 'menu',
      onReset: () => setState(() => _draft = const FilterMenu()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Kategori'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in keys)
                FilterChipX(
                  label: _categoryLabel(key),
                  count: widget.counts[key] ?? 0,
                  selected: key == FilterMenu.semuaKategori
                      ? _draft.categories.isEmpty
                      : _draft.categories.contains(key),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (key == FilterMenu.semuaKategori) {
                        _draft = const FilterMenu();
                      } else {
                        _draft = _draft.toggleCategory(key);
                      }
                    });
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

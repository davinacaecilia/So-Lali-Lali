import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show CategoryOption, kCategories;
import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/ingredient.dart' show Ingredient;
import '../purchase/purchase_widgets.dart'
    show PressScale, PurchaseStatusColors, PurchaseTokens, kPurchaseAccent;

// ============================ MODEL ============================
enum StokStatus { semua, aman, menipis, habis }

enum StokSort { nama, stokTersedikit, cepatKedaluwarsa }

@immutable
class StokFilter {
  final Set<String> categoryKeys;
  final StokStatus status;
  final StokSort sort;

  const StokFilter({
    this.categoryKeys = const {},
    this.status = StokStatus.semua,
    this.sort = StokSort.nama,
  });

  bool get isDefault =>
      categoryKeys.isEmpty &&
      status == StokStatus.semua &&
      sort == StokSort.nama;

  int get activeCount =>
      categoryKeys.length +
      (status != StokStatus.semua ? 1 : 0) +
      (sort != StokSort.nama ? 1 : 0);

  StokFilter copyWith({
    Set<String>? categoryKeys,
    StokStatus? status,
    StokSort? sort,
  }) =>
      StokFilter(
        categoryKeys: categoryKeys ?? this.categoryKeys,
        status: status ?? this.status,
        sort: sort ?? this.sort,
      );

  StokFilter toggleCategory(String key) {
    final next = Set<String>.from(categoryKeys);
    if (!next.add(key)) next.remove(key);
    return copyWith(categoryKeys: next);
  }

  static StokStatus statusOf(Ingredient b) {
    if (b.totalStock <= 0) return StokStatus.habis;
    if (b.totalStock <= b.minStock) return StokStatus.menipis;
    return StokStatus.aman;
  }

  List<Ingredient> apply(List<Ingredient> all, {String query = ''}) {
    final q = query.trim().toLowerCase();
    final filtered = all.where((b) {
      if (q.isNotEmpty && !b.name.toLowerCase().contains(q)) return false;
      if (categoryKeys.isNotEmpty && !categoryKeys.contains(b.categoryKey)) {
        return false;
      }
      if (status != StokStatus.semua && statusOf(b) != status) return false;
      return true;
    }).toList();

    switch (sort) {
      case StokSort.stokTersedikit:
        filtered.sort((a, b) => a.totalStock.compareTo(b.totalStock));
        break;
      case StokSort.cepatKedaluwarsa:
        filtered.sort((a, b) => a.shelfLifeValue.compareTo(b.shelfLifeValue));
        break;
      case StokSort.nama:
        filtered.sort((a, b) => a.name.compareTo(b.name));
        break;
    }
    return filtered;
  }

  // Simpan filter terakhir selama sesi user (reset saat ganti user/logout).
  static StokFilter _sessionFilter = const StokFilter();
  static String? _sessionUid;

  static StokFilter get session {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (_sessionUid != uid) {
      _sessionUid = uid;
      _sessionFilter = const StokFilter();
    }
    return _sessionFilter;
  }

  static set session(StokFilter value) {
    _sessionUid = FirebaseAuth.instance.currentUser?.uid;
    _sessionFilter = value;
  }
}

/// Tampilkan bottom sheet "Filter bahan".
Future<StokFilter?> showFilterBahan(
  BuildContext context, {
  StokFilter initial = const StokFilter(),
  List<Ingredient> bahan = const [],
}) {
  return showModalBottomSheet<StokFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FilterBahanSheet(initial: initial, bahan: bahan),
  );
}

// ============================ BOTTOM SHEET ============================
class _FilterBahanSheet extends StatefulWidget {
  final StokFilter initial;
  final List<Ingredient> bahan;

  const _FilterBahanSheet({required this.initial, required this.bahan});

  @override
  State<_FilterBahanSheet> createState() => _FilterBahanSheetState();
}

class _FilterBahanSheetState extends State<_FilterBahanSheet> {
  late StokFilter _draft;
  bool _hasScrollShadow = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  List<CategoryOption> get _availableCategories {
    final presentKeys = {for (final b in widget.bahan) b.categoryKey};
    if (presentKeys.isEmpty) return kCategories;
    return [
      for (final c in kCategories)
        if (presentKeys.contains(c.key) || _draft.categoryKeys.contains(c.key))
          c,
    ];
  }

  int _categoryCount(String? key) {
    return widget.bahan.where((b) {
      if (_draft.status != StokStatus.semua &&
          StokFilter.statusOf(b) != _draft.status) {
        return false;
      }
      if (key != null && b.categoryKey != key) return false;
      return true;
    }).length;
  }

  int _statusCount(StokStatus s) {
    return widget.bahan.where((b) {
      if (_draft.categoryKeys.isNotEmpty &&
          !_draft.categoryKeys.contains(b.categoryKey)) {
        return false;
      }
      if (s != StokStatus.semua && StokFilter.statusOf(b) != s) return false;
      return true;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final matchCount = _draft.apply(widget.bahan).length;
    const sc = PurchaseStatusColors.standard;
    final maxH = MediaQuery.of(context).size.height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Container(
        decoration: const BoxDecoration(
          color: KP.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ---------- HEADER ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: KP.line,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Filter bahan',
                              style: ks(20, w: FontWeight.w700, c: KP.ink),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Pilih kategori (bisa lebih dari 1) dan status stok',
                              style: ks(13, w: FontWeight.w400, c: KP.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        label: 'Tutup filter',
                        button: true,
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          borderRadius: BorderRadius.circular(22),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.close_rounded,
                              size: 22,
                              color: KP.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ---------- BODY ----------
            Flexible(
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  final show = n.metrics.pixels < n.metrics.maxScrollExtent - 2;
                  if (show != _hasScrollShadow) {
                    setState(() => _hasScrollShadow = show);
                  }
                  return false;
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kategori',
                        style: ks(14, w: FontWeight.w600, c: KP.ink),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilterChipX(
                            label: 'Semua',
                            count: _categoryCount(null),
                            selected: _draft.categoryKeys.isEmpty,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _draft =
                                  _draft.copyWith(categoryKeys: const {}));
                            },
                          ),
                          for (final cat in _availableCategories)
                            FilterChipX(
                              label: cat.label,
                              count: _categoryCount(cat.key),
                              selected: _draft.categoryKeys.contains(cat.key),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() =>
                                    _draft = _draft.toggleCategory(cat.key));
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      Text(
                        'Status stok',
                        style: ks(14, w: FontWeight.w600, c: KP.ink),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilterChipX(
                            label: 'Semua',
                            count: _statusCount(StokStatus.semua),
                            selected: _draft.status == StokStatus.semua,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _draft =
                                  _draft.copyWith(status: StokStatus.semua));
                            },
                          ),
                          FilterChipX(
                            label: 'Aman',
                            count: _statusCount(StokStatus.aman),
                            dotColor: sc.receivedFg,
                            selected: _draft.status == StokStatus.aman,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _draft =
                                  _draft.copyWith(status: StokStatus.aman));
                            },
                          ),
                          FilterChipX(
                            label: 'Menipis',
                            count: _statusCount(StokStatus.menipis),
                            dotColor: sc.waitingFg,
                            selected: _draft.status == StokStatus.menipis,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _draft =
                                  _draft.copyWith(status: StokStatus.menipis));
                            },
                          ),
                          FilterChipX(
                            label: 'Habis',
                            count: _statusCount(StokStatus.habis),
                            dotColor: sc.rejectedFg,
                            selected: _draft.status == StokStatus.habis,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _draft =
                                  _draft.copyWith(status: StokStatus.habis));
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      Text(
                        'Urutkan',
                        style: ks(14, w: FontWeight.w600, c: KP.ink),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: PurchaseTokens.card(),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            SortOptionTile(
                              label: 'Nama A-Z',
                              selected: _draft.sort == StokSort.nama,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() =>
                                    _draft = _draft.copyWith(sort: StokSort.nama));
                              },
                            ),
                            const Divider(height: 1, color: KP.line),
                            SortOptionTile(
                              label: 'Stok paling sedikit',
                              selected: _draft.sort == StokSort.stokTersedikit,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _draft = _draft.copyWith(
                                    sort: StokSort.stokTersedikit));
                              },
                            ),
                            const Divider(height: 1, color: KP.line),
                            SortOptionTile(
                              label: 'Segera kedaluwarsa',
                              selected:
                                  _draft.sort == StokSort.cepatKedaluwarsa,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _draft = _draft.copyWith(
                                    sort: StokSort.cepatKedaluwarsa));
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ---------- STICKY FOOTER ----------
            StickyFilterFooter(
              canReset: !_draft.isDefault,
              matchCount: matchCount,
              showShadow: _hasScrollShadow,
              onReset: () {
                HapticFeedback.selectionClick();
                setState(() => _draft = const StokFilter());
              },
              onApply: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context, _draft);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ============================ REUSABLE COMPONENTS ============================
class FilterChipX extends StatelessWidget {
  final String label;
  final int count;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  const FilterChipX({
    super.key,
    required this.label,
    required this.count,
    this.dotColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final dur = Duration(milliseconds: reduce ? 0 : 150);

    return Semantics(
      label: '$label, $count bahan',
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: count == 0 && !selected ? 0.5 : 1.0,
          child: AnimatedContainer(
            duration: dur,
            curve: PurchaseTokens.ease,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFFFF4E5) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? kPurchaseAccent : KP.line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: ks(
                    13,
                    w: selected ? FontWeight.w700 : FontWeight.w500,
                    c: selected ? kPurchaseAccent : KP.ink,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: ks(
                    12,
                    w: FontWeight.w600,
                    c: selected ? kPurchaseAccent : KP.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SortOptionTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SortOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: selected ? const Color(0xFFFFF4E5) : Colors.white,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: ks(
                    14,
                    w: selected ? FontWeight.w700 : FontWeight.w500,
                    c: selected ? kPurchaseAccent : KP.ink,
                  ),
                ),
              ),
              AnimatedScale(
                scale: selected ? 1.0 : 0.0,
                duration: Duration(milliseconds: reduce ? 0 : 150),
                curve: PurchaseTokens.ease,
                child: const Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: kPurchaseAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StickyFilterFooter extends StatelessWidget {
  final bool canReset;
  final int matchCount;
  final bool showShadow;
  final VoidCallback onReset;
  final VoidCallback onApply;
  final String unitLabel;

  const StickyFilterFooter({
    super.key,
    required this.canReset,
    required this.matchCount,
    required this.showShadow,
    required this.onReset,
    required this.onApply,
    this.unitLabel = 'bahan',
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final hasResults = matchCount > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: KP.line)),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ]
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      child: Row(
        children: [
          TextButton(
            onPressed: canReset ? onReset : null,
            style: TextButton.styleFrom(
              minimumSize: const Size(64, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(
              'Reset',
              style: ks(
                14,
                w: FontWeight.w700,
                c: canReset ? KP.navy : KP.inkSoft.withValues(alpha: 0.45),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PressScale(
              child: Material(
                color: hasResults
                    ? kPurchaseAccent
                    : KP.line.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: hasResults ? onApply : null,
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 48,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: Duration(milliseconds: reduce ? 0 : 150),
                        child: Text(
                          hasResults
                              ? 'Tampilkan $matchCount $unitLabel'
                              : 'Tidak ada $unitLabel yang cocok',
                          key: ValueKey('${matchCount}_$unitLabel'),
                          style: ks(
                            14,
                            w: FontWeight.w700,
                            c: hasResults ? Colors.white : KP.inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

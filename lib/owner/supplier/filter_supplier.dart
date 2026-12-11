import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../kitchen/kitchen_widgets.dart'
    show
        FilterChipX,
        FilterSectionLabel,
        FilterSheetFrame,
        PurchaseTokens,
        SortOptionTile;
import '../../purchasing/purchase/purchase_widgets.dart'
    show PurchaseStatusColors;

enum SupplierStatusFilter { semua, aktif, nonaktif }

enum SupplierSort { namaAz, namaZa, terbanyak, terbaru }

class FilterSupplier {
  final SupplierStatusFilter status;
  final SupplierSort sort;

  const FilterSupplier({
    this.status = SupplierStatusFilter.semua,
    this.sort = SupplierSort.namaAz,
  });

  bool get isDefault =>
      status == SupplierStatusFilter.semua && sort == SupplierSort.namaAz;

  int get activeCount =>
      (status != SupplierStatusFilter.semua ? 1 : 0) +
      (sort != SupplierSort.namaAz ? 1 : 0);

  FilterSupplier copyWith({
    SupplierStatusFilter? status,
    SupplierSort? sort,
  }) =>
      FilterSupplier(
        status: status ?? this.status,
        sort: sort ?? this.sort,
      );
}

Future<FilterSupplier?> showFilterSupplierSheet(
  BuildContext context, {
  required FilterSupplier current,
  required int totalCount,
  required int activeCount,
  required int inactiveCount,
}) {
  return showModalBottomSheet<FilterSupplier>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FilterSupplierSheet(
      initial: current,
      totalCount: totalCount,
      activeCount: activeCount,
      inactiveCount: inactiveCount,
    ),
  );
}

class FilterSupplierSheet extends StatefulWidget {
  final FilterSupplier initial;
  final int totalCount;
  final int activeCount;
  final int inactiveCount;

  const FilterSupplierSheet({
    super.key,
    required this.initial,
    required this.totalCount,
    required this.activeCount,
    required this.inactiveCount,
  });

  @override
  State<FilterSupplierSheet> createState() => _FilterSupplierSheetState();
}

class _FilterSupplierSheetState extends State<FilterSupplierSheet> {
  late FilterSupplier _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  int get _matchCount => switch (_draft.status) {
        SupplierStatusFilter.semua => widget.totalCount,
        SupplierStatusFilter.aktif => widget.activeCount,
        SupplierStatusFilter.nonaktif => widget.inactiveCount,
      };

  @override
  Widget build(BuildContext context) {
    const sc = PurchaseStatusColors.standard;

    return FilterSheetFrame(
      title: 'Filter supplier',
      subtitle: 'Pilih status keaktifan dan urutan tampilan',
      canReset: !_draft.isDefault,
      matchCount: _matchCount,
      onReset: () => setState(() => _draft = const FilterSupplier()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Status supplier'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: widget.totalCount,
                selected: _draft.status == SupplierStatusFilter.semua,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft =
                      _draft.copyWith(status: SupplierStatusFilter.semua));
                },
              ),
              FilterChipX(
                label: 'Aktif',
                count: widget.activeCount,
                dotColor: sc.receivedFg,
                selected: _draft.status == SupplierStatusFilter.aktif,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft =
                      _draft.copyWith(status: SupplierStatusFilter.aktif));
                },
              ),
              FilterChipX(
                label: 'Nonaktif',
                count: widget.inactiveCount,
                dotColor: sc.rejectedFg,
                selected: _draft.status == SupplierStatusFilter.nonaktif,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft =
                      _draft.copyWith(status: SupplierStatusFilter.nonaktif));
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
                  selected: _draft.sort == SupplierSort.namaAz,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: SupplierSort.namaAz));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Nama Z-A',
                  selected: _draft.sort == SupplierSort.namaZa,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: SupplierSort.namaZa));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Pemasok kategori terbanyak',
                  selected: _draft.sort == SupplierSort.terbanyak,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: SupplierSort.terbanyak));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Terbaru ditambahkan',
                  selected: _draft.sort == SupplierSort.terbaru,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: SupplierSort.terbaru));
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

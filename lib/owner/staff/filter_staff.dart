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

enum StaffStatusFilter { semua, aktif, nonaktif }

enum StaffSort { namaAz, namaZa, terbaru, terlama }

class FilterStaff {
  final StaffStatusFilter status;
  final StaffSort sort;

  const FilterStaff({
    this.status = StaffStatusFilter.semua,
    this.sort = StaffSort.namaAz,
  });

  bool get isDefault =>
      status == StaffStatusFilter.semua && sort == StaffSort.namaAz;

  int get activeCount =>
      (status != StaffStatusFilter.semua ? 1 : 0) +
      (sort != StaffSort.namaAz ? 1 : 0);

  FilterStaff copyWith({
    StaffStatusFilter? status,
    StaffSort? sort,
  }) =>
      FilterStaff(
        status: status ?? this.status,
        sort: sort ?? this.sort,
      );
}

Future<FilterStaff?> showFilterStaffSheet(
  BuildContext context, {
  required FilterStaff current,
  required int totalCount,
  required int activeCount,
  required int inactiveCount,
}) {
  return showModalBottomSheet<FilterStaff>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FilterStaffSheet(
      initial: current,
      totalCount: totalCount,
      activeCount: activeCount,
      inactiveCount: inactiveCount,
    ),
  );
}

class FilterStaffSheet extends StatefulWidget {
  final FilterStaff initial;
  final int totalCount;
  final int activeCount;
  final int inactiveCount;

  const FilterStaffSheet({
    super.key,
    required this.initial,
    required this.totalCount,
    required this.activeCount,
    required this.inactiveCount,
  });

  @override
  State<FilterStaffSheet> createState() => _FilterStaffSheetState();
}

class _FilterStaffSheetState extends State<FilterStaffSheet> {
  late FilterStaff _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
  }

  int get _matchCount => switch (_draft.status) {
        StaffStatusFilter.semua => widget.totalCount,
        StaffStatusFilter.aktif => widget.activeCount,
        StaffStatusFilter.nonaktif => widget.inactiveCount,
      };

  @override
  Widget build(BuildContext context) {
    const sc = PurchaseStatusColors.standard;

    return FilterSheetFrame(
      title: 'Filter staff',
      subtitle: 'Pilih status akun dan urutan tampilan',
      canReset: !_draft.isDefault,
      matchCount: _matchCount,
      itemUnitLabel: 'staff',
      onReset: () => setState(() => _draft = const FilterStaff()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Status akun'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: widget.totalCount,
                selected: _draft.status == StaffStatusFilter.semua,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StaffStatusFilter.semua));
                },
              ),
              FilterChipX(
                label: 'Aktif',
                count: widget.activeCount,
                dotColor: sc.receivedFg,
                selected: _draft.status == StaffStatusFilter.aktif,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StaffStatusFilter.aktif));
                },
              ),
              FilterChipX(
                label: 'Nonaktif',
                count: widget.inactiveCount,
                dotColor: sc.rejectedFg,
                selected: _draft.status == StaffStatusFilter.nonaktif,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft =
                      _draft.copyWith(status: StaffStatusFilter.nonaktif));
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
                  selected: _draft.sort == StaffSort.namaAz,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                        () => _draft = _draft.copyWith(sort: StaffSort.namaAz));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Nama Z-A',
                  selected: _draft.sort == StaffSort.namaZa,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                        () => _draft = _draft.copyWith(sort: StaffSort.namaZa));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Terbaru ditambahkan',
                  selected: _draft.sort == StaffSort.terbaru,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: StaffSort.terbaru));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Terlama ditambahkan',
                  selected: _draft.sort == StaffSort.terlama,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() =>
                        _draft = _draft.copyWith(sort: StaffSort.terlama));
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

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../kasir/kasir_widgets.dart' show showCustomDateRangeDialog;
import '../purchasing/purchase/purchase_widgets.dart' show PurchaseStatusColors;
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

class RestockFilter {
  final DateTimeRange? periode; // null = semua tanggal
  final Set<RestockStatus> status; // kosong = semua status

  const RestockFilter({this.periode, this.status = const {}});

  bool get isDefault => periode == null && status.isEmpty;

  int get activeCount => (periode != null ? 1 : 0) + status.length;

  RestockFilter copyWith({
    DateTimeRange? periode,
    bool clearPeriode = false,
    Set<RestockStatus>? status,
  }) =>
      RestockFilter(
        periode: clearPeriode ? null : (periode ?? this.periode),
        status: status ?? this.status,
      );

  RestockFilter toggleStatus(RestockStatus s) {
    final next = Set<RestockStatus>.from(status);
    if (!next.add(s)) next.remove(s);
    return copyWith(status: next);
  }

  bool cocok(RestockRequest r) {
    if (status.isNotEmpty && !status.contains(r.status)) return false;
    if (periode != null) {
      final p = periode!;
      final mulai = DateTime(p.start.year, p.start.month, p.start.day);
      final akhir = DateTime(p.end.year, p.end.month, p.end.day)
          .add(const Duration(days: 1));
      if (r.waktu.isBefore(mulai) || !r.waktu.isBefore(akhir)) return false;
    }
    return true;
  }
}

Future<RestockFilter?> showFilterRiwayatRestockSheet(
  BuildContext context,
  RestockFilter current,
) {
  return showKSheet<RestockFilter>(context, (_) => _Sheet(initial: current));
}

class _Sheet extends StatefulWidget {
  final RestockFilter initial;
  const _Sheet({required this.initial});

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late RestockFilter _draft = widget.initial;

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final res = await showCustomDateRangeDialog(
      context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initial: _draft.periode,
    );
    if (res != null) setState(() => _draft = _draft.copyWith(periode: res));
  }

  int _statusCount(List<RestockRequest> all, RestockStatus s) {
    return all.where((r) {
      final withoutStatus = _draft.copyWith(status: const {});
      if (!withoutStatus.cocok(r)) return false;
      return r.status == s;
    }).length;
  }

  Color _dotFor(RestockStatus s) {
    const sc = PurchaseStatusColors.standard;
    return switch (s) {
      RestockStatus.selesai => sc.receivedFg,
      RestockStatus.diproses => sc.shippingFg,
      RestockStatus.menunggu => sc.waitingFg,
      RestockStatus.ditolak => sc.rejectedFg,
    };
  }

  @override
  Widget build(BuildContext context) {
    final all = KitchenStore.instance.requests;
    final matchCount = all.where(_draft.cocok).length;
    final teks = _draft.periode == null
        ? 'Pilih rentang tanggal'
        : '${formatTanggalPanjang(_draft.periode!.start)} - ${formatTanggalPanjang(_draft.periode!.end)}';

    return FilterSheetFrame(
      title: 'Filter riwayat request',
      subtitle: 'Pilih periode dan status request restock',
      canReset: !_draft.isDefault,
      matchCount: matchCount,
      itemUnitLabel: 'request',
      onReset: () => setState(() => _draft = const RestockFilter()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Periode'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: KDropdownField(
            height: 48,
            text: teks,
            isPlaceholder: _draft.periode == null,
            onTap: _pilihTanggal,
            leading: const Icon(Icons.calendar_today_outlined,
                size: 18, color: KP.ink),
          ),
        ),
        const FilterSectionLabel('Status request'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _tampil)
                FilterChipX(
                  label: s.label,
                  count: _statusCount(all, s),
                  dotColor: _dotFor(s),
                  selected: _draft.status.contains(s),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft = _draft.toggleStatus(s));
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  static const _tampil = [
    RestockStatus.selesai,
    RestockStatus.diproses,
    RestockStatus.menunggu,
    RestockStatus.ditolak,
  ];
}

import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT;
import '../kitchen/kitchen_widgets.dart' show FilterSectionLabel;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart'
    show
        KasirSheetHeader,
        KasirStickyFilterFooter,
        showCustomDateRangeDialog,
        showKasirSheet;

/// Hasil filter Riwayat.
class RiwayatFilter {
  final DateTimeRange? periode; // null = semua tanggal
  const RiwayatFilter({this.periode});

  bool get aktif => periode != null;

  bool cocok(Transaksi t) {
    if (periode != null) {
      final mulai = DateTime(periode!.start.year, periode!.start.month, periode!.start.day);
      final akhir = DateTime(periode!.end.year, periode!.end.month, periode!.end.day)
          .add(const Duration(days: 1));
      if (t.waktu.isBefore(mulai) || !t.waktu.isBefore(akhir)) return false;
    }
    return true;
  }
}

Future<RiwayatFilter?> showRiwayatFilterSheet(
  BuildContext context,
  RiwayatFilter current,
) {
  return showKasirSheet<RiwayatFilter>(
    context,
    (_) => _RiwayatFilterSheet(initial: current),
  );
}

class _RiwayatFilterSheet extends StatefulWidget {
  final RiwayatFilter initial;
  const _RiwayatFilterSheet({required this.initial});

  @override
  State<_RiwayatFilterSheet> createState() => _RiwayatFilterSheetState();
}

class _RiwayatFilterSheetState extends State<_RiwayatFilterSheet> {
  late DateTimeRange? _periode = widget.initial.periode;

  RiwayatFilter get _draft => RiwayatFilter(periode: _periode);

  int get _matchCount =>
      KasirStore.instance.riwayat.where(_draft.cocok).length;

  Future<void> _pilihTanggal() async {
    final res = await showCustomDateRangeDialog(context, initial: _periode);
    if (res != null) setState(() => _periode = res);
  }

  @override
  Widget build(BuildContext context) {
    final teksPeriode = _periode == null
        ? 'Pilih Rentang Tanggal'
        : '${formatTanggal(_periode!.start)} - ${formatTanggal(_periode!.end)}';

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KasirSheetHeader(
            title: 'Filter Riwayat',
            subtitle: 'Pilih rentang tanggal untuk menyaring transaksi',
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FilterSectionLabel('Periode'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: _pilihTanggal,
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: _periode != null ? KP.orange : KP.line,
                          width: _periode != null ? 1.5 : 1,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: KP.cream,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: KP.brown,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              teksPeriode,
                              style: ks(
                                KT.secondary,
                                w: _periode == null
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                                c: _periode == null ? KP.inkSoft : KP.ink,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 22,
                            color: KP.navy,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          KasirStickyFilterFooter(
            canReset: _draft.aktif,
            matchCount: _matchCount,
            showShadow: false,
            unitLabel: 'transaksi',
            onReset: () => setState(() => _periode = null),
            onApply: () => Navigator.pop(context, _draft),
          ),
        ],
      ),
    );
  }
}

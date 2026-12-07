import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT;
import '../kitchen/kitchen_widgets.dart' show FilterSectionLabel;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart'
    show KasirSheetHeader, KasirStickyFilterFooter, showKasirSheet;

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
    final res = await showDialog<DateTimeRange>(
      context: context,
      builder: (_) => _KasirDateRangeDialog(initial: _periode),
    );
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

class _KasirDateRangeDialog extends StatefulWidget {
  final DateTimeRange? initial;
  const _KasirDateRangeDialog({this.initial});

  @override
  State<_KasirDateRangeDialog> createState() => _KasirDateRangeDialogState();
}

class _KasirDateRangeDialogState extends State<_KasirDateRangeDialog> {
  static const _bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _hari = ['MIN', 'SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB'];

  late int _year;
  late int _month;
  DateTime? _start;
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    final base = widget.initial?.start ?? DateTime.now();
    _year = base.year;
    _month = base.month;
    if (widget.initial != null) {
      _start = DateUtils.dateOnly(widget.initial!.start);
      _end = DateUtils.dateOnly(widget.initial!.end);
    }
  }

  List<int> get _years {
    final now = DateTime.now().year;
    return [for (var y = now - 2; y <= now + 1; y++) y];
  }

  List<DateTime> _calendarDays() {
    final first = DateTime(_year, _month, 1);
    final leading = first.weekday % 7; // Sunday = 0
    final gridStart = first.subtract(Duration(days: leading));
    final daysInMonth = DateUtils.getDaysInMonth(_year, _month);
    final totalCells = ((leading + daysInMonth) <= 35) ? 35 : 42;
    return [
      for (var i = 0; i < totalCells; i++)
        DateTime(gridStart.year, gridStart.month, gridStart.day + i),
    ];
  }

  void _onTapDay(DateTime day) {
    final d = DateUtils.dateOnly(day);
    setState(() {
      if (_start == null || _end != null) {
        _start = d;
        _end = null;
      } else {
        if (d.isBefore(_start!)) {
          _end = _start;
          _start = d;
        } else {
          _end = d;
        }
      }
      _year = d.year;
      _month = d.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final days = _calendarDays();
    final badgeDay = (_end ?? _start ?? today).day.toString().padLeft(2, '0');
    final canConfirm = _start != null;

    final rangeText = _start == null
        ? 'Pilih tanggal mulai & akhir'
        : _end == null
            ? '${formatTanggal(_start!)} — Pilih tanggal akhir'
            : '${formatTanggal(_start!)} — ${formatTanggal(_end!)}';

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Tanggal',
                        style: ks(22, w: FontWeight.w800, c: KP.ink),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _DropdownPill<int>(
                            value: _month,
                            items: [
                              for (var m = 1; m <= 12; m++)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(_bulan[m - 1]),
                                ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _month = v);
                            },
                          ),
                          const SizedBox(width: 8),
                          _DropdownPill<int>(
                            value: _year,
                            items: [
                              for (final y in _years)
                                DropdownMenuItem(value: y, child: Text('$y')),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _year = v);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _CalendarBadge(dayText: badgeDay),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: KP.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                rangeText,
                textAlign: TextAlign.center,
                style: ks(KT.caption, w: FontWeight.w700, c: KP.brown),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < _hari.length; i++)
                  Expanded(
                    child: Center(
                      child: Text(
                        _hari[i],
                        style: ks(
                          11,
                          w: FontWeight.w700,
                          c: i == 0 ? KP.orange : KP.ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < days.length ~/ 7; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _DayCell(
                          day: days[row * 7 + col],
                          inMonth: days[row * 7 + col].month == _month,
                          isSunday: col == 0,
                          isToday: days[row * 7 + col] == today,
                          start: _start,
                          end: _end,
                          onTap: () => _onTapDay(days[row * 7 + col]),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(72, 46),
                  ),
                  child: Text(
                    'Batal',
                    style: ks(KT.secondary, w: FontWeight.w700, c: KP.inkSoft),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Material(
                    color: canConfirm
                        ? KP.orange
                        : KP.line.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                    elevation: canConfirm ? 2 : 0,
                    shadowColor: KP.orange.withValues(alpha: 0.4),
                    child: InkWell(
                      onTap: !canConfirm
                          ? null
                          : () => Navigator.pop(
                                context,
                                DateTimeRange(
                                  start: _start!,
                                  end: _end ?? _start!,
                                ),
                              ),
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 46,
                        child: Center(
                          child: Text(
                            'Konfirmasi',
                            style: ks(
                              KT.secondary,
                              w: FontWeight.w700,
                              c: canConfirm ? Colors.white : KP.inkSoft,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownPill<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _DropdownPill({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: KP.bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: KP.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isDense: true,
          borderRadius: BorderRadius.circular(14),
          dropdownColor: Colors.white,
          icon: const Icon(
            Icons.arrow_drop_down_rounded,
            color: KP.inkSoft,
            size: 20,
          ),
          style: ks(13, w: FontWeight.w600, c: KP.ink),
        ),
      ),
    );
  }
}

class _CalendarBadge extends StatelessWidget {
  final String dayText;
  const _CalendarBadge({required this.dayText});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 66,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            top: 0,
            left: 14,
            child: Container(
              width: 7,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFFD84315),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 14,
            child: Container(
              width: 7,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFFD84315),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Container(
            width: 62,
            height: 58,
            decoration: BoxDecoration(
              color: KP.orange,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: KP.orange.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              dayText,
              style: ks(26, w: FontWeight.w800, c: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool inMonth;
  final bool isSunday;
  final bool isToday;
  final DateTime? start;
  final DateTime? end;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isSunday,
    required this.isToday,
    required this.start,
    required this.end,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isStart = start != null && day == start;
    final isEnd = end != null && day == end;
    final isEndpoint = isStart || isEnd;
    final inRange =
        start != null && end != null && day.isAfter(start!) && day.isBefore(end!);
    final showRangeBg =
        start != null && end != null && start != end && (inRange || isEndpoint);

    Color textColor;
    if (isEndpoint) {
      textColor = Colors.white;
    } else if (!inMonth) {
      textColor = KP.inkSoft.withValues(alpha: 0.35);
    } else if (isSunday || isToday) {
      textColor = KP.orange;
    } else {
      textColor = KP.ink;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: showRangeBg ? KP.cream : Colors.transparent,
          borderRadius: isStart && end != null
              ? const BorderRadius.horizontal(left: Radius.circular(12))
              : isEnd && start != null
                  ? const BorderRadius.horizontal(right: Radius.circular(12))
                  : null,
        ),
        alignment: Alignment.center,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isEndpoint ? KP.orange : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                day.day.toString().padLeft(2, '0'),
                style: ks(
                  13,
                  w: (isEndpoint || isToday) ? FontWeight.w700 : FontWeight.w600,
                  c: textColor,
                ),
              ),
              if (isToday && !isEndpoint)
                Container(
                  width: 14,
                  height: 2,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: KP.orange,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

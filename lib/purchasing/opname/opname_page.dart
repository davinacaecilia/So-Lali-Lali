import 'package:flutter/material.dart';

import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/opname_data.dart';
import '../../services/opname_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/opname_session_card.dart';
import '../partials/colors.dart';
import '../partials/navbar.dart';
import '../purchase/purchase_widgets.dart' show SheetDropdownField;
import '../terima/terima_common.dart';
import 'hasil_opname.dart';
import 'input_opname.dart';

const List<String> _namaBulan = [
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

// ============================ PAGE ============================
class OpnamePage extends StatefulWidget {
  const OpnamePage({super.key});

  @override
  State<OpnamePage> createState() => _OpnamePageState();
}

class _OpnamePageState extends State<OpnamePage> {
  late int _tahun = DateTime.now().year;
  late int _bulan = DateTime.now().month;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    OpnameService.instance.ensureCurrentWeekSession().catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final nowYear = DateTime.now().year;
    final years = [for (var y = nowYear; y >= nowYear - 2; y--) y];
    final layout = KasirAdaptive.of(context);

    return PurchasingPageScaffold(
      currentIndex: 4,
      backgroundColor: AppColors.background,
      body: StreamBuilder<List<OpnameSession>>(
        stream: OpnameService.instance.watchAll(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat data opname.',
                      style: ts(13, FontWeight.w600, AppColors.brownDark),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: ts(11, FontWeight.w400, AppColors.subText),
                    ),
                  ],
                ),
              ),
            );
          }

          final all = snapshot.data ?? const <OpnameSession>[];
          final filtered = all
              .where((s) =>
                  (s.startDate.year == _tahun && s.startDate.month == _bulan) ||
                  (s.endDate.year == _tahun && s.endDate.month == _bulan))
              .toList();

          final filterRow = Row(children: [
            Expanded(
              child: _Drop<int>(
                value: _tahun,
                items: years,
                labelOf: (y) => '$y',
                sheetTitle: 'Pilih Tahun',
                onChanged: (y) => setState(() => _tahun = y),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Drop<int>(
                value: _bulan,
                items: [for (var m = 1; m <= 12; m++) m],
                labelOf: (m) => _namaBulan[m - 1],
                sheetTitle: 'Pilih Bulan',
                onChanged: (m) => setState(() => _bulan = m),
              ),
            ),
          ]);

          final emptyCard = AppEmptyState(
            icon: Icons.fact_check_outlined,
            title: 'Belum ada sesi opname',
            subtitle:
                'Belum ada sesi opname di ${_namaBulan[_bulan - 1]} $_tahun.',
            showSubtitle: true,
          );

          if (layout.isTablet) {
            final padH = layout.horizontalPadding;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  padH, 20, padH, 24 + AppBottomNav.clearance(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  filterRow,
                  const SizedBox(height: 16),
                  Text(
                    'Riwayat Opname',
                    style: ks(17, w: FontWeight.w700, c: KP.ink),
                  ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    emptyCard
                  else
                    AdaptiveCardGrid(
                      children: [
                        for (final o in filtered)
                          OpnameSessionCard(
                            session: o,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => o.status == OpnameStatus.draft
                                    ? InputOpnamePage(sessionId: o.id)
                                    : HasilOpnamePage(
                                        sessionId: o.id,
                                        waiting:
                                            o.status == OpnameStatus.menunggu,
                                      ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                25, 22, 25, 24 + AppBottomNav.clearance(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                filterRow,
                const SizedBox(height: 14),
                Text(
                  'Riwayat Opname',
                  style: ks(17, w: FontWeight.w700, c: KP.ink),
                ),
                const SizedBox(height: 10),
                if (filtered.isEmpty)
                  emptyCard
                else
                  for (final o in filtered) ...[
                    OpnameSessionCard(
                      session: o,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => o.status == OpnameStatus.draft
                              ? InputOpnamePage(sessionId: o.id)
                              : HasilOpnamePage(
                                  sessionId: o.id,
                                  waiting: o.status == OpnameStatus.menunggu,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Drop<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String Function(T) labelOf;
  final String sheetTitle;
  final ValueChanged<T> onChanged;

  const _Drop({
    required this.value,
    required this.items,
    required this.labelOf,
    required this.sheetTitle,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SheetDropdownField<T>(
        value: value,
        items: items,
        labelOf: labelOf,
        sheetTitle: sheetTitle,
        height: 48,
        borderRadius: 14,
        borderColor: KP.line,
        iconColor: KP.navy,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: ts(14, FontWeight.w600, KP.ink),
        onChanged: onChanged,
      );
}

class _DraftOpnamePreview extends StatelessWidget {
  final OpnameSession session;
  final VoidCallback onInput;

  const _DraftOpnamePreview({
    required this.session,
    required this.onInput,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(session.title, style: ts(20, FontWeight.w700, KP.ink)),
          const SizedBox(height: 4),
          Text(session.dateRangeLabel,
              style: ts(14, FontWeight.w400, KP.inkSoft)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: KP.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: KP.line),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Progress Penghitungan',
                    style: ts(14, FontWeight.w600, KP.inkSoft)),
                Text('${session.countedCount} / ${session.totalCount} bahan',
                    style: ts(14, FontWeight.w700, KP.brown)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: onInput,
              icon: const Icon(Icons.edit_note_rounded, size: 20),
              label: Text(
                'Lanjutkan Input Opname',
                style: ts(15, FontWeight.w700, Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: KP.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

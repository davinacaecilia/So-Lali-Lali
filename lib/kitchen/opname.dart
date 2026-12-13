import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../models/opname_data.dart' as model;
import '../services/opname_service.dart';
import '../widgets/adaptive_layout.dart';
import '../widgets/opname_session_card.dart';
import 'detail_hasil_opname.dart';
import 'input_opname.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

/// Tab Opname: daftar sesi opname mingguan + filter tahun & bulan.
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

  void _bukaSesi(model.OpnameSession session) {
    final Widget page = session.status == model.OpnameStatus.draft
        ? InputOpnamePage(sessionId: session.id)
        : DetailHasilOpnamePage(sessionId: session.id);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final bawah = KitchenBottomNav.clearance(context);
    final nowYear = DateTime.now().year;
    final years = [for (var y = nowYear; y >= nowYear - 2; y--) y];
    final layout = KasirAdaptive.of(context);

    final filterRow = Row(
      children: [
        Expanded(
          child: SheetDropdownField<int>(
            value: _tahun,
            items: years,
            labelOf: (y) => '$y',
            sheetTitle: 'Pilih Tahun',
            height: 48,
            borderRadius: 14,
            borderColor: KP.line,
            iconColor: KP.navy,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            textStyle: ks(14, w: FontWeight.w600, c: KP.ink),
            onChanged: (y) => setState(() => _tahun = y),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SheetDropdownField<int>(
            value: _bulan,
            items: [for (var m = 1; m <= 12; m++) m],
            labelOf: (m) => namaBulan[m - 1],
            sheetTitle: 'Pilih Bulan',
            height: 48,
            borderRadius: 14,
            borderColor: KP.line,
            iconColor: KP.navy,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            textStyle: ks(14, w: FontWeight.w600, c: KP.ink),
            onChanged: (m) => setState(() => _bulan = m),
          ),
        ),
      ],
    );

    return StreamBuilder<List<model.OpnameSession>>(
      stream: OpnameService.instance.watchAll(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: KP.orange),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Text(
                'Gagal memuat data opname.\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: ks(14, c: KColors.muted),
              ),
            ),
          );
        }

        final all = snapshot.data ?? const <model.OpnameSession>[];
        final list = all
            .where((s) =>
                (s.startDate.year == _tahun && s.startDate.month == _bulan) ||
                (s.endDate.year == _tahun && s.endDate.month == _bulan))
            .toList();

        final emptyBox = AppEmptyState(
          icon: Icons.fact_check_outlined,
          title: 'Belum ada sesi opname',
          subtitle:
              'Belum ada sesi opname di ${namaBulan[_bulan - 1]} $_tahun.',
          showSubtitle: true,
        );

        if (layout.isTablet) {
          final padH = layout.horizontalPadding;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padH, 18, padH, bawah + 24),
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
                if (list.isEmpty)
                  emptyBox
                else
                  AdaptiveCardGrid(
                    children: [
                      for (final s in list)
                        OpnameSessionCard(
                          session: s,
                          onTap: () => _bukaSesi(s),
                        ),
                    ],
                  ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: filterRow,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                'Riwayat Opname',
                style: ks(17, w: FontWeight.w700, c: KP.ink),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: emptyBox,
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(20, 4, 20, bawah + 16),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => OpnameSessionCard(
                        session: list[i],
                        onTap: () => _bukaSesi(list[i]),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _KitchenDraftOpnamePreview extends StatelessWidget {
  final model.OpnameSession session;
  final VoidCallback onInput;

  const _KitchenDraftOpnamePreview({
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
          Text(session.title, style: ks(20, w: FontWeight.w700, c: KP.ink)),
          const SizedBox(height: 4),
          Text(session.dateRangeLabel, style: ks(14, c: KP.inkSoft)),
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
                    style: ks(14, w: FontWeight.w600, c: KP.inkSoft)),
                Text('${session.countedCount} / ${session.totalCount} bahan',
                    style: ks(14, w: FontWeight.w700, c: KP.brown)),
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
                style: ks(15, w: FontWeight.w700, c: Colors.white),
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

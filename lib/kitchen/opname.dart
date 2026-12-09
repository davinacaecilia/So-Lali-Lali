import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../models/opname_data.dart' as model;
import '../services/opname_service.dart';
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Row(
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
          ),
        ),
        Expanded(
          child: StreamBuilder<List<model.OpnameSession>>(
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
                      (s.startDate.year == _tahun &&
                          s.startDate.month == _bulan) ||
                      (s.endDate.year == _tahun && s.endDate.month == _bulan))
                  .toList();

              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 32, horizontal: 16),
                      decoration: kCardDecoration(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            size: 36,
                            color: KP.inkSoft,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada sesi opname di ${namaBulan[_bulan - 1]} $_tahun',
                            textAlign: TextAlign.center,
                            style: ks(13, w: FontWeight.w500, c: KP.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: EdgeInsets.fromLTRB(20, 4, 20, bawah + 16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) => OpnameSessionCard(
                  session: list[i],
                  onTap: () => _bukaSesi(list[i]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

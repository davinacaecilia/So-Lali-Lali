import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../models/opname_data.dart' as model;
import '../services/opname_service.dart';
import '../widgets/opname_session_card.dart';
import 'detail_hasil_opname.dart';
import 'input_opname.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

/// Tab Opname: daftar opname mingguan (Senin–Minggu) + filter tahun & bulan.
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

  Future<void> _pilihTahun() async {
    final now = DateTime.now();
    final res = await pilihDariList<int>(
      context,
      judul: 'Pilih Tahun',
      items: [for (var y = now.year; y >= now.year - 2; y--) y],
      labelOf: (y) => '$y',
    );
    if (res != null) setState(() => _tahun = res);
  }

  Future<void> _pilihBulan() async {
    final res = await pilihDariList<int>(
      context,
      judul: 'Pilih Bulan',
      items: [for (var m = 1; m <= 12; m++) m],
      labelOf: (m) => namaBulan[m - 1],
    );
    if (res != null) setState(() => _bulan = res);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(25, 23, 25, 14),
          child: Row(
            children: [
              Expanded(
                child: KDropdownField(
                  text: '$_tahun',
                  height: 48,
                  onTap: _pilihTahun,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: KDropdownField(
                  text: namaBulan[_bulan - 1],
                  height: 48,
                  onTap: _pilihBulan,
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
                  child: CircularProgressIndicator(color: KColors.amber),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(25),
                    child: Text(
                      'Gagal memuat data opname.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: ks(13, c: KColors.muted),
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
                return Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 25),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 32, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: KColors.border),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.assignment_outlined,
                            size: 36,
                            color: KColors.muted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada sesi opname di ${namaBulan[_bulan - 1]} $_tahun',
                            textAlign: TextAlign.center,
                            style: ks(13, w: FontWeight.w500, c: KColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(25, 0, 25, 24),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final s = list[i];
                  return OpnameSessionCard(
                    session: s,
                    onTap: () {
                      final Widget page = s.status == model.OpnameStatus.draft
                          ? InputOpnamePage(sessionId: s.id)
                          : DetailHasilOpnamePage(sessionId: s.id);
                      Navigator.push(
                          context, MaterialPageRoute(builder: (_) => page));
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

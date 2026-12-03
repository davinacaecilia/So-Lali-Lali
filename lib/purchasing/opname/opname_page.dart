import 'package:flutter/material.dart';

import '../../models/opname_data.dart';
import '../../services/opname_service.dart';
import '../../widgets/opname_session_card.dart';
import '../partials/colors.dart';
import '../partials/header.dart';
import '../partials/navbar.dart';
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

  @override
  void initState() {
    super.initState();
    OpnameService.instance.ensureCurrentWeekSession().catchError((_) => null);
  }

  @override
  Widget build(BuildContext context) {
    final nowYear = DateTime.now().year;
    final years = [for (var y = nowYear; y >= nowYear - 2; y--) y];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: StreamBuilder<List<OpnameSession>>(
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
                        (s.startDate.year == _tahun &&
                            s.startDate.month == _bulan) ||
                        (s.endDate.year == _tahun && s.endDate.month == _bulan))
                    .toList();

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(25, 22, 25, 24),
                  child: Column(
                    children: [
                      Row(children: [
                        Expanded(
                          child: _Drop<int>(
                            value: _tahun,
                            items: years,
                            labelOf: (y) => '$y',
                            onChanged: (y) => setState(() => _tahun = y),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Drop<int>(
                            value: _bulan,
                            items: [for (var m = 1; m <= 12; m++) m],
                            labelOf: (m) => _namaBulan[m - 1],
                            onChanged: (m) => setState(() => _bulan = m),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      if (filtered.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              vertical: 32, horizontal: 16),
                          decoration: cardDeco(),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.assignment_outlined,
                                size: 36,
                                color: AppColors.subText,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Belum ada sesi opname di ${_namaBulan[_bulan - 1]} $_tahun',
                                textAlign: TextAlign.center,
                                style:
                                    ts(12, FontWeight.w500, AppColors.subText),
                              ),
                            ],
                          ),
                        )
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
                                        waiting:
                                            o.status == OpnameStatus.menunggu,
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
          ),
          const AppBottomNav(currentIndex: 4),
        ],
      ),
    );
  }
}

class _Drop<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  const _Drop({
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: cardDeco(),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.brown),
            style: ts(13, FontWeight.w500, AppColors.brownDark),
            items: [
              for (final o in items)
                DropdownMenuItem(value: o, child: Text(labelOf(o))),
            ],
            onChanged: (x) {
              if (x != null) onChanged(x);
            },
          ),
        ),
      );
}

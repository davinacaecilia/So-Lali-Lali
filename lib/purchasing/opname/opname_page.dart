import 'package:flutter/material.dart';

import '../../models/opname_data.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/opname_service.dart';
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
  bool _creating = false;

  Future<void> _buatSesi() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      final id = await OpnameService.instance.createSession();
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => InputOpnamePage(sessionId: id)),
      );
    } on ServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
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
                        s.startDate.year == _tahun &&
                        s.startDate.month == _bulan)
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
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _creating ? null : _buatSesi,
                        icon: _creating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Icon(
                                Icons.add_circle_outline,
                                size: 18,
                                color: AppColors.primary,
                              ),
                        label: Text(
                          _creating ? 'Menyiapkan...' : 'Buat Sesi Opname Baru',
                          style: ts(13, FontWeight.w600, AppColors.primary),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 42),
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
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
                          _Card(session: o),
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

class _Card extends StatelessWidget {
  final OpnameSession session;
  const _Card({required this.session});

  @override
  Widget build(BuildContext context) {
    final draft = session.status == OpnameStatus.draft;
    final done = session.status == OpnameStatus.selesai;
    final rejected = session.status == OpnameStatus.ditolak ||
        (draft && session.note != null && session.note!.isNotEmpty);
    final Color bg = done
        ? AppColors.disetujuiBg
        : (rejected ? AppColors.ditolakBg : AppColors.menungguBg);
    final Color fg = done
        ? AppColors.disetujuiText
        : (rejected ? AppColors.ditolakText : AppColors.menungguText);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => draft
                ? InputOpnamePage(sessionId: session.id)
                : HasilOpnamePage(
                    sessionId: session.id,
                    waiting: session.status == OpnameStatus.menunggu,
                  ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(),
          child: Column(children: [
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: draft ? AppColors.iconTile : AppColors.disetujuiBg,
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Icon(
                  draft ? Icons.assignment_outlined : Icons.check,
                  color: draft ? AppColors.iconBrown : AppColors.disetujuiText,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.title,
                        style: ts(14, FontWeight.w600, AppColors.brownDark),
                      ),
                      Text(
                        session.dateRangeLabel,
                        style: ts(11, FontWeight.w400, AppColors.subText),
                      ),
                      if (session.submittedTimeLabel.isNotEmpty)
                        Text(
                          session.submittedTimeLabel,
                          style: ts(10, FontWeight.w400, AppColors.subText),
                        ),
                    ]),
              ),
              if (draft)
                TBadge(
                  session.countedCount == 0
                      ? 'Belum Diisi'
                      : '${session.countedCount}/${session.totalCount}',
                  AppColors.menungguBg,
                  AppColors.menungguText,
                ),
              const Icon(Icons.chevron_right,
                  size: 20, color: AppColors.subText),
            ]),
            if (session.statusNote != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: bg, borderRadius: BorderRadius.circular(4)),
                child: Text(session.statusNote!,
                    style: ts(10, FontWeight.w500, fg)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

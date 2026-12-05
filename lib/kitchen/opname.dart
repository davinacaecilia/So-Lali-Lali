import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../models/opname_data.dart' as model;
import '../services/ingredient_service.dart' show ServiceException;
import '../services/opname_service.dart';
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
  bool _creating = false;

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

  Future<void> _buatSesi() async {
  if (_creating) return;
  setState(() => _creating = true);
  try {
    final id = await OpnameService.instance.ensureCurrentWeekSession();
    if (!mounted) return;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada bahan aktif untuk di-opname.'),
        ),
      );
      return;
    }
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
    final bawah = KitchenBottomNav.clearance(context);
    return Stack(
      children: [
        Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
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
                      s.startDate.year == _tahun &&
                      s.startDate.month == _bulan)
                  .toList();

              if (list.isEmpty) {
                return Center(
                  child: Text(
                    'Belum ada sesi opname di bulan ini',
                    style: ks(14, c: KColors.muted),
                  ),
                );
              }

              return ListView.builder(
                padding: EdgeInsets.only(top: 4, bottom: bawah + 80),
                itemCount: list.length,
                itemBuilder: (context, i) => _SesiCard(session: list[i]),
              );
            },
          ),
        ),
      ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: bawah + 12,
          child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: KButton(
            label: _creating ? 'Membuat Sesi...' : '+ Mulai Opname',
            onPressed: _creating ? null : _buatSesi,
          ),
        ),
        ),
      ],
    );
  }
}

class _SesiCard extends StatelessWidget {
  final model.OpnameSession session;
  const _SesiCard({required this.session});

  void _buka(BuildContext context) {
    final Widget page = session.status == model.OpnameStatus.draft
        ? InputOpnamePage(sessionId: session.id)
        : DetailHasilOpnamePage(sessionId: session.id);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final draft = session.status == model.OpnameStatus.draft;
    final hasRejectNote =
        draft && session.note != null && session.note!.isNotEmpty;
    final (bulatBg, bulatFg, bulatIcon) = switch (session.status) {
      model.OpnameStatus.menunggu => (
          statusColors('Rusak').$1,
          statusColors('Rusak').$2,
          Icons.access_time_rounded,
        ),
      model.OpnameStatus.ditolak => (
          KColors.redBg,
          KColors.red,
          Icons.close_rounded,
        ),
      _ => (const Color(0xFF1E8E4E), Colors.white, Icons.check),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: KP.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _buka(context),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  children: [
                    draft
                        ? Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: KColors.iconBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.assignment_outlined,
                              color: KColors.brown,
                              size: 30,
                            ),
                          )
                        : SizedBox(
                            width: 62,
                            height: 62,
                            child: Center(
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: bulatBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  bulatIcon,
                                  color: bulatFg,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.title,
                            style: ks(16, w: FontWeight.w700),
                          ),
                          Text(
                            session.dateRangeLabel,
                            style: ks(13, c: KColors.inkSoft),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${session.countedCount}/${session.totalCount} Bahan',
                            style: ks(
                              12,
                              w: FontWeight.w700,
                              c: const Color(0xFF8A5A00),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: KColors.muted,
                    ),
                  ],
                ),
              ),
              if (!draft || hasRejectNote)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (hasRejectNote ||
                            session.status == model.OpnameStatus.ditolak)
                        ? KColors.redBg
                        : const Color(0xFFFFE6C8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: ks(
                        11,
                        c: (hasRejectNote ||
                                session.status == model.OpnameStatus.ditolak)
                            ? KColors.red
                            : const Color(0xFF8A5A00),
                      ),
                      children: [
                        if (!hasRejectNote) ...[
                          const TextSpan(
                            text: 'Dicatat Oleh: ',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: session.createdByName),
                        ],
                        if ((hasRejectNote ||
                                session.status == model.OpnameStatus.ditolak) &&
                            session.statusNote != null)
                          TextSpan(
                            text: hasRejectNote
                                ? session.statusNote!
                                : ' · ${session.statusNote}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

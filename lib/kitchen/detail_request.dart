import 'package:flutter/material.dart';

import '../kasir/kasir_model.dart'; // formatWaktu
import '../kasir/kasir_theme.dart';
import '../widgets/adaptive_layout.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

class DetailRequestPage extends StatelessWidget {
  final RestockRequest request;
  const DetailRequestPage({super.key, required this.request});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: KitchenStore.instance,
        builder: (context, _) => _body(context),
      );

  static const _bln = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String? _shortTime(DateTime? d) => d == null
      ? null
      : '${d.day} ${_bln[d.month - 1]}\n'
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  List<HorizontalCheckpointStep> _stepsFor(RestockRequest r) {
    final tAjukan = _shortTime(r.waktu);
    final tVerif = _shortTime(r.tglVerifikasi);
    final tPo = _shortTime(r.poDibuat ?? r.tglPurchasing);
    switch (r.status) {
      case RestockStatus.menunggu:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          const HorizontalCheckpointStep(label: 'Review Owner', active: true),
          const HorizontalCheckpointStep(label: 'Proses PO'),
        ];
      case RestockStatus.diproses:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
          HorizontalCheckpointStep(label: 'Proses PO', time: tPo, active: true),
        ];
      case RestockStatus.selesai:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
          HorizontalCheckpointStep(label: 'PO Dibuat', time: tPo, done: true),
        ];
      case RestockStatus.ditolak:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(
            label: 'Ditolak Owner',
            time: tVerif,
            rejected: true,
          ),
        ];
    }
  }

  Widget _body(BuildContext context) {
    final r = request;

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Detail Request'),
          Expanded(
            child: AdaptiveCenteredPane(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: kCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: KColors.iconBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.assignment_outlined,
                              color: KColors.brown,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              r.kode,
                              style: ks(20, w: FontWeight.w800, c: KColors.brown),
                            ),
                          ),
                          KPill.status(r.status.label, size: 12),
                        ],
                      ),
                      const Divider(height: 24, color: KP.line),
                      _infoRow('Tanggal & Waktu', formatWaktu(r.waktu)),
                      const SizedBox(height: 6),
                      _infoRow('Diajukan Oleh', r.diajukanOleh),
                      const SizedBox(height: 18),
                      HorizontalCheckpointStepper(steps: _stepsFor(r)),
                    ],
                  ),
                ),
                if (r.status == RestockStatus.ditolak) ...[
                  const SizedBox(height: 12),
                  RejectReasonSection(reason: r.alasanTolak ?? '-'),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Daftar Produk',
                        style: ks(18, w: FontWeight.w700, c: KP.navy),
                      ),
                    ),
                    Text(
                      '${r.items.length} item',
                      style: ks(13, w: FontWeight.w600, c: KP.inkSoft),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: KP.line),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'Dibutuhkan Sebelum',
                        style: ks(12.5, w: FontWeight.w600, c: KP.brown),
                      ),
                      const Spacer(),
                      Text(
                        formatTanggalPanjang(r.dibutuhkanSebelum),
                        style: ks(13.5, w: FontWeight.w700, c: KP.ink),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final it in r.items) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: kCardDecoration(),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: KP.cream,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: KP.brown,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            it.bahan.nama,
                            style: ks(14.5, w: FontWeight.w700, c: KP.ink),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          it.teks,
                          style: ks(14, w: FontWeight.w700, c: KP.brown),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Row(
        children: [
          Text(label, style: ks(12.5, w: FontWeight.w600, c: KColors.rust)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: ks(12.5, w: FontWeight.w500, c: KColors.inkSoft),
            ),
          ),
        ],
      );
}

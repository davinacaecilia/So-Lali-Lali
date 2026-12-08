import 'package:flutter/material.dart';

import '../models/opname_data.dart';
import '../services/opname_service.dart';
import '../widgets/success_view_widgets.dart';
import 'detail_hasil_opname.dart';
import 'kitchen_model.dart';

class OpnameTerkirimPage extends StatelessWidget {
  final String sessionId;
  const OpnameTerkirimPage({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<OpnameSession?>(
      stream: OpnameService.instance.watchOne(sessionId),
      builder: (context, snap) {
        final s = snap.data;
        final waktu = s != null && s.submittedTimeLabel.isNotEmpty
            ? s.submittedTimeLabel
            : 'Baru saja';
        final counted = s != null
            ? '${s.countedCount}/${s.totalCount} bahan'
            : '-';
        final selisih = s != null ? '${s.selisihCount} item' : '-';

        return SuccessPageView(
          title: 'Hasil Opname\nDikirimkan',
          subtitle:
              'Hasil Opname sedang menunggu persetujuan Owner.\nOwner dapat menyetujui atau menolak dengan alasan.',
          statusLabel: 'Menunggu tinjauan Owner',
          summary: SummaryCard(
            rows: [
              SummaryRowData(label: 'Waktu pengiriman', value: waktu),
              SummaryRowData(label: 'Item dihitung', value: counted),
              SummaryRowData(
                label: 'Item selisih',
                value: selisih,
                valueColor: (s != null && s.selisihCount > 0)
                    ? const Color(0xFFC62828)
                    : const Color(0xFF1E8E4E),
              ),
            ],
          ),
          primaryLabel: 'Lihat Detail Opname',
          onPrimaryTap: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => DetailHasilOpnamePage(sessionId: sessionId),
            ),
          ),
          secondaryLabel: 'Kembali Beranda',
          onSecondaryTap: () {
            KitchenStore.instance.tab.value = 0;
            Navigator.popUntil(context, (route) => route.isFirst);
          },
        );
      },
    );
  }
}

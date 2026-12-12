import 'package:flutter/material.dart';
import 'kitchen_widgets.dart';

import '../kasir/kasir_theme.dart';
import '../models/opname_data.dart';
import '../services/opname_service.dart';
import '../widgets/adaptive_layout.dart';
import 'review_hasil_opname.dart';

/// Detail hasil opname yang sudah dikirim.
/// Status "menunggu" menampilkan banner persetujuan Owner; "selesai" tanpa banner.
class DetailHasilOpnamePage extends StatelessWidget {
  final String sessionId;
  final bool embedded;
  const DetailHasilOpnamePage({
    super.key,
    required this.sessionId,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final streamView = StreamBuilder<OpnameSession?>(
      stream: OpnameService.instance.watchOne(sessionId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: KP.orange),
          );
        }

        final session = snapshot.data;
        if (session == null) {
          return Center(
            child: Text(
              'Sesi opname tidak ditemukan.',
              style: ks(14, c: KColors.muted),
            ),
          );
        }

        return HasilOpnameView(
          session: session,
          banner: session.status == OpnameStatus.menunggu,
        );
      },
    );

    if (embedded) return streamView;

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Detail Hasil Opname'),
          Expanded(
            child: AdaptiveCenteredPane(maxWidth: 820, child: streamView),
          ),
        ],
      ),
    );
  }
}

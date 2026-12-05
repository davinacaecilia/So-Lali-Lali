import 'package:flutter/material.dart';
import 'kitchen_widgets.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../models/opname_data.dart';
import '../services/opname_service.dart';
import 'review_hasil_opname.dart';

/// Detail hasil opname yang sudah dikirim.
/// Status "menunggu" menampilkan banner persetujuan Owner; "selesai" tanpa banner.
class DetailHasilOpnamePage extends StatelessWidget {
  final String sessionId;
  const DetailHasilOpnamePage({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Detail Hasil Opname'),
          Expanded(
            child: StreamBuilder<OpnameSession?>(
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
            ),
          ),
        ],
      ),
    );
  }
}

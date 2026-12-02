import 'package:flutter/material.dart';

import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import '../partials/colors.dart';
import 'aktivitas_common.dart';
import 'aktivitas_page.dart' show AkApproveRow;
import 'detail_aktivitas.dart';

/// Halaman "Menunggu Persetujuan" (lihat semua). type: 0 PO, 1 Request Restock, 2 Opname.
class RiwayatPersetujuanPage extends StatefulWidget {
  final int type;
  const RiwayatPersetujuanPage({super.key, required this.type});

  @override
  State<RiwayatPersetujuanPage> createState() => _RiwayatPersetujuanPageState();
}

class _RiwayatPersetujuanPageState extends State<RiwayatPersetujuanPage> {
  // Data contoh untuk PO & Opname (Request Restock memakai data asli).
  late final List<AkItem> _dummy = widget.type == 1 ? [] : akPending(widget.type);

  void _buka(AkItem it) {
    final Widget p = widget.type == 1
        ? DetailRequestPage(request: it.ref as RestockRequest?)
        : [
      const DetailPoPage(status: AkStatus.menunggu),
      const DetailRequestPage(status: AkStatus.menunggu),
      const DetailOpnamePage(menunggu: true),
    ][widget.type];
    Navigator.push(context, MaterialPageRoute(builder: (_) => p));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: KitchenStore.instance,
    builder: (context, _) => _body(context),
  );

  Widget _body(BuildContext context) {
    final store = KitchenStore.instance;
    final real = widget.type == 1
        ? store.requests.where((r) => r.status == RestockStatus.menunggu).toList()
        : null;
    final list = real != null ? real.map(akDariRequest).toList() : _dummy;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        const AkTopBar('Menunggu Persetujuan'),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text('Tidak ada yang menunggu', style: ak(14, FontWeight.w400, AppColors.mutedText)))
              : ListView.separated(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.navDivider),
            itemBuilder: (_, i) {
              final it = list[i];
              return InkWell(
                onTap: () => _buka(it),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(25, 14, 20, 14),
                  child: AkApproveRow(
                    type: widget.type,
                    item: it,
                    onDone: real == null ? () => setState(() => _dummy.remove(it)) : null,
                    onSetuju: real == null ? null : () async => store.setujuiRequest(real[i]),
                    onTolak: real == null ? null : (alasan) async => store.tolakRequest(real[i], alasan),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
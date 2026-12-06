import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks;
import 'package:flutter/material.dart';

import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import '../../models/opname_data.dart';
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../services/po_service.dart';
import '../../services/opname_service.dart';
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
  // Data contoh untuk PO (Request Restock & Opname memakai data asli).
  late final List<AkItem> _dummy =
  (widget.type == 0 || widget.type == 1 || widget.type == 2) ? [] : akPending(widget.type);

  void _buka(AkItem it) {
    final Widget p = widget.type == 1
        ? DetailRequestPage(request: it.ref as RestockRequest?)
        : widget.type == 2
        ? DetailOpnamePage(
      sessionId: (it.ref as OpnameSession?)?.id,
      menunggu: true,
    )
        : DetailPoPage(status: AkStatus.menunggu, po: it.ref as PurchaseOrder?);
    Navigator.push(context, MaterialPageRoute(builder: (_) => p));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.type == 2) {
      return StreamBuilder<List<OpnameSession>>(
        stream: OpnameService.instance.watchAll(),
        builder: (context, opSnap) {
          final pendingOp = (opSnap.data ?? const <OpnameSession>[])
              .where((s) => s.status == OpnameStatus.menunggu)
              .toList();
          return _body(context, realOp: pendingOp);
        },
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([KitchenStore.instance, PoService.instance]),
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context, {List<OpnameSession>? realOp}) {
    final store = KitchenStore.instance;
    final realReq = widget.type == 1
        ? store.requests.where((r) => r.status == RestockStatus.menunggu).toList()
        : null;
    final realPo = widget.type == 0
        ? PoService.instance.orders.where((o) => o.status == PoStatus.menunggu).toList()
        : null;
    final list = realPo != null
        ? realPo.map(akDariPo).toList()
        : realReq != null
        ? realReq.map(akDariRequest).toList()
        : realOp != null
        ? realOp.map(akDariOpnameSession).toList()
        : _dummy;

    return Scaffold(
      backgroundColor: KP.bg,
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
              final isDummy = realPo == null && realReq == null && realOp == null;
              return InkWell(
                onTap: () => _buka(it),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(25, 14, 20, 14),
                  child: AkApproveRow(
                    type: widget.type,
                    item: it,
                    onDone: isDummy ? () => setState(() => _dummy.remove(it)) : null,
                    onSetuju: realPo != null
                        ? () async => PoService.instance.putuskan(realPo[i], setuju: true)
                        : realReq != null
                        ? () async => store.setujuiRequest(realReq[i])
                        : realOp != null
                        ? () async => OpnameService.instance.approveOpname(realOp[i].id)
                        : null,
                    onTolak: realPo != null
                        ? (alasan) async => PoService.instance.putuskan(realPo[i], setuju: false, alasan: alasan)
                        : realReq != null
                        ? (alasan) async => store.tolakRequest(realReq[i], alasan)
                        : realOp != null
                        ? (alasan) async => OpnameService.instance.rejectOpname(realOp[i].id, note: alasan)
                        : null,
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
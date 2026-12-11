import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks;
import 'package:flutter/material.dart';

import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import '../../models/opname_data.dart';
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../services/po_service.dart';
import '../../services/opname_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import 'aktivitas_common.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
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
  bool _terbaru = true;

  void _buka(AkItem it) {
    final Widget p = widget.type == 1
        ? DetailRequestPage(request: it.ref as RestockRequest?)
        : widget.type == 2
        ? DetailOpnamePage(
      sessionId: (it.ref as OpnameSession?)?.id,
      menunggu: true,
    )
        : DetailPoPage(status: AkStatus.menunggu, po: it.ref as PurchaseOrder?);
    Navigator.push(context, slideFromRightRoute(p));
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
        ? (store.requests.where((r) => r.status == RestockStatus.menunggu).toList()
          ..sort((a, b) => _terbaru
              ? b.waktu.compareTo(a.waktu)
              : a.waktu.compareTo(b.waktu)))
        : null;
    final realPo = widget.type == 0
        ? (PoService.instance.orders
            .where((o) => o.status == PoStatus.menunggu)
            .toList()
          ..sort((a, b) => _terbaru
              ? b.createdAt.compareTo(a.createdAt)
              : a.createdAt.compareTo(b.createdAt)))
        : null;
    final sortedOp = realOp == null
        ? null
        : (List<OpnameSession>.from(realOp)
          ..sort((a, b) {
            final da = a.submittedAt ?? a.startDate;
            final db = b.submittedAt ?? b.startDate;
            return _terbaru ? db.compareTo(da) : da.compareTo(db);
          }));
    final list = realPo != null
        ? realPo.map(akDariPo).toList()
        : realReq != null
        ? realReq.map(akDariRequest).toList()
        : sortedOp != null
        ? sortedOp.map(akDariOpnameSession).toList()
        : const <AkItem>[];

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(children: [
        const AkTopBar('Menunggu Persetujuan'),
        Expanded(
          child: AdaptiveCenteredPane(
            child: Column(
              children: [
                if (list.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(25, 16, 25, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${list.length} menunggu persetujuan',
                            style: ak(13.5, FontWeight.w600, KP.inkSoft),
                          ),
                        ),
                        InkWell(
                          onTap: () => setState(() => _terbaru = !_terbaru),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: KP.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.swap_vert_rounded,
                                    size: 16, color: KP.brown),
                                const SizedBox(width: 5),
                                Text(
                                  _terbaru ? 'Terbaru' : 'Terlama',
                                  style: ak(12.5, FontWeight.w600, KP.brown),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: list.isEmpty
                      ? Center(child: Text('Tidak ada yang menunggu', style: ak(14, FontWeight.w400, AppColors.mutedText)))
                      : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(25, 12, 25, 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final it = list[i];
              return InkWell(
                onTap: () => _buka(it),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                  decoration: kCardDecoration(),
                  child: AkApproveRow(
                    type: widget.type,
                    item: it,
                    onSetuju: realPo != null
                        ? () async => PoService.instance.putuskan(realPo[i], setuju: true)
                        : realReq != null
                        ? () async => store.setujuiRequest(realReq[i])
                        : sortedOp != null
                        ? () async => OpnameService.instance.approveOpname(sortedOp[i].id)
                        : null,
                    onTolak: realPo != null
                        ? (alasan) async => PoService.instance.putuskan(realPo[i], setuju: false, alasan: alasan)
                        : realReq != null
                        ? (alasan) async => store.tolakRequest(realReq[i], alasan)
                        : sortedOp != null
                        ? (alasan) async => OpnameService.instance.rejectOpname(sortedOp[i].id, note: alasan)
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
        ],
        ),
        ),
        ),
      ]),
    );
  }
}
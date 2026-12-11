import 'package:flutter/material.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/purchase_order.dart' show PoLine, PoStatus, PurchaseOrder;
import '../../models/receipt_data.dart' show PoReceipt;
import '../../purchasing/terima/nota_detail_widgets.dart';
import '../../services/po_service.dart';
import '../../services/receipt_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import 'aktivitas_common.dart';
import 'detail_aktivitas.dart' show DetailPoPage;

/// Riwayat penerimaan barang satu PO (tampilan Owner, hanya baca).
/// Data: purchase_orders/{poCode}/receipts, satu kartu per penerimaan.
class DetailRiwayatTerimaPage extends StatelessWidget {
  final String poCode;
  const DetailRiwayatTerimaPage({super.key, required this.poCode});

  void _openPhoto(BuildContext c, PoReceipt r) {
    if (r.photoUrl.isEmpty) return;
    Navigator.push(
      c,
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black87,
        transitionDuration: MediaQuery.disableAnimationsOf(c)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => ReceiptPhotoViewer(
          heroTag: 'nota-photo-${r.id}',
          photoUrl: r.photoUrl,
          title: 'Foto nota ${r.number.toString().padLeft(2, '0')}',
          offline: false,
        ),
      ),
    );
  }

  void _openPo(BuildContext c, PurchaseOrder po) => Navigator.push(
    c,
    MaterialPageRoute(
      builder: (_) => DetailPoPage(status: akDariPoStatus(po.status), po: po),
    ),
  );

  Widget _msg(NotaDetailTheme t, IconData icon, String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: BoxDecoration(
      color: t.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: t.border),
    ),
    child: Column(children: [
      Icon(icon, size: 36, color: t.inkSoft),
      const SizedBox(height: 10),
      Text(text, style: ks(14, w: FontWeight.w600, c: t.inkSoft)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    const theme = NotaDetailTheme.standard;
    return Theme(
      data: Theme.of(context).copyWith(extensions: const [theme]),
      child: Scaffold(
        backgroundColor: KP.bg,
        body: Column(children: [
          const AkTopBar('Detail Terima'),
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([ReceiptService.instance, PoService.instance]),
              builder: (context, _) {
                final svc = ReceiptService.instance;
                final list = svc.of(poCode);
                final po = PoService.instance.orders.where((o) => o.code == poCode).firstOrNull;
                final body = <Widget>[];

                if (!svc.siap && list.isEmpty && svc.error == null) {
                  body.add(const NotaDetailSkeleton());
                } else if (svc.error != null && list.isEmpty) {
                  body.add(_msg(theme, Icons.error_outline_rounded, 'Gagal memuat riwayat terima'));
                } else if (list.isEmpty) {
                  body.add(_msg(theme, Icons.receipt_long_outlined, 'Belum ada penerimaan untuk PO ini'));
                } else {
                  if (po != null) {
                    final selesai = po.status == PoStatus.diterima;
                    body.add(Container(
                      padding: const EdgeInsets.all(14),
                      decoration: akCard(),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(po.code,
                                style: ak(16, FontWeight.w700, AppColors.warmSubtitle)),
                          ),
                          AkBadge(selesai ? AkStatus.selesai : AkStatus.sebagian),
                        ]),
                        if (po.supplier.isNotEmpty)
                          Text(po.supplier, style: ak(13.5, FontWeight.w600, KP.ink)),
                        const SizedBox(height: 4),
                        Text(
                          '${akTerimaLengkap(po, list)} dari ${po.items.length} item lengkap · ${list.length}x penerimaan',
                          style: ak(12, FontWeight.w400, AppColors.neutralText),
                        ),
                      ]),
                    ));
                    body.add(const SizedBox(height: 20));
                  }

                  final priceByKey = <String, int>{
                    if (po != null)
                      for (final PoLine l in po.items)
                        ReceiptService.kunci(l.ingredientId, l.name): l.price,
                  };
                  final kumulatif = <String, double>{};

                  for (var ri = 0; ri < list.length; ri++) {
                    final r = list[ri];
                    var notaTotal = 0;
                    var allMatched = true;
                    final rows = <Widget>[];

                    for (var i = 0; i < r.items.length; i++) {
                      final l = r.items[i];
                      final k = ReceiptService.kunci(l.ingredientId, l.name);
                      final cum = (kumulatif[k] ?? 0) + l.received;
                      kumulatif[k] = cum;
                      final shortage = l.ordered - cum;
                      if (shortage > 1e-6 || (l.ordered - l.received).abs() > 1e-6) {
                        allMatched = false;
                      }
                      final unitPrice = priceByKey[k] ?? 0;
                      notaTotal += (l.received * unitPrice).round();
                      if (i > 0) rows.add(Divider(height: 1, thickness: 1, color: theme.border));
                      rows.add(ReceiptItemRow(
                        name: l.name,
                        ordered: l.ordered,
                        received: l.received,
                        unit: l.unit,
                        expiry: l.expiry,
                        unitPrice: unitPrice,
                        hasPoComparison: po != null && l.ordered > 0,
                        shortage: shortage > 1e-6 ? shortage : 0,
                      ));
                    }

                    if (ri > 0) body.add(const SizedBox(height: 24));
                    body.add(ReceiptHeaderCard(
                      receipt: r,
                      po: po,
                      allMatched: allMatched,
                      onOpenPo: po != null ? () => _openPo(context, po) : null,
                      onOpenPhoto: r.photoUrl.isNotEmpty ? () => _openPhoto(context, r) : null,
                    ));
                    body.add(const SizedBox(height: 16));
                    body.add(Row(children: [
                      Expanded(child: Text('Barang diterima', style: ks(16, w: FontWeight.w700, c: theme.ink))),
                      Text('${r.items.length} item', style: ks(13, w: FontWeight.w600, c: theme.inkSoft)),
                    ]));
                    body.add(const SizedBox(height: 10));
                    body.add(Container(
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(children: rows),
                    ));
                    if (notaTotal > 0) {
                      body.add(const SizedBox(height: 12));
                      body.add(TotalBar(total: notaTotal));
                    }
                  }
                }

                return AdaptiveCenteredPane(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.paddingOf(context).bottom + 24),
                    children: body,
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
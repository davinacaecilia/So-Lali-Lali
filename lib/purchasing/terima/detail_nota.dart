import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_inventory.dart' show KitchenInventory;
import '../../models/purchase_order.dart' show PoLine, PurchaseOrder;
import '../../models/receipt_data.dart' show PoReceipt;
import '../../services/po_service.dart';
import '../../services/receipt_service.dart';
import '../purchase/detail_po.dart' show DetailPoPage;
import '../purchase/purchase_widgets.dart' show PurchaseTokens;
import '../stok/informasi_bahan.dart' show InformasiBahanPage;
import 'nota_detail_widgets.dart';

/// Cache sesi lokal agar data terakhir tampil langsung saat halaman dibuka.
final Map<String, List<PoReceipt>> _receiptSessionCache = {};

class DetailNotaPage extends StatefulWidget {
  final String poCode;

  const DetailNotaPage({super.key, required this.poCode});

  @override
  State<DetailNotaPage> createState() => _DetailNotaPageState();
}

class _DetailNotaPageState extends State<DetailNotaPage> {
  @override
  void initState() {
    super.initState();
    KitchenInventory.instance.start();
  }

  Future<void> _onRefresh() async {
    setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) HapticFeedback.lightImpact();
  }

  void _openPhoto(PoReceipt receipt, {required bool offline}) {
    if (receipt.photoUrl.isEmpty) return;
    final heroTag = 'nota-photo-${receipt.id}';
    Navigator.push(
      context,
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black87,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => ReceiptPhotoViewer(
          heroTag: heroTag,
          photoUrl: receipt.photoUrl,
          title: 'Foto nota ${receipt.number.toString().padLeft(2, '0')}',
          offline: offline,
        ),
      ),
    );
  }

  void _openPo(PurchaseOrder po) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailPoPage(po: po)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    const theme = NotaDetailTheme.standard;

    return Theme(
      data: baseTheme.copyWith(extensions: const [theme]),
      child: Scaffold(
        backgroundColor: theme.background,
        body: Column(
          children: [
            _SimpleAppBar(onBack: () => Navigator.pop(context)),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  ReceiptService.instance,
                  PoService.instance,
                  KitchenInventory.instance,
                ]),
                builder: (context, _) {
                  final svc = ReceiptService.instance;
                  final liveList = svc.of(widget.poCode);
                  if (svc.siap || liveList.isNotEmpty) {
                    _receiptSessionCache[widget.poCode] = liveList;
                  }
                  final cached = _receiptSessionCache[widget.poCode];
                  final list = liveList.isNotEmpty
                      ? liveList
                      : (cached ?? const <PoReceipt>[]);
                  final isLoading = !svc.siap && cached == null && svc.error == null;
                  final isOffline = svc.error != null && list.isNotEmpty;

                  final PurchaseOrder? po = PoService.instance.orders
                      .where((o) => o.code == widget.poCode)
                      .firstOrNull;
                  final priceByKey = <String, int>{
                    if (po != null)
                      for (final PoLine item in po.items)
                        ReceiptService.kunci(item.ingredientId, item.name):
                            item.price,
                  };

                  return Column(
                    children: [
                      if (isOffline)
                        Container(
                          width: double.infinity,
                          color: theme.diffBg,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.wifi_off_rounded,
                                size: 16,
                                color: theme.diff,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Kamu sedang offline',
                                style: ks(12, w: FontWeight.w600, c: theme.diff),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          color: theme.accent,
                          backgroundColor: Colors.white,
                          onRefresh: _onRefresh,
                          child: CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  20,
                                  16,
                                  20,
                                  MediaQuery.paddingOf(context).bottom + 24,
                                ),
                                sliver: SliverList(
                                  delegate: SliverChildListDelegate(
                                    _buildBody(
                                      theme: theme,
                                      isLoading: isLoading,
                                      error: svc.error != null && list.isEmpty
                                          ? '${svc.error}'
                                          : null,
                                      list: list,
                                      po: po,
                                      priceByKey: priceByKey,
                                      isOffline: isOffline,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody({
    required NotaDetailTheme theme,
    required bool isLoading,
    required String? error,
    required List<PoReceipt> list,
    required PurchaseOrder? po,
    required Map<String, int> priceByKey,
    required bool isOffline,
  }) {
    if (isLoading) {
      return const [NotaDetailSkeleton()];
    }
    if (error != null) {
      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.border),
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: theme.danger, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Gagal memuat detail nota',
                  style: ks(13, c: theme.inkSoft),
                ),
              ),
              TextButton(
                onPressed: _onRefresh,
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                child: Text(
                  'Coba lagi',
                  style: ks(13, w: FontWeight.w700, c: theme.navy),
                ),
              ),
            ],
          ),
        ),
      ];
    }
    if (list.isEmpty) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.border),
          ),
          child: Column(
            children: [
              Icon(Icons.receipt_long_outlined, size: 36, color: theme.inkSoft),
              const SizedBox(height: 10),
              Text(
                'Belum ada penerimaan untuk PO ini',
                style: ks(14, w: FontWeight.w600, c: theme.inkSoft),
              ),
            ],
          ),
        ),
      ];
    }

    final widgets = <Widget>[];
    final kumulatif = <String, double>{};

    for (int rIdx = 0; rIdx < list.length; rIdx++) {
      final r = list[rIdx];
      var notaTotal = 0;
      var allMatched = true;
      final itemWidgets = <Widget>[];

      for (int i = 0; i < r.items.length; i++) {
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

        final bahan = l.ingredientId.isNotEmpty
            ? KitchenInventory.instance.bahanById(l.ingredientId)
            : null;

        if (i > 0) {
          itemWidgets.add(
            Divider(height: 1, thickness: 1, color: theme.border),
          );
        }
        itemWidgets.add(
          ReceiptItemRow(
            name: l.name,
            ordered: l.ordered,
            received: l.received,
            unit: l.unit,
            expiry: l.expiry,
            unitPrice: unitPrice,
            hasPoComparison: po != null && l.ordered > 0,
            shortage: shortage > 1e-6 ? shortage : 0,
            onTap: bahan != null
                ? () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => InformasiBahanPage(bahan: bahan),
                      ),
                    )
                : null,
          ),
        );
      }

      if (rIdx > 0) {
        widgets.add(const SizedBox(height: 24));
      }

      widgets.add(
        ReceiptHeaderCard(
          receipt: r,
          po: po,
          allMatched: allMatched,
          onOpenPo: po != null ? () => _openPo(po) : null,
          onOpenPhoto: r.photoUrl.isNotEmpty
              ? () => _openPhoto(r, offline: isOffline)
              : null,
        ),
      );

      if (r.photoUrl.isNotEmpty) {
        widgets.add(const SizedBox(height: 10));
        widgets.add(
          OutlinedButton.icon(
            onPressed: () => _openPhoto(r, offline: isOffline),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: theme.surface,
              side: BorderSide(color: theme.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(PurchaseTokens.buttonRadius),
              ),
            ),
            icon: Icon(
              Icons.photo_camera_outlined,
              size: 18,
              color: theme.navy,
            ),
            label: Text(
              'Lihat foto nota',
              style: ks(13.5, w: FontWeight.w700, c: theme.navy),
            ),
          ),
        );
      }

      widgets.add(const SizedBox(height: 20));
      widgets.add(
        Row(
          children: [
            Expanded(
              child: Text(
                'Barang diterima',
                style: ks(16, w: FontWeight.w700, c: theme.ink),
              ),
            ),
            Text(
              '${r.items.length} item',
              style: ks(13, w: FontWeight.w600, c: theme.inkSoft),
            ),
          ],
        ),
      );
      widgets.add(const SizedBox(height: 10));
      widgets.add(
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: itemWidgets),
        ),
      );

      if (notaTotal > 0) {
        widgets.add(const SizedBox(height: 12));
        widgets.add(TotalBar(total: notaTotal));
      }
    }

    if (po != null) {
      widgets.add(const SizedBox(height: 18));
      widgets.add(
        OutlinedButton.icon(
          onPressed: () => _openPo(po),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            backgroundColor: theme.surface,
            side: BorderSide(color: theme.navy),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(PurchaseTokens.buttonRadius),
            ),
          ),
          icon: Icon(Icons.receipt_long_outlined, size: 18, color: theme.navy),
          label: Text(
            'Buka PO',
            style: ks(14, w: FontWeight.w700, c: theme.navy),
          ),
        ),
      );
    }

    return widgets;
  }
}

class _SimpleAppBar extends StatelessWidget {
  final VoidCallback onBack;

  const _SimpleAppBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<NotaDetailTheme>() ??
        NotaDetailTheme.standard;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(bottom: BorderSide(color: theme.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 16, 8),
          child: Row(
            children: [
              Semantics(
                label: 'Kembali',
                button: true,
                child: InkWell(
                  onTap: onBack,
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: theme.navy,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Detail nota',
                  style: ks(18, w: FontWeight.w700, c: theme.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

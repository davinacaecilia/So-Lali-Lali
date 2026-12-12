import 'package:flutter/material.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/purchase_order.dart'
    show PoDraft, PoLine, PoStatus, PurchaseOrder;
import '../../services/po_service.dart' show PoService;
import '../../widgets/adaptive_layout.dart';
import 'detail_po.dart' show DetailPoPage;
import 'po_draft_state.dart';
import 'po_flow_widgets.dart';
import 'purchase_page.dart' show PurchasePage;
import 'purchase_widgets.dart' show PressScale, PurchaseTokens;

/// Halaman Review Purchase Order (langkah 2 jika dipanggil langsung).
class PoReviewItem {
  final String ingredientId;
  final String name;
  final String unit;
  double qty;
  int price;
  int? lastPrice;

  PoReviewItem({
    this.ingredientId = '',
    required this.name,
    required this.unit,
    required this.qty,
    this.price = 0,
    this.lastPrice,
  });

  int get subtotal => (qty * price).round();
}

class PoReviewGroup {
  final String supplierId;
  final String supplier;
  final List<PoReviewItem> items;

  PoReviewGroup({
    this.supplierId = '',
    required this.supplier,
    required this.items,
  });

  int get total => items.fold(0, (sum, e) => sum + e.subtotal);
}

String formatRupiah(int v) => formatPoRupiah(v);

String formatQty(double q) => formatPoQty(q);

class ReviewPoPage extends StatefulWidget {
  final List<PoReviewGroup> groups;
  final String? requestCode;

  const ReviewPoPage({super.key, required this.groups, this.requestCode});

  @override
  State<ReviewPoPage> createState() => _ReviewPoPageState();
}

class _ReviewPoPageState extends State<ReviewPoPage> {
  late List<PoDraftGroup> _draftGroups;
  bool _submitting = false;
  bool _submitted = false;
  int _submittedCount = 0;
  PurchaseOrder? _submittedPo;

  @override
  void initState() {
    super.initState();
    _draftGroups = [
      for (int gi = 0; gi < widget.groups.length; gi++)
        PoDraftGroup(
          supplierId: widget.groups[gi].supplierId,
          supplier: widget.groups[gi].supplier,
          items: [
            for (int ii = 0; ii < widget.groups[gi].items.length; ii++)
              PoDraftItem(
                uid: 'rev_${gi}_$ii',
                ingredientId: widget.groups[gi].items[ii].ingredientId,
                name: widget.groups[gi].items[ii].name,
                unit: widget.groups[gi].items[ii].unit,
                qty: widget.groups[gi].items[ii].qty,
                supplier: widget.groups[gi].supplier,
                price: widget.groups[gi].items[ii].price,
                lastPrice: widget.groups[gi].items[ii].lastPrice,
              ),
          ],
        ),
    ];
  }

  int get _grandTotal => _draftGroups.fold(0, (s, g) => s + g.total);

  bool get _valid =>
      _draftGroups.isNotEmpty &&
      _draftGroups.every((g) => g.items.every((i) => i.qty > 0 && i.price > 0));

  void _updateItem(String uid, PoDraftItem Function(PoDraftItem) transform) {
    setState(() {
      _draftGroups = [
        for (final g in _draftGroups)
          PoDraftGroup(
            supplierId: g.supplierId,
            supplier: g.supplier,
            items: [
              for (final item in g.items)
                if (item.uid == uid) transform(item) else item,
            ],
          ),
      ];
    });
  }

  Future<void> _ajukan() async {
    if (_submitting || !_valid) return;
    FocusScope.of(context).unfocus();
    final confirmed = await showConfirmSubmitSheet(
      context: context,
      groups: _draftGroups,
      grandTotal: _grandTotal,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    final existingCodes = PoService.instance.orders.map((e) => e.code).toSet();

    try {
      await PoService.instance.ajukan(
        [
          for (final g in _draftGroups)
            PoDraft(
              supplierId: g.supplierId,
              supplierName: g.supplier,
              items: [
                for (final i in g.items)
                  PoLine(
                    i.name,
                    i.unit,
                    i.qty,
                    i.price,
                    ingredientId: i.ingredientId,
                  ),
              ],
            ),
        ],
        requestCode: widget.requestCode,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengajukan PO: $e')),
      );
      return;
    }

    if (!mounted) return;
    PurchaseOrder? singlePo;
    if (_draftGroups.length == 1) {
      singlePo = PoService.instance.orders
          .where((o) =>
              !existingCodes.contains(o.code) &&
              o.status == PoStatus.menunggu &&
              o.supplier == _draftGroups.first.supplier)
          .firstOrNull;
    }

    setState(() {
      _submitting = false;
      _submitted = true;
      _submittedCount = _draftGroups.length;
      _submittedPo = singlePo;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = PoFlowTheme.standard;
    return Theme(
      data: Theme.of(context).copyWith(extensions: const [PoFlowTheme.standard]),
      child: Scaffold(
        backgroundColor: KP.bg,
        body: _submitted
            ? SuccessView(
                poCount: _submittedCount,
                onViewPo: () {
                  if (_submittedPo != null) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailPoPage(po: _submittedPo),
                      ),
                      (r) => r.isFirst,
                    );
                  } else {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const PurchasePage()),
                      (r) => r.isFirst,
                    );
                  }
                },
                onBackToPurchase: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              )
            : Column(
                children: [
                  StepperHeader(
                    activeStep: 1,
                    onBack: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: AdaptiveCenteredPane(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Periksa jumlah dan harga sebelum diajukan ke Owner',
                              style: ks(13, w: FontWeight.w500, c: KP.inkSoft),
                            ),
                            const SizedBox(height: 14),
                            for (int i = 0; i < _draftGroups.length; i++) ...[
                              PoReviewCard(
                                group: _draftGroups[i],
                                index: i,
                                totalCount: _draftGroups.length,
                                onQtyChanged: (uid, qty) => _updateItem(
                                  uid,
                                  (curr) => curr.copyWith(qty: qty),
                                ),
                                onPriceChanged: (uid, price) => _updateItem(
                                  uid,
                                  (curr) => curr.copyWith(price: price),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.surface,
                      border: Border(top: BorderSide(color: theme.border)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total (${_draftGroups.length} PO)',
                                    style: ks(
                                      12,
                                      w: FontWeight.w600,
                                      c: KP.inkSoft,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  AnimatedNumericText(
                                    text: formatPoRupiah(_grandTotal),
                                    style: ks(
                                      19,
                                      w: FontWeight.w700,
                                      c: KP.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            PressScale(
                              onTap: _valid && !_submitting ? _ajukan : null,
                              child: Container(
                                height: 52,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                ),
                                decoration: BoxDecoration(
                                  color: _valid
                                      ? theme.accent
                                      : const Color(0xFFE5DFD3),
                                  borderRadius: BorderRadius.circular(
                                    PurchaseTokens.buttonRadius,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: _submitting
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Ajukan ${_draftGroups.length} PO',
                                        style: ks(
                                          15,
                                          w: FontWeight.w700,
                                          c: _valid
                                              ? Colors.white
                                              : KP.inkSoft,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP, KitchenSearchField;
import '../../models/purchase_order.dart' show PoStatus, poWaktu;
import '../../services/po_service.dart';
import '../../services/receipt_service.dart';
import '../partials/colors.dart';
import '../partials/header.dart';
import '../partials/navbar.dart';
import '../purchase/purchase_widgets.dart'
    show
        PressScale,
        PurchaseTokens,
        formatRp,
        kPurchaseAccent,
        rupiahTextStyle,
        slideFromRightRoute;
import 'detail_nota.dart';
import 'detail_terima.dart';
import 'terima_common.dart';

const _filters = <MapEntry<String, TerimaStatus?>>[
  MapEntry('Semua', null),
  MapEntry('Menunggu', TerimaStatus.menunggu),
  MapEntry('Sebagian', TerimaStatus.sebagian),
  MapEntry('Selesai', TerimaStatus.selesai),
];

// ============================ PAGE ============================
class TerimaPage extends StatefulWidget {
  const TerimaPage({super.key});

  @override
  State<TerimaPage> createState() => _TerimaPageState();
}

class _TerimaPageState extends State<TerimaPage> {
  int _sel = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable:
          Listenable.merge([PoService.instance, ReceiptService.instance]),
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final f = _filters[_sel].value;
    final q = _query.trim().toLowerCase();
    // PO yang sudah disetujui Owner (diproses) menunggu diterima; diterima = selesai.
    final all = [
      for (final o in PoService.instance.orders)
        if (o.status == PoStatus.diproses || o.status == PoStatus.diterima)
          terimaDariPo(o, ReceiptService.instance.of(o.code)),
    ];
    final list = all
        .where((e) => f == null || e.status == f)
        .where((e) =>
            q.isEmpty ||
            e.code.toLowerCase().contains(q) ||
            e.supplier.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KitchenSearchField(
                    hint: 'Cari nomor PO atau supplier',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: sectionTitle('Penerimaan Barang')),
                      if (list.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: KP.cream,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${list.length}',
                            style: ks(12, w: FontWeight.w700, c: KP.brown),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Chips(
                    selected: _sel,
                    onChanged: (i) => setState(() => _sel = i),
                  ),
                  const SizedBox(height: 12),
                  if (list.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 16,
                      ),
                      decoration: PurchaseTokens.card(),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            size: 36,
                            color: KP.inkSoft,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada PO yang perlu diterima.',
                            textAlign: TextAlign.center,
                            style: ks(13, w: FontWeight.w400, c: KP.inkSoft),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final po in list) ...[
                      _PoCard(po: po),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
          const AppBottomNav(currentIndex: 3),
        ],
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _Chips({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final active = i == selected;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: Duration(milliseconds: reduce ? 0 : 200),
              curve: PurchaseTokens.ease,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? KP.navy : Colors.white,
                borderRadius: BorderRadius.circular(PurchaseTokens.pillRadius),
                border: Border.all(color: active ? KP.navy : KP.line),
              ),
              child: Text(
                _filters[i].key,
                style: ks(
                  13,
                  w: FontWeight.w600,
                  c: active ? Colors.white : KP.ink,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PoCard extends StatelessWidget {
  final TerimaPo po;
  const _PoCard({required this.po});

  void _open(BuildContext c) {
    final Widget page = po.status == TerimaStatus.selesai
        ? DetailNotaPage(poCode: po.code)
        : DetailTerimaPage(po: po);
    Navigator.push(c, slideFromRightRoute(page));
  }

  @override
  Widget build(BuildContext context) {
    final done = po.status == TerimaStatus.selesai;
    final totalItems = po.items.length;
    final ratio = totalItems <= 0 ? 0.0 : (po.lengkap / totalItems).clamp(0.0, 1.0);
    final supplierName =
        po.supplier.trim().isEmpty ? 'Supplier belum ditentukan' : po.supplier;

    return PressScale(
      onTap: () => _open(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: PurchaseTokens.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    po.code,
                    style: ks(16, w: FontWeight.w700, c: KP.ink),
                  ),
                ),
                const SizedBox(width: 8),
                TBadge.status(po.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              supplierName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ks(14, w: FontWeight.w600, c: KP.ink),
            ),
            const SizedBox(height: 2),
            Text(
              'Dipesan ${poWaktu(po.po.createdAt)}',
              style: ks(12, w: FontWeight.w400, c: KP.inkSoft),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '$totalItems item',
                  style: ks(13, w: FontWeight.w500, c: KP.inkSoft),
                ),
                const Spacer(),
                Text(
                  formatRp(po.po.total),
                  style: rupiahTextStyle(15, w: FontWeight.w700, c: KP.ink),
                ),
              ],
            ),
            if (!done) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          po.status == TerimaStatus.menunggu
                              ? 'Belum ada item diterima'
                              : '${po.lengkap} dari $totalItems item lengkap',
                          style: ks(12, w: FontWeight.w500, c: KP.inkSoft),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 4,
                            child: LinearProgressIndicator(
                              value: ratio,
                              backgroundColor: KP.cream,
                              valueColor: const AlwaysStoppedAnimation(
                                kPurchaseAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Material(
                      color: kPurchaseAccent,
                      borderRadius:
                          BorderRadius.circular(PurchaseTokens.buttonRadius),
                      child: InkWell(
                        onTap: () => _open(context),
                        borderRadius:
                            BorderRadius.circular(PurchaseTokens.buttonRadius),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Center(
                            child: Text(
                              po.status == TerimaStatus.menunggu
                                  ? 'Terima'
                                  : 'Lanjutkan',
                              style: ks(13, w: FontWeight.w700, c: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (po.receivedDate != null) ...[
              const SizedBox(height: 8),
              Text(
                'Diterima ${po.receivedDate}',
                style: ks(12, w: FontWeight.w500, c: KP.inkSoft),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

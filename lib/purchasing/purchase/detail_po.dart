import 'package:flutter/material.dart';

import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar;
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder, poWaktu;
import '../../services/po_service.dart' show PoService;
import '../../services/receipt_service.dart' show ReceiptService;
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_toast.dart';
import '../partials/colors.dart';
import '../terima/detail_terima.dart' show DetailTerimaPage;
import '../terima/terima_common.dart' show terimaDariPo;
import 'purchase_widgets.dart';
import 'review_po.dart' show formatQty, formatRupiah;

export '../../models/purchase_order.dart' show PoStatus;

// ============================ MODEL ============================
class _PoItem {
  final String name;
  final String qty;
  final String price;
  final String subtotal;
  const _PoItem(this.name, this.qty, this.price, this.subtotal);
}

// ============================ PAGE ============================
class DetailPoPage extends StatelessWidget {
  final String code;
  final String date;
  final String requestedBy;
  final String supplier;
  final PoStatus status;
  final String? rejectReason;
  final String receivedAt;
  final PurchaseOrder? po;
  final bool embedded;

  const DetailPoPage({
    super.key,
    this.po,
    this.code = '',
    this.date = '',
    this.requestedBy = '',
    this.supplier = '',
    this.status = PoStatus.diterima,
    this.rejectReason,
    this.receivedAt = '',
    this.embedded = false,
  });

  PoStatus get _status => po?.status ?? status;
  bool get _isDraft => _status == PoStatus.draft;

  List<_PoItem> get _items => po == null
      ? const <_PoItem>[]
      : [
          for (final l in po!.items)
            _PoItem(
              l.name,
              '${formatQty(l.qty)} ${l.unit}',
              formatRupiah(l.price),
              formatRupiah(l.subtotal),
            ),
        ];

  String get _statusDescription {
    switch (_status) {
      case PoStatus.draft:
        return 'Pastikan jumlah setiap item sudah sesuai sebelum diajukan.';
      case PoStatus.menunggu:
        return 'Owner sedang mereview PO ini.';
      case PoStatus.diproses:
        return 'Owner sudah menyetujui. Pesanan sedang dikirim.';
      case PoStatus.diterima:
        return 'Barang sudah diterima dan stok diperbarui.';
      case PoStatus.ditolak:
        return 'PO ini ditolak oleh Owner.';
    }
  }

  static const _bln = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String _shortDateTime(DateTime d) =>
      '${d.day} ${_bln[d.month - 1]}\n'
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final displayCode = po?.code ?? code;
    final displayDate = po != null ? poWaktu(po!.createdAt) : date;
    final displayRequester = po?.requestedBy ?? requestedBy;
    final displaySupplier = po?.supplier ?? supplier;
    final displayTotal = po != null ? formatRp(po!.total) : 'Rp 0';

    final content = Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  // ---------- HERO STATUS CARD ----------
                  Container(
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
                                displayCode.isEmpty ? 'PO' : displayCode,
                                style: ks(20, w: FontWeight.w700, c: KP.ink),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusPill(status: _status, short: true),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _statusDescription,
                          style: ks(13, w: FontWeight.w400, c: KP.inkSoft, h: 1.4),
                        ),
                        if (_status == PoStatus.menunggu ||
                            _status == PoStatus.diproses ||
                            _status == PoStatus.diterima) ...[
                          const SizedBox(height: 12),
                          DeliveryTrack(status: _status),
                        ],
                        const SizedBox(height: 16),
                        OrderStepper(
                          status: _status,
                          submittedTime:
                              po != null ? _shortDateTime(po!.createdAt) : null,
                          reviewedTime: po?.decidedAt != null
                              ? _shortDateTime(po!.decidedAt!)
                              : null,
                          receivedTime: po?.receivedAt != null
                              ? _shortDateTime(po!.receivedAt!)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  if (_status == PoStatus.ditolak) ...[
                    const SizedBox(height: 12),
                    _RejectReasonSection(
                      reason: po?.rejectReason ?? rejectReason ?? '-',
                    ),
                  ],
                  const SizedBox(height: 12),

                  // ---------- INFO META ----------
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: PurchaseTokens.card(),
                    child: Column(
                      children: [
                        _MetaRow(label: 'Tanggal & waktu', value: displayDate),
                        const Divider(height: 20, color: KP.line),
                        _MetaRow(label: 'Diajukan oleh', value: displayRequester),
                        if (displaySupplier.trim().isNotEmpty) ...[
                          const Divider(height: 20, color: KP.line),
                          _MetaRow(label: 'Supplier', value: displaySupplier),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ---------- BARANG DIPESAN ----------
                  _ItemsCard(
                    items: _items,
                    total: displayTotal,
                    editable: _isDraft,
                  ),
                ],
              ),
            ),
          ),
          if (_isDraft)
            _StickyFooter(
              label: 'Ajukan Purchase Order',
              onTap: () => _ajukanDraft(context),
            )
          else if (_status == PoStatus.diproses && po != null)
            _StickyFooter(
              label: 'Terima Barang',
              onTap: () {
                final terimaPo =
                    terimaDariPo(po!, ReceiptService.instance.of(po!.code));
                Navigator.push(
                  context,
                  slideFromRightRoute(DetailTerimaPage(po: terimaPo)),
                );
              },
            ),
        ],
    );

    if (embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Detail Purchase Order'),
          Expanded(
            child: AdaptiveCenteredPane(maxWidth: 820, child: content),
          ),
        ],
      ),
    );
  }

  Future<void> _ajukanDraft(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Ajukan Purchase Order?'),
        content: const Text('PO akan dikirim ke Owner untuk direview.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Ajukan'),
          ),
        ],
      ),
    );
    if (ok == true && po != null) {
      try {
        await PoService.instance.ajukanDraft(po!);
      } catch (e) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal mengajukan PO: $e')),
        );
        return;
      }
    }
    if (ok == true) {
      showSuccessToast(messenger, 'PO diajukan ke Owner');
      nav.maybePop();
    }
  }
}

// ============================ BADGE STATUS PO ============================
/// Badge status PO (dipakai juga oleh review_po.dart).
class PoBadge extends StatelessWidget {
  final PoStatus status;
  final bool short;

  const PoBadge({super.key, required this.status, this.short = false});

  @override
  Widget build(BuildContext context) =>
      StatusPill(status: status, short: short);
}

class _RejectReasonSection extends StatelessWidget {
  final String reason;
  const _RejectReasonSection({required this.reason});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<PurchaseStatusColors>() ??
        PurchaseStatusColors.standard;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: colors.rejectedBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.close_rounded, size: 18, color: colors.rejectedFg),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              reason.trim().isEmpty ? '-' : reason,
              style: ks(13, w: FontWeight.w600, c: colors.rejectedFg, h: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: ks(13, w: FontWeight.w400, c: KP.inkSoft)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            textAlign: TextAlign.right,
            style: ks(13, w: FontWeight.w600, c: KP.ink),
          ),
        ),
      ],
    );
  }
}

// ============================ KARTU BARANG DIPESAN ============================
class _ItemsCard extends StatelessWidget {
  final List<_PoItem> items;
  final String total;
  final bool editable;

  const _ItemsCard({
    required this.items,
    required this.total,
    required this.editable,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: PurchaseTokens.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Barang dipesan',
              style: ks(16, w: FontWeight.w700, c: KP.navy),
            ),
          ),
          const Divider(height: 1, color: KP.line),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Belum ada item pada PO ini.',
                      style: ks(13, c: KP.inkSoft),
                    ),
                  )
                else
                  for (int i = 0; i < items.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: KP.line),
                    editable
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: _DraftItemBlock(item: items[i]),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        items[i].name,
                                        style: ks(14,
                                            w: FontWeight.w600, c: KP.ink),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${items[i].qty} × ${items[i].price}',
                                        style: ks(13,
                                            w: FontWeight.w400, c: KP.inkSoft),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  items[i].subtotal,
                                  textAlign: TextAlign.right,
                                  style: rupiahTextStyle(14,
                                      w: FontWeight.w700, c: KP.ink),
                                ),
                              ],
                            ),
                          ),
                  ],
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
              color: KP.cream,
              border: Border(top: BorderSide(color: KP.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total PO',
                    style: ks(14, w: FontWeight.w700, c: KP.brown),
                  ),
                ),
                Text(
                  total,
                  textAlign: TextAlign.right,
                  style: rupiahTextStyle(17, w: FontWeight.w700, c: KP.brown),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftItemBlock extends StatelessWidget {
  final _PoItem item;
  const _DraftItemBlock({required this.item});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: ks(14, w: FontWeight.w600, c: KP.ink),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _DraftField(text: item.qty, width: 72),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('×', style: ks(13, c: KP.inkSoft)),
            ),
            _DraftField(text: item.price, width: 112),
            const Spacer(),
            Text(
              item.subtotal,
              textAlign: TextAlign.right,
              style: rupiahTextStyle(14, w: FontWeight.w700, c: KP.ink),
            ),
          ],
        ),
      ],
    );
  }
}

class _DraftField extends StatelessWidget {
  final String text;
  final double width;
  const _DraftField({required this.text, required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: KP.line),
      ),
      child: TextFormField(
        initialValue: text,
        style: ks(13, w: FontWeight.w500, c: KP.ink),
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

class _StickyFooter extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _StickyFooter({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KP.line)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      child: PressScale(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 50,
          decoration: BoxDecoration(
            color: kPurchaseAccent,
            borderRadius: BorderRadius.circular(PurchaseTokens.buttonRadius),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: ks(15, w: FontWeight.w700, c: Colors.white),
          ),
        ),
      ),
    );
  }
}

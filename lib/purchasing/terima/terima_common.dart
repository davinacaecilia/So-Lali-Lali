import 'package:flutter/material.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar;
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../models/receipt_data.dart';
import '../../services/receipt_service.dart';
import '../partials/colors.dart';
import '../purchase/purchase_widgets.dart'
    show PressScale, PurchaseStatusColors, PurchaseTokens, kPurchaseAccent;

// ============================ MODEL ============================
enum TerimaStatus { menunggu, sebagian, selesai }

/// 12 -> "12", 12.5 -> "12,5"
String fmtQ(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString().replaceAll('.', ',');

class TerimaItem {
  final String ingredientId;
  final String name;
  final String unit;
  final double ordered; // jumlah di PO
  final double already; // sudah diterima pada penerimaan sebelumnya
  double? received; // jumlah pada sesi ini; null = belum dicek
  DateTime? expiry;
  String note;

  TerimaItem(this.name, this.ordered,
      {this.ingredientId = '',
        this.unit = '',
        this.already = 0,
        this.received,
        this.expiry,
        this.note = ''});

  double get remaining => (ordered - already) < 0 ? 0 : ordered - already;
  bool get complete => remaining <= 1e-6;
  bool get checked => complete || received != null;
  String get orderedText => '${fmtQ(ordered)} $unit';
}

class TerimaPo {
  final String code, supplier, summary;
  final TerimaStatus status;
  final String? receivedDate;
  final List<TerimaItem> items;
  final PurchaseOrder po;

  const TerimaPo(this.code, this.supplier, this.summary, this.status, this.items,
      {this.receivedDate, required this.po});

  int get lengkap => items.where((e) => e.complete).length;
}

/// PO (diproses/diterima) + riwayat penerimaannya -> model halaman Terima.
TerimaPo terimaDariPo(PurchaseOrder po, List<PoReceipt> receipts) {
  final sudah = <String, double>{};
  for (final r in receipts) {
    for (final l in r.items) {
      final k = ReceiptService.kunci(l.ingredientId, l.name);
      sudah[k] = (sudah[k] ?? 0) + l.received;
    }
  }
  final status = po.status == PoStatus.diterima
      ? TerimaStatus.selesai
      : (receipts.isEmpty ? TerimaStatus.menunggu : TerimaStatus.sebagian);
  return TerimaPo(
    po.code,
    po.supplier,
    po.summary,
    status,
    [
      for (final l in po.items)
        TerimaItem(l.name, l.qty,
            ingredientId: l.ingredientId,
            unit: l.unit,
            already: sudah[ReceiptService.kunci(l.ingredientId, l.name)] ?? 0),
    ],
    receivedDate: po.receivedAt == null ? null : fmtDate(po.receivedAt!),
    po: po,
  );
}

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
String fmtDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

// ============================ STYLE ============================
TextStyle ts(double size, FontWeight w, Color c, {double? h}) =>
    TextStyle(fontFamily: kFont, fontSize: size, fontWeight: w, color: c, height: h);

BoxDecoration cardDeco({Color color = Colors.white}) =>
    PurchaseTokens.card(color: color);

// ============================ WIDGETS ============================
class TerimaTopBar extends StatelessWidget {
  final String title;
  const TerimaTopBar({super.key, required this.title});

  @override
  Widget build(BuildContext context) => KitchenTopBar(title: title);
}

class TBadge extends StatelessWidget {
  final String label;
  final Color bg, fg;
  const TBadge(this.label, this.bg, this.fg, {super.key});

  factory TBadge.status(TerimaStatus s) {
    const c = PurchaseStatusColors.standard;
    switch (s) {
      case TerimaStatus.menunggu:
        return TBadge('Menunggu', c.waitingBg, c.waitingFg);
      case TerimaStatus.sebagian:
        return TBadge('Diterima Sebagian', c.shippingBg, c.shippingFg);
      case TerimaStatus.selesai:
        return TBadge('Selesai', c.receivedBg, c.receivedFg);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(PurchaseTokens.pillRadius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: ks(12, w: FontWeight.w600, c: fg)),
      ],
    ),
  );
}

class TButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final bool arrow;
  const TButton(this.label,
      {super.key, this.onTap, this.outlined = false, this.arrow = false});

  @override
  Widget build(BuildContext context) {
    final bool on = onTap != null;
    final Color bg = outlined
        ? Colors.white
        : (on ? kPurchaseAccent : kPurchaseAccent.withValues(alpha: 0.35));
    final Color fg = outlined ? KP.navy : Colors.white;
    return PressScale(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(PurchaseTokens.buttonRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(PurchaseTokens.buttonRadius),
          child: Container(
            height: 50,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: outlined
                ? BoxDecoration(
              borderRadius:
              BorderRadius.circular(PurchaseTokens.buttonRadius),
              border: Border.all(color: KP.navy),
            )
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: ks(15, w: FontWeight.w700, c: fg)),
                if (arrow) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TWarnBox extends StatelessWidget {
  final String text;

  /// Bagian dari [text] yang ditebalkan (mis. "4 hari"). Opsional.
  final String? boldText;
  const TWarnBox(this.text, {super.key, this.boldText});

  Widget _isi() {
    final style = ts(12, FontWeight.w400, AppColors.menungguText, h: 1.4);
    final b = boldText;
    final i = (b == null || b.isEmpty) ? -1 : text.indexOf(b);
    if (i < 0) return Text(text, style: style);
    return Text.rich(
      TextSpan(style: style, children: [
        TextSpan(text: text.substring(0, i)),
        TextSpan(text: b, style: const TextStyle(fontWeight: FontWeight.w700)),
        TextSpan(text: text.substring(i + b!.length)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.cardWarnBg,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.cardWarnBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 18, color: AppColors.menungguText),
        const SizedBox(width: 8),
        Expanded(child: _isi()),
      ],
    ),
  );
}

class TItemTile extends StatelessWidget {
  final String name, sub;
  const TItemTile({super.key, required this.name, required this.sub});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: AppColors.iconTile, borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.inventory_2, color: AppColors.iconBrown, size: 22),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ts(14, FontWeight.w600, AppColors.brownDark, h: 1.3),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(11, FontWeight.w400, AppColors.subText),
            ),
          ],
        ),
      ),
    ],
  );
}

Widget sectionTitle(String t) =>
    Text(t, style: ks(17, w: FontWeight.w700, c: KP.navy));
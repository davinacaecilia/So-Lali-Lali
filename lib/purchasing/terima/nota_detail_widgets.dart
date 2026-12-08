import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show cloudinaryResize;
import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/purchase_order.dart' show PurchaseOrder;
import '../../models/receipt_data.dart' show PoReceipt;
import '../purchase/po_draft_state.dart' show formatPoRupiah;
import '../purchase/purchase_widgets.dart'
    show PressScale, PurchaseTokens, kPurchaseAccent;
import 'terima_common.dart' show fmtQ;

/// Token warna dan gaya halaman Detail nota (Material 3 ThemeExtension).
@immutable
class NotaDetailTheme extends ThemeExtension<NotaDetailTheme> {
  final Color background;
  final Color surface;
  final Color surfaceTint;
  final Color border;
  final Color accent;
  final Color accentSoft;
  final Color navy;
  final Color ink;
  final Color inkSoft;
  final Color safe;
  final Color safeBg;
  final Color diff;
  final Color diffBg;
  final Color danger;
  final Color dangerBg;

  const NotaDetailTheme({
    required this.background,
    required this.surface,
    required this.surfaceTint,
    required this.border,
    required this.accent,
    required this.accentSoft,
    required this.navy,
    required this.ink,
    required this.inkSoft,
    required this.safe,
    required this.safeBg,
    required this.diff,
    required this.diffBg,
    required this.danger,
    required this.dangerBg,
  });

  static const NotaDetailTheme standard = NotaDetailTheme(
    background: Color(0xFFFAF7F0),
    surface: Colors.white,
    surfaceTint: Color(0xFFF6F1E6),
    border: Color(0xFFE6DEC9),
    accent: kPurchaseAccent,
    accentSoft: Color(0xFFFFF4E5),
    navy: KP.navy,
    ink: KP.ink,
    inkSoft: Color(0xFF6B5D4D),
    safe: Color(0xFF15803D),
    safeBg: Color(0xFFDCFCE7),
    diff: Color(0xFFB45309),
    diffBg: Color(0xFFFEF3C7),
    danger: Color(0xFFB91C1C),
    dangerBg: Color(0xFFFEE2E2),
  );

  @override
  NotaDetailTheme copyWith({
    Color? background,
    Color? surface,
    Color? surfaceTint,
    Color? border,
    Color? accent,
    Color? accentSoft,
    Color? navy,
    Color? ink,
    Color? inkSoft,
    Color? safe,
    Color? safeBg,
    Color? diff,
    Color? diffBg,
    Color? danger,
    Color? dangerBg,
  }) {
    return NotaDetailTheme(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceTint: surfaceTint ?? this.surfaceTint,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      navy: navy ?? this.navy,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      safe: safe ?? this.safe,
      safeBg: safeBg ?? this.safeBg,
      diff: diff ?? this.diff,
      diffBg: diffBg ?? this.diffBg,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
    );
  }

  @override
  NotaDetailTheme lerp(ThemeExtension<NotaDetailTheme>? other, double t) {
    if (other is! NotaDetailTheme) return this;
    return NotaDetailTheme(
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceTint: Color.lerp(surfaceTint, other.surfaceTint, t) ?? surfaceTint,
      border: Color.lerp(border, other.border, t) ?? border,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t) ?? accentSoft,
      navy: Color.lerp(navy, other.navy, t) ?? navy,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t) ?? inkSoft,
      safe: Color.lerp(safe, other.safe, t) ?? safe,
      safeBg: Color.lerp(safeBg, other.safeBg, t) ?? safeBg,
      diff: Color.lerp(diff, other.diff, t) ?? diff,
      diffBg: Color.lerp(diffBg, other.diffBg, t) ?? diffBg,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t) ?? dangerBg,
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatNotaDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String formatNotaDateTime(DateTime d) {
  final h = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  return '${formatNotaDate(d)}, $h:$m';
}

/// Pill status konsisten (titik warna + teks).
class NotaStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const NotaStatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
  });

  factory NotaStatusPill.matched(String label) => NotaStatusPill(
        label: label,
        color: NotaDetailTheme.standard.safe,
        background: NotaDetailTheme.standard.safeBg,
      );

  factory NotaStatusPill.diff(String label) => NotaStatusPill(
        label: label,
        color: NotaDetailTheme.standard.diff,
        background: NotaDetailTheme.standard.diffBg,
      );

  factory NotaStatusPill.shortage(String label) => NotaStatusPill(
        label: label,
        color: NotaDetailTheme.standard.danger,
        background: NotaDetailTheme.standard.dangerBg,
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: ks(12, w: FontWeight.w700, c: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris info label kiri / nilai kanan, mendukung tap dan tekan lama untuk salin.
class NotaInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool copyOnLongPress;

  const NotaInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
    this.copyOnLongPress = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<NotaDetailTheme>() ??
        NotaDetailTheme.standard;

    return Semantics(
      label: '$label: $value',
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        onLongPress: copyOnLongPress
            ? () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (!context.mounted) return;
                HapticFeedback.selectionClick();
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Disalin'),
                      duration: Duration(seconds: 2),
                    ),
                  );
              }
            : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: ks(13.5, c: theme.inkSoft)),
              ),
              Text(
                value,
                style: ks(
                  13.5,
                  w: FontWeight.w700,
                  c: onTap != null ? theme.navy : theme.ink,
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: theme.navy,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu ringkasan header penerimaan (supplier, status, tanggal, PO, penerima, thumbnail foto).
class ReceiptHeaderCard extends StatelessWidget {
  final PoReceipt receipt;
  final PurchaseOrder? po;
  final bool allMatched;
  final VoidCallback? onOpenPo;
  final VoidCallback? onOpenPhoto;

  const ReceiptHeaderCard({
    super.key,
    required this.receipt,
    required this.po,
    required this.allMatched,
    this.onOpenPo,
    this.onOpenPhoto,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<NotaDetailTheme>() ??
        NotaDetailTheme.standard;
    final receiptName = 'Penerimaan ${receipt.number.toString().padLeft(2, '0')}';
    final supplierTitle = (po != null && po!.supplier.isNotEmpty)
        ? po!.supplier
        : receiptName;
    final hasPhoto = receipt.photoUrl.isNotEmpty;
    final heroTag = 'nota-photo-${receipt.id}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasPhoto) ...[
                Semantics(
                  label: 'Perbesar foto nota',
                  button: true,
                  child: GestureDetector(
                    onTap: onOpenPhoto,
                    child: Hero(
                      tag: heroTag,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: theme.surfaceTint,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.network(
                          cloudinaryResize(receipt.photoUrl, width: 200),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.broken_image_outlined,
                            color: theme.inkSoft,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            supplierTitle,
                            style: ks(18, w: FontWeight.w600, c: theme.ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        allMatched
                            ? NotaStatusPill.matched('Sesuai')
                            : NotaStatusPill.diff('Ada selisih'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$receiptName · ${formatNotaDateTime(receipt.createdAt)}',
                      style: ks(13, c: theme.inkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: theme.border),
          const SizedBox(height: 6),
          NotaInfoRow(
            label: 'Dari PO',
            value: receipt.poCode,
            onTap: onOpenPo,
            copyOnLongPress: true,
          ),
          if (receipt.createdByName.trim().isNotEmpty)
            NotaInfoRow(
              label: 'Diterima oleh',
              value: receipt.createdByName,
            ),
          if (!hasPhoto) ...[
            const SizedBox(height: 6),
            Text(
              'Belum ada foto nota',
              style: ks(12.5, c: theme.inkSoft),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris barang diterima di dalam kartu "Barang diterima".
class ReceiptItemRow extends StatelessWidget {
  final String name;
  final double ordered;
  final double received;
  final String unit;
  final DateTime expiry;
  final int unitPrice;
  final bool hasPoComparison;
  final double shortage;
  final VoidCallback? onTap;

  const ReceiptItemRow({
    super.key,
    required this.name,
    required this.ordered,
    required this.received,
    required this.unit,
    required this.expiry,
    required this.unitPrice,
    required this.hasPoComparison,
    required this.shortage,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<NotaDetailTheme>() ??
        NotaDetailTheme.standard;
    final subtotal = (received * unitPrice).round();
    final hasDiff = shortage > 1e-6 || (ordered - received).abs() > 1e-6;

    final NotaStatusPill pill;
    if (shortage > 1e-6) {
      pill = NotaStatusPill.shortage('Kurang ${fmtQ(shortage)} $unit');
    } else if (hasDiff) {
      pill = NotaStatusPill.diff('Selisih');
    } else {
      pill = NotaStatusPill.matched(
        hasPoComparison ? 'Sesuai pesanan' : 'Sesuai',
      );
    }

    final qtyPriceText = unitPrice > 0
        ? '${fmtQ(received)} $unit × ${formatPoRupiah(unitPrice)}'
        : '${fmtQ(received)} $unit';

    return Semantics(
      label: '$name, $qtyPriceText, kedaluwarsa ${formatNotaDate(expiry)}',
      button: onTap != null,
      child: PressScale(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: ks(16, w: FontWeight.w600, c: theme.ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        pill,
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            qtyPriceText,
                            style: ks(13, c: theme.inkSoft).copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (unitPrice > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            formatPoRupiah(subtotal),
                            textAlign: TextAlign.right,
                            style: ks(15, w: FontWeight.w700, c: theme.ink)
                                .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Kedaluwarsa ${formatNotaDate(expiry)}',
                      style: ks(13, c: theme.inkSoft),
                    ),
                    if (hasDiff && ordered > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Dipesan ${fmtQ(ordered)} $unit · diterima ${fmtQ(received)} $unit',
                        style: ks(12.5, w: FontWeight.w600, c: theme.diff),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: theme.inkSoft,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Bar total nota dengan latar aksen muda dan animasi angka count-up sekali.
class TotalBar extends StatefulWidget {
  final int total;

  const TotalBar({super.key, required this.total});

  @override
  State<TotalBar> createState() => _TotalBarState();
}

class _TotalBarState extends State<TotalBar> {
  bool _initialDone = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<NotaDetailTheme>() ??
        NotaDetailTheme.standard;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.accentSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total nota',
            style: ks(14.5, w: FontWeight.w700, c: theme.ink),
          ),
          (!_initialDone && !reduceMotion)
              ? TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: widget.total.toDouble()),
                  duration: const Duration(milliseconds: 500),
                  curve: PurchaseTokens.ease,
                  onEnd: () {
                    if (mounted) setState(() => _initialDone = true);
                  },
                  builder: (context, val, _) => Text(
                    formatPoRupiah(val.round()),
                    textAlign: TextAlign.right,
                    style: ks(20, w: FontWeight.w700, c: theme.accent).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                )
              : Text(
                  formatPoRupiah(widget.total),
                  textAlign: TextAlign.right,
                  style: ks(20, w: FontWeight.w700, c: theme.accent).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
        ],
      ),
    );
  }
}

/// Viewer foto nota layar penuh dengan Hero, pinch-to-zoom, dan muat ulang bila gagal.
class ReceiptPhotoViewer extends StatefulWidget {
  final String heroTag;
  final String photoUrl;
  final String title;
  final bool offline;

  const ReceiptPhotoViewer({
    super.key,
    required this.heroTag,
    required this.photoUrl,
    required this.title,
    this.offline = false,
  });

  @override
  State<ReceiptPhotoViewer> createState() => _ReceiptPhotoViewerState();
}

class _ReceiptPhotoViewerState extends State<ReceiptPhotoViewer> {
  int _reloadKey = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Hero(
                  tag: widget.heroTag,
                  child: Image.network(
                    widget.photoUrl,
                    key: ValueKey(_reloadKey),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.broken_image_outlined,
                            color: Colors.white70,
                            size: 48,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.offline
                                ? 'Kamu sedang offline. Foto belum tersimpan.'
                                : 'Gagal memuat foto nota',
                            textAlign: TextAlign.center,
                            style: ks(14, c: Colors.white70),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _reloadKey++),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              side: const BorderSide(color: Colors.white70),
                            ),
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            label: Text(
                              'Muat ulang foto',
                              style: ks(13, w: FontWeight.w700, c: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(16, w: FontWeight.w700, c: Colors.white),
                    ),
                  ),
                  Semantics(
                    label: 'Tutup foto nota',
                    button: true,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton loading untuk Detail nota agar bebas layout shift.
class NotaDetailSkeleton extends StatelessWidget {
  const NotaDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<NotaDetailTheme>() ??
        NotaDetailTheme.standard;

    Widget box(double h) => Container(
          width: double.infinity,
          height: h,
          decoration: BoxDecoration(
            color: theme.surfaceTint,
            borderRadius: BorderRadius.circular(16),
          ),
        );

    return Column(
      children: [
        box(148),
        const SizedBox(height: 16),
        box(180),
        const SizedBox(height: 14),
        box(56),
      ],
    );
  }
}

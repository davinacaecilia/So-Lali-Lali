import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show formatQty;
import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/ingredient.dart' show Batch, Ingredient;
import '../purchase/purchase_widgets.dart'
    show PressScale, PurchaseSheetHeader, PurchaseTokens, kPurchaseAccent;
import 'filter_bahan.dart' show StokStatus;

/// Token warna dan gaya halaman Informasi bahan (Material 3 ThemeExtension).
@immutable
class StockDetailTheme extends ThemeExtension<StockDetailTheme> {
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
  final Color low;
  final Color lowBg;
  final Color danger;
  final Color dangerBg;

  const StockDetailTheme({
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
    required this.low,
    required this.lowBg,
    required this.danger,
    required this.dangerBg,
  });

  static const StockDetailTheme standard = StockDetailTheme(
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
    low: Color(0xFFB45309),
    lowBg: Color(0xFFFEF3C7),
    danger: Color(0xFFB91C1C),
    dangerBg: Color(0xFFFEE2E2),
  );

  @override
  StockDetailTheme copyWith({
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
    Color? low,
    Color? lowBg,
    Color? danger,
    Color? dangerBg,
  }) {
    return StockDetailTheme(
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
      low: low ?? this.low,
      lowBg: lowBg ?? this.lowBg,
      danger: danger ?? this.danger,
      dangerBg: dangerBg ?? this.dangerBg,
    );
  }

  @override
  StockDetailTheme lerp(ThemeExtension<StockDetailTheme>? other, double t) {
    if (other is! StockDetailTheme) return this;
    return StockDetailTheme(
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
      low: Color.lerp(low, other.low, t) ?? low,
      lowBg: Color.lerp(lowBg, other.lowBg, t) ?? lowBg,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t) ?? dangerBg,
    );
  }
}

Duration _dur(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ms);

/// Logika terpusat status stok bahan berdasarkan TOTAL stok vs stok minimal.
StokStatus computeStockStatus(int totalStock, int minStock) {
  if (totalStock <= 0) return StokStatus.habis;
  if (totalStock < minStock) return StokStatus.menipis;
  return StokStatus.aman;
}

/// Format tanggal tunggal konsisten di seluruh aplikasi ("28 Nov 2026").
String formatShortDate(DateTime d) {
  const months = [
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
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// Hitung selisih hari dari hari ini (negatif = sudah lewat).
int computeDaysLeft(DateTime expiryDate) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final exp = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
  return exp.difference(today).inDays;
}

/// Format teks sisa waktu kadaluwarsa dinamis.
String formatExpiryRemaining(int daysLeft) {
  if (daysLeft < 0) return 'Sudah lewat ${daysLeft.abs()} hari';
  if (daysLeft == 0) return 'Hari ini';
  if (daysLeft == 1) return 'Besok';
  return '$daysLeft hari lagi';
}

/// Pill status konsisten (titik warna + teks).
class StockStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const StockStatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
  });

  factory StockStatusPill.fromStockStatus(StokStatus status) {
    const t = StockDetailTheme.standard;
    switch (status) {
      case StokStatus.habis:
        return StockStatusPill(
          label: 'Habis',
          color: t.danger,
          background: t.dangerBg,
        );
      case StokStatus.menipis:
        return StockStatusPill(
          label: 'Menipis',
          color: t.low,
          background: t.lowBg,
        );
      case StokStatus.aman:
      case StokStatus.semua:
        return StockStatusPill(
          label: 'Aman',
          color: t.safe,
          background: t.safeBg,
        );
    }
  }

  factory StockStatusPill.expiringSoon() {
    const t = StockDetailTheme.standard;
    return StockStatusPill(
      label: 'Segera kadaluwarsa',
      color: t.low,
      background: t.lowBg,
    );
  }

  factory StockStatusPill.expired() {
    const t = StockDetailTheme.standard;
    return StockStatusPill(
      label: 'Kadaluwarsa',
      color: t.danger,
      background: t.dangerBg,
    );
  }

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

/// Kartu utama "Stok" dengan total persediaan, status pill, bar stok vs batas
/// minimal, serta info Stok minimal dan Masa simpan.
class StockSummaryCard extends StatefulWidget {
  final Ingredient ingredient;
  final int totalBaseQty;

  const StockSummaryCard({
    super.key,
    required this.ingredient,
    required this.totalBaseQty,
  });

  @override
  State<StockSummaryCard> createState() => _StockSummaryCardState();
}

class _StockSummaryCardState extends State<StockSummaryCard> {
  bool _initialDone = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    final ing = widget.ingredient;
    final status = computeStockStatus(widget.totalBaseQty, ing.minStock);
    final unit = ing.unit;
    final displayTotal = widget.totalBaseQty / unit.factor;
    final statusColor = switch (status) {
      StokStatus.habis => theme.danger,
      StokStatus.menipis => theme.low,
      StokStatus.aman || StokStatus.semua => theme.safe,
    };

    // Skala bar: minStock di sekitar 40% atau maxScale = max(total, minStock * 2, 1)
    final maxScale = [
      widget.totalBaseQty.toDouble(),
      ing.minStock * 2.0,
      1.0,
    ].reduce((a, b) => a > b ? a : b);
    final fillRatio = (widget.totalBaseQty / maxScale).clamp(0.0, 1.0);
    final minMarkerRatio =
        ing.minStock > 0 ? (ing.minStock / maxScale).clamp(0.04, 0.96) : null;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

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
          Text(
            'Stok',
            style: ks(13, w: FontWeight.w600, c: theme.inkSoft),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: (!_initialDone && !reduceMotion)
                    ? TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: displayTotal),
                        duration: const Duration(milliseconds: 600),
                        curve: PurchaseTokens.ease,
                        onEnd: () {
                          if (mounted) setState(() => _initialDone = true);
                        },
                        builder: (context, val, _) {
                          final rounded = (val * unit.factor).round();
                          return Text(
                            formatQty(rounded, unit),
                            style: ks(28, w: FontWeight.w700, c: theme.ink)
                                .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          );
                        },
                      )
                    : AnimatedSwitcher(
                        duration: _dur(context, 150),
                        switchInCurve: PurchaseTokens.ease,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.16),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Align(
                          key: ValueKey(widget.totalBaseQty),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            formatQty(widget.totalBaseQty, unit),
                            style: ks(28, w: FontWeight.w700, c: theme.ink)
                                .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
              StockStatusPill.fromStockStatus(status),
            ],
          ),
          const SizedBox(height: 12),
          _StockBar(
            ratio: fillRatio,
            minMarkerRatio: minMarkerRatio,
            color: statusColor,
            animateInitial: !_initialDone && !reduceMotion,
          ),
          const SizedBox(height: 16),
          Divider(height: 1, thickness: 1, color: theme.border),
          const SizedBox(height: 12),
          _InfoRow(
            label: 'Stok minimal',
            value: formatQty(ing.minStock, unit),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: theme.border),
          const SizedBox(height: 10),
          _InfoRow(
            label: 'Masa simpan',
            value: '${ing.shelfLifeValue} ${ing.shelfLifeUnit}',
          ),
        ],
      ),
    );
  }
}

class _StockBar extends StatelessWidget {
  final double ratio;
  final double? minMarkerRatio;
  final Color color;
  final bool animateInitial;

  const _StockBar({
    required this.ratio,
    required this.minMarkerRatio,
    required this.color,
    required this.animateInitial,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return SizedBox(
          height: 12,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                width: w,
                decoration: BoxDecoration(
                  color: theme.surfaceTint,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: animateInitial ? 0 : ratio,
                  end: ratio,
                ),
                duration: _dur(context, animateInitial ? 600 : 200),
                curve: PurchaseTokens.ease,
                builder: (context, val, _) => Container(
                  height: 8,
                  width: (w * val).clamp(0.0, w),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (minMarkerRatio != null)
                Positioned(
                  left: (w * minMarkerRatio!).clamp(2.0, w - 4.0),
                  child: Tooltip(
                    message: 'Batas minimal',
                    child: Container(
                      width: 2.5,
                      height: 12,
                      decoration: BoxDecoration(
                        color: theme.inkSoft,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    return Row(
      children: [
        Expanded(
          child: Text(label, style: ks(13.5, c: theme.inkSoft)),
        ),
        Text(
          value,
          style: ks(14, w: FontWeight.w700, c: theme.ink).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// Kondisi banner peringatan stok di halaman detail bahan.
bool shouldShowLowStockBanner(Ingredient ing, int totalBaseQty) {
  if (totalBaseQty <= 0 || totalBaseQty < ing.minStock) return true;
  if (ing.minStock > 0 &&
      totalBaseQty <= ing.minStock + (5 * ing.unit.factor)) {
    return true;
  }
  return false;
}

/// Banner peringatan tunggal di bawah kartu Stok saat status Habis / di bawah / mendekati minimal.
class LowStockBanner extends StatelessWidget {
  final StokStatus status;
  final bool isBelowMin;
  final VoidCallback? onCreatePo;
  final String actionLabel;

  const LowStockBanner({
    super.key,
    required this.status,
    this.isBelowMin = true,
    this.onCreatePo,
    this.actionLabel = 'Buat PO',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    final isHabis = status == StokStatus.habis;
    final bg = isHabis ? theme.dangerBg : theme.lowBg;
    final fg = isHabis ? theme.danger : theme.low;
    final msg = isHabis
        ? 'Stok bahan habis, segera pesan ke supplier'
        : isBelowMin
            ? 'Stok di bawah batas minimal'
            : 'Stok mendekati batas minimal';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            isHabis ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
            size: 20,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              msg,
              style: ks(13, w: FontWeight.w600, c: fg),
            ),
          ),
          const SizedBox(width: 8),
          if (onCreatePo != null)
            PressScale(
              onTap: () {
                HapticFeedback.selectionClick();
                onCreatePo!();
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  actionLabel,
                  style: ks(12.5, w: FontWeight.w700, c: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Teks sisa waktu kadaluwarsa berwarna status (amber <= 7 hari, merah lewat).
class ExpiryText extends StatelessWidget {
  final DateTime expiryDate;

  const ExpiryText({super.key, required this.expiryDate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    final days = computeDaysLeft(expiryDate);
    final label = formatExpiryRemaining(days);
    final Color color;
    final FontWeight weight;
    if (days < 0) {
      color = theme.danger;
      weight = FontWeight.w700;
    } else if (days <= 7) {
      color = theme.low;
      weight = FontWeight.w700;
    } else {
      color = theme.inkSoft;
      weight = FontWeight.w500;
    }

    return Text(
      label,
      style: ks(12.5, w: weight, c: color).copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Kartu satu batch persediaan dengan gaya seragam, label FEFO "Pakai dulu",
/// dan latar merah sangat muda jika sudah melewati tanggal kadaluwarsa.
class BatchCard extends StatelessWidget {
  final Batch batch;
  final Ingredient ingredient;
  final bool useFirst;
  final VoidCallback onTap;

  const BatchCard({
    super.key,
    required this.batch,
    required this.ingredient,
    required this.useFirst,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    final days = computeDaysLeft(batch.expiryDate);
    final isExpired = days < 0;
    final isSoon = !isExpired && days <= 7;

    StockStatusPill? pill;
    if (isExpired) {
      pill = StockStatusPill.expired();
    } else if (isSoon) {
      pill = StockStatusPill.expiringSoon();
    }

    return Semantics(
      label:
          '${batch.label}, ${formatQty(batch.quantity, ingredient.unit)}, baik sebelum ${formatShortDate(batch.expiryDate)}, ${formatExpiryRemaining(days)}',
      button: true,
      child: PressScale(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isExpired ? const Color(0xFFFFF5F5) : theme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isExpired
                  ? theme.danger.withValues(alpha: 0.3)
                  : theme.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          batch.label,
                          style: ks(15, w: FontWeight.w600, c: theme.ink),
                        ),
                        if (useFirst && !isExpired)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: theme.accentSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Pakai dulu',
                              style: ks(
                                11,
                                w: FontWeight.w700,
                                c: theme.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (pill != null) pill,
                ],
              ),
              const SizedBox(height: 10),
              Text(
                formatQty(batch.quantity, ingredient.unit),
                style: ks(20, w: FontWeight.w700, c: theme.ink).copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'Baik sebelum ${formatShortDate(batch.expiryDate)}',
                    style: ks(12.5, c: theme.inkSoft),
                  ),
                  ExpiryText(expiryDate: batch.expiryDate),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet detail satu batch (hanya menampilkan data yang tersedia di backend).
Future<void> showBatchDetailSheet({
  required BuildContext context,
  required Batch batch,
  required Ingredient ingredient,
  required bool useFirst,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: StockDetailTheme.standard.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: _dur(context, 300),
      reverseDuration: _dur(context, 220),
      curve: PurchaseTokens.ease,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: (ctx) {
      final theme = StockDetailTheme.standard;
      final days = computeDaysLeft(batch.expiryDate);
      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PurchaseSheetHeader(
              title: batch.label,
              subtitle: ingredient.name,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.border),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      label: 'Stok batch',
                      value: formatQty(batch.quantity, ingredient.unit),
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, thickness: 1, color: theme.border),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Baik sebelum',
                      value: formatShortDate(batch.expiryDate),
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, thickness: 1, color: theme.border),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Sisa waktu',
                            style: ks(13.5, c: theme.inkSoft),
                          ),
                        ),
                        ExpiryText(expiryDate: batch.expiryDate),
                      ],
                    ),
                    if (batch.receivedAt != null) ...[
                      const SizedBox(height: 10),
                      Divider(height: 1, thickness: 1, color: theme.border),
                      const SizedBox(height: 10),
                      _InfoRow(
                        label: 'Tanggal masuk',
                        value: formatShortDate(batch.receivedAt!),
                      ),
                    ],
                    if (useFirst && days >= 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: theme.accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Urutan FEFO: gunakan batch ini lebih dulu.',
                          style: ks(12.5, w: FontWeight.w600, c: theme.accent),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Skeleton loading dengan ukuran setara konten asli (anti layout shift).
class StockDetailSkeleton extends StatelessWidget {
  const StockDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;

    Widget box(double h, {double r = 16}) => Container(
          width: double.infinity,
          height: h,
          decoration: BoxDecoration(
            color: theme.surfaceTint,
            borderRadius: BorderRadius.circular(r),
          ),
        );

    return Column(
      children: [
        box(108),
        const SizedBox(height: 14),
        box(108),
      ],
    );
  }
}

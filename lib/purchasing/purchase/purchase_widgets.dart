import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/purchase_order.dart';
import '../partials/colors.dart' show kFont;

/// Aksen oranye merek versi lebih gelap agar kontras teks putih >= 4.5:1.
const Color kPurchaseAccent = Color(0xFFC27206);

/// Skala spasi kelipatan 4px & radius konsisten.
class PurchaseTokens {
  PurchaseTokens._();
  static const double cardRadius = 16;
  static const double buttonRadius = 12;
  static const double pillRadius = 14;
  static const Curve ease = Curves.easeOutCubic;

  static BoxDecoration card({Color color = Colors.white}) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(color: KP.line, width: 1),
      );
}

/// ThemeExtension untuk warna status Purchase Order.
@immutable
class PurchaseStatusColors extends ThemeExtension<PurchaseStatusColors> {
  final Color waitingBg;
  final Color waitingFg;
  final Color shippingBg;
  final Color shippingFg;
  final Color receivedBg;
  final Color receivedFg;
  final Color rejectedBg;
  final Color rejectedFg;
  final Color draftBg;
  final Color draftFg;

  const PurchaseStatusColors({
    this.waitingBg = const Color(0xFFFEF3C7),
    this.waitingFg = const Color(0xFF9A6700),
    this.shippingBg = const Color(0xFFDBEAFE),
    this.shippingFg = const Color(0xFF1D4ED8),
    this.receivedBg = const Color(0xFFDCFCE7),
    this.receivedFg = const Color(0xFF15803D),
    this.rejectedBg = const Color(0xFFFEE2E2),
    this.rejectedFg = const Color(0xFFB91C1C),
    this.draftBg = const Color(0xFFF3E6D0),
    this.draftFg = const Color(0xFF6B4A1E),
  });

  static const standard = PurchaseStatusColors();

  (Color bg, Color fg, String label) of(PoStatus status, {bool short = true}) {
    switch (status) {
      case PoStatus.draft:
        return (draftBg, draftFg, 'Draft');
      case PoStatus.menunggu:
        return (waitingBg, waitingFg, short ? 'Menunggu' : 'Menunggu Review Owner');
      case PoStatus.diproses:
        return (shippingBg, shippingFg, short ? 'Diproses' : 'Dikirim');
      case PoStatus.ditolak:
        return (rejectedBg, rejectedFg, 'Ditolak');
      case PoStatus.diterima:
        return (receivedBg, receivedFg, 'Diterima');
    }
  }

  @override
  PurchaseStatusColors copyWith({
    Color? waitingBg,
    Color? waitingFg,
    Color? shippingBg,
    Color? shippingFg,
    Color? receivedBg,
    Color? receivedFg,
    Color? rejectedBg,
    Color? rejectedFg,
    Color? draftBg,
    Color? draftFg,
  }) =>
      PurchaseStatusColors(
        waitingBg: waitingBg ?? this.waitingBg,
        waitingFg: waitingFg ?? this.waitingFg,
        shippingBg: shippingBg ?? this.shippingBg,
        shippingFg: shippingFg ?? this.shippingFg,
        receivedBg: receivedBg ?? this.receivedBg,
        receivedFg: receivedFg ?? this.receivedFg,
        rejectedBg: rejectedBg ?? this.rejectedBg,
        rejectedFg: rejectedFg ?? this.rejectedFg,
        draftBg: draftBg ?? this.draftBg,
        draftFg: draftFg ?? this.draftFg,
      );

  @override
  PurchaseStatusColors lerp(PurchaseStatusColors? other, double t) {
    if (other is! PurchaseStatusColors) return this;
    return PurchaseStatusColors(
      waitingBg: Color.lerp(waitingBg, other.waitingBg, t)!,
      waitingFg: Color.lerp(waitingFg, other.waitingFg, t)!,
      shippingBg: Color.lerp(shippingBg, other.shippingBg, t)!,
      shippingFg: Color.lerp(shippingFg, other.shippingFg, t)!,
      receivedBg: Color.lerp(receivedBg, other.receivedBg, t)!,
      receivedFg: Color.lerp(receivedFg, other.receivedFg, t)!,
      rejectedBg: Color.lerp(rejectedBg, other.rejectedBg, t)!,
      rejectedFg: Color.lerp(rejectedFg, other.rejectedFg, t)!,
      draftBg: Color.lerp(draftBg, other.draftBg, t)!,
      draftFg: Color.lerp(draftFg, other.draftFg, t)!,
    );
  }
}

/// Format rupiah konsisten: "Rp 1.320.000".
String formatRp(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp $b';
}

/// Style angka rupiah dengan tabular figures.
TextStyle rupiahTextStyle(double size,
    {FontWeight w = FontWeight.w700, Color c = KP.ink}) {
  return TextStyle(
    fontFamily: kFont,
    fontSize: size,
    fontWeight: w,
    color: c,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Transisi halaman detail geser dari kanan (~350ms, easeOutCubic).
Route<T> slideFromRightRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (context, anim, secondary, child) {
      if (MediaQuery.of(context).disableAnimations) return child;
      final curved = CurvedAnimation(parent: anim, curve: PurchaseTokens.ease);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

/// Efek tekan kartu/tombol: scale 0.975 selama ditekan.
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const PressScale({super.key, required this.child, this.onTap});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final scaled = Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: (!reduce && _down) ? 0.975 : 1.0,
        duration: Duration(milliseconds: reduce ? 0 : 120),
        curve: PurchaseTokens.ease,
        child: widget.child,
      ),
    );
    if (widget.onTap == null) return scaled;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: scaled,
    );
  }
}

/// Pill status: titik warna + teks (tidak mengandalkan warna saja).
class StatusPill extends StatelessWidget {
  final PoStatus status;
  final bool short;
  const StatusPill({super.key, required this.status, this.short = true});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<PurchaseStatusColors>() ??
        PurchaseStatusColors.standard;
    final (bg, fg, label) = colors.of(status, short: short);
    final reduce = MediaQuery.of(context).disableAnimations;

    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 0 : 240),
      switchInCurve: PurchaseTokens.ease,
      child: Container(
        key: ValueKey('${status.name}_$short'),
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
            Text(
              label,
              style: ks(12, w: FontWeight.w600, c: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu Request Restock pada bagian "Perlu dibuatkan PO".
class RequestCard extends StatelessWidget {
  final String code;
  final int doneCount;
  final int totalCount;
  final VoidCallback onTap;

  const RequestCard({
    super.key,
    required this.code,
    required this.doneCount,
    required this.totalCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final double ratio = totalCount <= 0 ? 0 : (doneCount / totalCount).clamp(0.0, 1.0);
    final bool isContinue = doneCount > 0;
    final reduce = MediaQuery.of(context).disableAnimations;

    return PressScale(
      onTap: onTap,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        code,
                        style: ks(15, w: FontWeight.w700, c: KP.ink),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$doneCount dari $totalCount item sudah dibuatkan PO',
                        style: ks(13, w: FontWeight.w400, c: KP.inkSoft),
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
                      onTap: onTap,
                      borderRadius:
                          BorderRadius.circular(PurchaseTokens.buttonRadius),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Center(
                          child: Text(
                            isContinue ? 'Lanjutkan' : 'Buat PO',
                            style: ks(13, w: FontWeight.w700, c: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 4,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: reduce ? ratio : 0, end: ratio),
                  duration: Duration(milliseconds: reduce ? 0 : 700),
                  curve: PurchaseTokens.ease,
                  builder: (context, v, _) => LinearProgressIndicator(
                    value: v,
                    backgroundColor: KP.cream,
                    valueColor: const AlwaysStoppedAnimation(kPurchaseAccent),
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

/// Kartu PO pada bagian "Purchase Order".
class PoCard extends StatelessWidget {
  final PurchaseOrder po;
  final VoidCallback onTap;

  const PoCard({super.key, required this.po, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final supplierName =
        po.supplier.trim().isEmpty ? 'Supplier belum ditentukan' : po.supplier;
    return PressScale(
      onTap: onTap,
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
                StatusPill(status: po.status, short: true),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              supplierName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ks(14, w: FontWeight.w500, c: KP.inkSoft),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  '${po.items.length} item',
                  style: ks(13, w: FontWeight.w500, c: KP.inkSoft),
                ),
                const Spacer(),
                Text(
                  formatRp(po.total),
                  style: rupiahTextStyle(15, w: FontWeight.w700, c: KP.ink),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Stepper 4 langkah: Diajukan -> Review Owner -> Dikirim -> Diterima.
class OrderStepper extends StatelessWidget {
  final PoStatus status;
  final String? submittedTime;
  final String? receivedTime;

  const OrderStepper({
    super.key,
    required this.status,
    this.submittedTime,
    this.receivedTime,
  });

  int get _activeStep {
    switch (status) {
      case PoStatus.draft:
        return 0;
      case PoStatus.menunggu:
      case PoStatus.ditolak:
        return 1;
      case PoStatus.diproses:
        return 2;
      case PoStatus.diterima:
        return 4; // semua selesai
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<PurchaseStatusColors>() ??
        PurchaseStatusColors.standard;
    final activeStep = _activeStep;
    final reduce = MediaQuery.of(context).disableAnimations;

    final Color activeRingColor = switch (status) {
      PoStatus.diproses => colors.shippingFg,
      PoStatus.ditolak => colors.rejectedFg,
      PoStatus.menunggu => colors.waitingFg,
      _ => kPurchaseAccent,
    };

    final steps = [
      ('Diajukan', submittedTime),
      ('Review Owner', null),
      ('Dikirim', null),
      ('Diterima', status == PoStatus.diterima ? receivedTime : null),
    ];

    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: activeStep >= i ? 1 : 0,
                      end: activeStep >= i ? 1 : 0,
                    ),
                    duration: Duration(milliseconds: reduce ? 0 : 400),
                    curve: PurchaseTokens.ease,
                    builder: (_, v, __) => Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: KP.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: activeStep > i - 1 ? 1.0 : 0.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.receivedFg,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              _StepNode(
                done: i < activeStep,
                active: i == activeStep,
                rejected: i == activeStep && status == PoStatus.ditolak,
                doneColor: colors.receivedFg,
                activeColor: activeRingColor,
                durationMs: reduce ? 0 : 400,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < steps.length; i++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      steps[i].$1,
                      textAlign: TextAlign.center,
                      style: ks(
                        11,
                        w: i <= activeStep ? FontWeight.w700 : FontWeight.w500,
                        c: i <= activeStep ? KP.ink : KP.inkSoft,
                      ),
                    ),
                    if (steps[i].$2 != null && steps[i].$2!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        steps[i].$2!,
                        textAlign: TextAlign.center,
                        style: ks(10, c: KP.inkSoft),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepNode extends StatelessWidget {
  final bool done;
  final bool active;
  final bool rejected;
  final Color doneColor;
  final Color activeColor;
  final int durationMs;

  const _StepNode({
    required this.done,
    required this.active,
    required this.rejected,
    required this.doneColor,
    required this.activeColor,
    required this.durationMs,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: durationMs),
      curve: PurchaseTokens.ease,
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: done
            ? doneColor
            : (rejected ? activeColor : Colors.white),
        shape: BoxShape.circle,
        border: Border.all(
          color: done ? doneColor : (active ? activeColor : KP.line),
          width: active ? 2.5 : 1.5,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
          : (rejected
              ? const Icon(Icons.close_rounded, size: 15, color: Colors.white)
              : (active
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: activeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null)),
    );
  }
}

/// Visual status pengiriman di dalam kartu hero Detail PO.
class DeliveryTrack extends StatefulWidget {
  final PoStatus status;
  const DeliveryTrack({super.key, required this.status});

  @override
  State<DeliveryTrack> createState() => _DeliveryTrackState();
}

class _DeliveryTrackState extends State<DeliveryTrack>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant DeliveryTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) _syncController();
  }

  void _syncController() {
    if (widget.status == PoStatus.diproses) {
      _ctrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 4500),
      )..repeat();
    } else {
      _ctrl?.dispose();
      _ctrl = null;
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<PurchaseStatusColors>() ??
        PurchaseStatusColors.standard;
    final reduce = MediaQuery.of(context).disableAnimations;

    if (widget.status == PoStatus.menunggu) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.waitingBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.access_time_rounded, size: 20, color: colors.waitingFg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Menunggu persetujuan Owner.',
                style: ks(13, w: FontWeight.w600, c: colors.waitingFg),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.status == PoStatus.diterima) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colors.receivedBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded,
                size: 20, color: colors.receivedFg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Stok sudah diperbarui.',
                style: ks(13, w: FontWeight.w600, c: colors.receivedFg),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.status != PoStatus.diproses) {
      return const SizedBox.shrink();
    }

    final ctrl = _ctrl;
    if (reduce || ctrl == null) {
      return _trackLayout(colors, 0.55, 0);
    }

    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final t = PurchaseTokens.ease.transform(ctrl.value);
        final wheelAngle = ctrl.value * math.pi * 6;
        return _trackLayout(colors, t, wheelAngle);
      },
    );
  }

  Widget _trackLayout(
      PurchaseStatusColors colors, double progress, double wheelAngle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.shippingBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          const truckWidth = 28.0;
          const pinWidth = 24.0;
          final usable = (box.maxWidth - truckWidth - pinWidth - 12)
              .clamp(20.0, double.infinity);
          final left = usable * progress;

          return SizedBox(
            height: 32,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  left: 4,
                  right: pinWidth + 6,
                  bottom: 6,
                  child: _DashedRoad(color: colors.shippingFg.withValues(alpha: 0.35)),
                ),
                Positioned(
                  right: 0,
                  bottom: 4,
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 22,
                    color: colors.shippingFg,
                    semanticLabel: 'Tujuan pengiriman',
                  ),
                ),
                Positioned(
                  left: left,
                  bottom: 4,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_shipping_outlined,
                        size: 24,
                        color: colors.shippingFg,
                        semanticLabel: 'Pesanan sedang dikirim',
                      ),
                      Transform.rotate(
                        angle: wheelAngle,
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: colors.shippingFg,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashedRoad extends StatelessWidget {
  final Color color;
  const _DashedRoad({required this.color});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final count = (constraints.maxWidth / 10).floor().clamp(1, 100);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: 5, height: 2, color: color),
          ),
        );
      },
    );
  }
}

/// Header standar untuk semua bottom sheet di modul Purchasing.
class PurchaseSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const PurchaseSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: KP.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: ks(20, w: FontWeight.w700, c: KP.ink),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: ks(13, w: FontWeight.w400, c: KP.inkSoft),
                      ),
                    ],
                  ],
                ),
              ),
              Semantics(
                label: 'Tutup',
                button: true,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(22),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.close_rounded,
                      size: 22,
                      color: KP.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Menampilkan picker pilihan tunggal dalam modal bottom sheet beranimasi halus.
Future<T?> showPickerSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<T> items,
  required String Function(T) labelOf,
  T? selectedValue,
  String? emptyText,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 300),
      reverseDuration: Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: (ctx) {
      final maxHeight = MediaQuery.sizeOf(ctx).height * 0.72;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PurchaseSheetHeader(title: title, subtitle: subtitle),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Text(
                    emptyText ?? 'Belum ada pilihan tersedia',
                    style: ks(14, c: KP.inkSoft),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final item = items[i];
                      final isSelected = item == selectedValue;
                      return Material(
                        color: isSelected
                            ? const Color(0xFFFFF4E5)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop<T>(ctx, item);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? kPurchaseAccent : KP.line,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    labelOf(item),
                                    style: ks(
                                      14.5,
                                      w: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      c: isSelected ? kPurchaseAccent : KP.ink,
                                    ),
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 10),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 20,
                                    color: kPurchaseAccent,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Pengganti dropdown standar yang membuka bottom sheet picker saat ditekan.
class SheetDropdownField<T> extends StatelessWidget {
  final T? value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T>? onChanged;
  final String sheetTitle;
  final String? sheetSubtitle;
  final String? hint;
  final String? emptyText;
  final double height;
  final double borderRadius;
  final Color? fillColor;
  final Color? disabledFillColor;
  final Color? borderColor;
  final double borderWidth;
  final Color? iconColor;
  final double iconSize;
  final EdgeInsetsGeometry padding;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final bool enabled;
  final List<BoxShadow>? boxShadow;

  const SheetDropdownField({
    super.key,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
    required this.sheetTitle,
    this.sheetSubtitle,
    this.hint,
    this.emptyText,
    this.height = 52,
    this.borderRadius = 10,
    this.fillColor,
    this.disabledFillColor,
    this.borderColor,
    this.borderWidth = 1,
    this.iconColor,
    this.iconSize = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.textStyle,
    this.hintStyle,
    this.enabled = true,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = enabled && onChanged != null;
    final hasValue = value != null && items.contains(value);
    final displayText = hasValue
        ? labelOf(value as T)
        : (hint ?? (items.isEmpty ? (emptyText ?? 'Tidak ada pilihan') : 'Pilih'));
    final baseStyle = textStyle ?? ks(14.5, c: KP.ink);
    final effectiveHintStyle =
        hintStyle ?? baseStyle.copyWith(color: KP.inkSoft, fontWeight: FontWeight.w400);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: isEnabled
            ? (fillColor ?? Colors.white)
            : (disabledFillColor ?? KP.cream.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? KP.brown,
          width: borderWidth,
        ),
        boxShadow: boxShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: isEnabled
              ? () async {
                  FocusScope.of(context).unfocus();
                  HapticFeedback.selectionClick();
                  final picked = await showPickerSheet<T>(
                    context: context,
                    title: sheetTitle,
                    subtitle: sheetSubtitle,
                    items: items,
                    labelOf: labelOf,
                    selectedValue: value,
                    emptyText: emptyText,
                  );
                  if (picked != null) {
                    onChanged!(picked);
                  }
                }
              : null,
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    displayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: hasValue ? baseStyle : effectiveHintStyle,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: iconSize,
                  color: iconColor ?? KP.brown,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

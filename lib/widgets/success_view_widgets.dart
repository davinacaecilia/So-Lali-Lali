import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../kasir/kasir_theme.dart' show ks;
import '../kitchen/kitchen_chrome.dart' show KP, kCardDecoration;

/// Chip status dengan titik indikator (mis. "Menunggu tinjauan Owner").
class StatusChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color dotColor;

  const StatusChip({
    super.key,
    required this.label,
    this.bg = const Color(0xFFFEF3C7),
    this.fg = const Color(0xFF92400E),
    this.dotColor = KP.orange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dotColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: ks(12, w: FontWeight.w700, c: fg),
          ),
        ],
      ),
    );
  }
}

/// Satu baris data pada [SummaryCard].
class SummaryRowData {
  final String label;
  final String value;
  final Color? valueColor;

  const SummaryRowData({
    required this.label,
    required this.value,
    this.valueColor,
  });
}

/// Kartu ringkasan singkat untuk halaman sukses.
class SummaryCard extends StatelessWidget {
  final List<SummaryRowData> rows;
  final String? header;

  const SummaryCard({
    super.key,
    required this.rows,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: kCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null && header!.isNotEmpty) ...[
            Text(
              header!,
              style: ks(13, w: FontWeight.w700, c: KP.navy),
            ),
            const Divider(height: 18, color: KP.line),
          ],
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 18, color: KP.line),
            Row(
              children: [
                Text(
                  rows[i].label,
                  style: ks(12.5, w: FontWeight.w500, c: KP.inkSoft),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    rows[i].value,
                    textAlign: TextAlign.right,
                    style: ks(
                      13,
                      w: FontWeight.w700,
                      c: rows[i].valueColor ?? KP.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Ikon centang sukses beranimasi:
/// - Lingkaran scale-up dengan overshoot (`easeOutBack`)
/// - Garis centang tergambar (`CustomPainter`)
/// - Halo ripple keluar & memudar
/// - Partikel ringan palet amber/oranye/krem
class SuccessCheckIcon extends StatelessWidget {
  final Animation<double> progress;
  final double size;
  final Color color;

  const SuccessCheckIcon({
    super.key,
    required this.progress,
    this.size = 92,
    this.color = KP.orange,
  });

  @override
  Widget build(BuildContext context) {
    final outer = size + 44;
    return SizedBox(
      width: outer,
      height: outer,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          final v = progress.value;
          final circleT = Curves.easeOutBack.transform(
            (v / 0.34).clamp(0.0, 1.0),
          );
          final checkT = Curves.easeOutCubic.transform(
            ((v - 0.22) / 0.30).clamp(0.0, 1.0),
          );
          final rippleT = Curves.easeOut.transform(
            ((v - 0.40) / 0.40).clamp(0.0, 1.0),
          );
          final particleT = Curves.easeOut.transform(
            ((v - 0.38) / 0.46).clamp(0.0, 1.0),
          );

          return Stack(
            alignment: Alignment.center,
            children: [
              if (rippleT > 0 && rippleT < 1)
                Transform.scale(
                  scale: 0.72 + 0.55 * rippleT,
                  child: Opacity(
                    opacity: (1.0 - rippleT).clamp(0.0, 1.0) * 0.45,
                    child: Container(
                      width: size + 18,
                      height: size + 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 3),
                      ),
                    ),
                  ),
                ),
              if (particleT > 0 && particleT < 1)
                CustomPaint(
                  size: Size(outer, outer),
                  painter: _ParticleBurstPainter(
                    progress: particleT,
                    accent: color,
                  ),
                ),
              Transform.scale(
                scale: circleT.clamp(0.0, 1.15),
                child: Opacity(
                  opacity: (v / 0.14).clamp(0.0, 1.0),
                  child: Container(
                    width: size + 18,
                    height: size + 18,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.32),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: CustomPaint(
                        painter: _CheckStrokePainter(
                          progress: checkT,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CheckStrokePainter extends CustomPainter {
  final double progress;
  final Color color;

  const _CheckStrokePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4.5, size.width * 0.085)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final p1 = Offset(size.width * 0.28, size.height * 0.52);
    final p2 = Offset(size.width * 0.44, size.height * 0.67);
    final p3 = Offset(size.width * 0.73, size.height * 0.35);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (progress <= 0.45) {
      final t = progress / 0.45;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      final t = (progress - 0.45) / 0.55;
      path.lineTo(p2.dx, p2.dy);
      path.lineTo(
        p2.dx + (p3.dx - p2.dx) * t,
        p2.dy + (p3.dy - p2.dy) * t,
      );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckStrokePainter old) =>
      old.progress != progress || old.color != color;
}

class _ParticleBurstPainter extends CustomPainter {
  final double progress;
  final Color accent;

  const _ParticleBurstPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.48;
    final minR = size.width * 0.34;
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final colors = [
      accent,
      KP.yellow,
      const Color(0xFFF59E2B),
      KP.cream,
    ];

    for (int i = 0; i < 8; i++) {
      final angle = (math.pi * 2 / 8) * i + 0.25;
      final r = minR + (maxR - minR) * progress * (i.isEven ? 1.0 : 0.85);
      final pos = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: fade * 0.9);
      canvas.drawCircle(pos, i.isEven ? 3.2 : 2.3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticleBurstPainter old) =>
      old.progress != progress || old.accent != accent;
}

/// Kerangka halaman sukses dengan satu `AnimationController` (< 1.5 detik)
/// dan stagger halus untuk ikon, status chip, judul, subteks, ringkasan, dan tombol.
class SuccessPageView extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? statusLabel;
  final Color statusBg;
  final Color statusFg;
  final Color statusDotColor;
  final Color accentColor;
  final Widget? summary;
  final String primaryLabel;
  final VoidCallback onPrimaryTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;

  const SuccessPageView({
    super.key,
    required this.title,
    required this.subtitle,
    this.statusLabel,
    this.statusBg = const Color(0xFFFEF3C7),
    this.statusFg = const Color(0xFF92400E),
    this.statusDotColor = KP.orange,
    this.accentColor = KP.orange,
    this.summary,
    required this.primaryLabel,
    required this.onPrimaryTap,
    this.secondaryLabel,
    this.onSecondaryTap,
  });

  @override
  State<SuccessPageView> createState() => _SuccessPageViewState();
}

class _SuccessPageViewState extends State<SuccessPageView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _hapticFired = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..addListener(_checkHaptic);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _ctrl.value = 1.0;
      } else {
        _ctrl.forward();
      }
    });
  }

  void _checkHaptic() {
    if (!_hapticFired && _ctrl.value >= 0.50) {
      _hapticFired = true;
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_checkHaptic);
    _ctrl.dispose();
    super.dispose();
  }

  Widget _stagger({
    required double begin,
    required double end,
    double slideY = 16,
    required Widget child,
  }) {
    final anim = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(begin, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (_, c) => Opacity(
        opacity: anim.value,
        child: Transform.translate(
          offset: Offset(0, slideY * (1.0 - anim.value)),
          child: c,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final compactH = box.maxHeight < 460;
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                        24, compactH ? 12 : 24, 24, compactH ? 12 : 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            math.max(0, box.maxHeight - (compactH ? 24 : 40)),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SuccessCheckIcon(
                                progress: _ctrl,
                                size: compactH ? 64 : 92,
                                color: widget.accentColor,
                              ),
                              if (widget.statusLabel != null) ...[
                                const SizedBox(height: 10),
                                _stagger(
                                  begin: 0.38,
                                  end: 0.62,
                                  slideY: 10,
                                  child: StatusChip(
                                    label: widget.statusLabel!,
                                    bg: widget.statusBg,
                                    fg: widget.statusFg,
                                    dotColor: widget.statusDotColor,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              _stagger(
                                begin: 0.44,
                                end: 0.68,
                                slideY: 14,
                                child: Text(
                                  widget.title,
                                  textAlign: TextAlign.center,
                                  style: ks(
                                    26,
                                    w: FontWeight.w800,
                                    c: KP.brown,
                                    h: 1.22,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _stagger(
                                begin: 0.52,
                                end: 0.76,
                                slideY: 12,
                                child: Text(
                                  widget.subtitle,
                                  textAlign: TextAlign.center,
                                  style: ks(
                                    13.5,
                                    w: FontWeight.w500,
                                    c: KP.inkSoft,
                                    h: 1.45,
                                  ),
                                ),
                              ),
                              if (widget.summary != null) ...[
                                const SizedBox(height: 22),
                                _stagger(
                                  begin: 0.60,
                                  end: 0.86,
                                  slideY: 16,
                                  child: widget.summary!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            _stagger(
              begin: 0.70,
              end: 1.0,
              slideY: 20,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: widget.onPrimaryTap,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.accentColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            widget.primaryLabel,
                            style: ks(15, w: FontWeight.w700, c: Colors.white),
                          ),
                        ),
                      ),
                      if (widget.secondaryLabel != null &&
                          widget.onSecondaryTap != null) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton(
                            onPressed: widget.onSecondaryTap,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: KP.navy,
                              side: const BorderSide(
                                color: KP.navy,
                                width: 1.4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              widget.secondaryLabel!,
                              style: ks(15, w: FontWeight.w700, c: KP.navy),
                            ),
                          ),
                        ),
                      ],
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

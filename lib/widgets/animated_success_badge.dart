import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP;

/// Lencana centang berhasil yang seragam dan beranimasi (ring draw + check draw + scale).
class AnimatedSuccessBadge extends StatefulWidget {
  final double size;
  final Color color;

  const AnimatedSuccessBadge({
    super.key,
    this.size = 96,
    this.color = KP.orange,
  });

  @override
  State<AnimatedSuccessBadge> createState() => _AnimatedSuccessBadgeState();
}

class _AnimatedSuccessBadgeState extends State<AnimatedSuccessBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _ctrl.value = 1.0;
      } else {
        _ctrl.forward();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outerSize = widget.size + 24;
    return SizedBox(
      width: outerSize,
      height: outerSize,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final ringT = Curves.easeOutCubic.transform(
            (_ctrl.value / 0.55).clamp(0.0, 1.0),
          );
          final fillScale = Curves.easeOutBack.transform(
            ((_ctrl.value - 0.12) / 0.48).clamp(0.0, 1.0),
          );
          final checkT = Curves.easeOutCubic.transform(
            ((_ctrl.value - 0.42) / 0.58).clamp(0.0, 1.0),
          );
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(outerSize, outerSize),
                painter: _RingDrawPainter(
                  progress: ringT,
                  color: widget.color.withValues(alpha: 0.35),
                  strokeWidth: 4,
                ),
              ),
              Transform.scale(
                scale: 0.65 + 0.35 * fillScale,
                child: Opacity(
                  opacity: fillScale.clamp(0.0, 1.0),
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.color,
                        width: 3,
                      ),
                    ),
                    child: CustomPaint(
                      painter: _SuccessCheckPainter(
                        progress: checkT,
                        color: widget.color,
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

class _RingDrawPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  const _RingDrawPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingDrawPainter old) =>
      old.progress != progress || old.color != color;
}

class _SuccessCheckPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _SuccessCheckPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4.5, size.width * 0.08)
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
  bool shouldRepaint(covariant _SuccessCheckPainter old) =>
      old.progress != progress || old.color != color;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../kitchen/kitchen_chrome.dart' show KP, KT;
import '../../widgets/adaptive_layout.dart';
import 'header.dart';
import '../dashboard.dart';
import '../stok/stokpage.dart';
import '../purchase/purchase_page.dart';
import '../terima/terima_page.dart';
import '../opname/opname_page.dart';

/// Bottom navigation Purchasing (disamakan dengan nav Kitchen & Owner).
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const AppBottomNav({
    super.key,
    this.currentIndex = 0,
    this.onTap,
  });

  static const List<KasirNavItem> navItems = [
    (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Beranda'),
    (icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: 'Stok'),
    (icon: Icons.shopping_bag_outlined, activeIcon: Icons.shopping_bag, label: 'Purchase'),
    (icon: Icons.volunteer_activism_outlined, activeIcon: Icons.volunteer_activism, label: 'Terima'),
    (icon: Icons.assignment_outlined, activeIcon: Icons.assignment, label: 'Opname'),
  ];

  static const _items = [
    (Icons.home_outlined, Icons.home, 'Beranda'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Stok'),
    (Icons.shopping_bag_outlined, Icons.shopping_bag, 'Purchase'),
    (Icons.volunteer_activism_outlined, Icons.volunteer_activism, 'Terima'),
    (Icons.assignment_outlined, Icons.assignment, 'Opname'),
  ];

  /// Tab terakhir yang ditampilkan agar lingkaran oranye meluncur dari tab sebelumnya.
  static int _prevIndex = 0;

  static double clearance(BuildContext context) =>
      KasirAdaptive.of(context).useSideRail
          ? 0
          : _rise + _barH + 8 + MediaQuery.of(context).viewPadding.bottom;

  // --- ukuran (px), sama dengan nav Kitchen & Owner ---
  static const double _rise = 34;
  static const double _barH = 66;
  static const double _side = 10;
  static const double _inset = 80.3;
  static const double _cyOff = 2;
  static const double _circleR = 28;

  static void navigateToTab(
    BuildContext context,
    int currentIndex,
    int index, {
    ValueChanged<int>? onTap,
  }) {
    if (index == currentIndex) return;

    if (onTap != null) {
      onTap(index);
      return;
    }

    Widget? page;
    if (index == 0) {
      page = const DashboardPurchasing();
    } else if (index == 1) {
      page = const StokPage();
    } else if (index == 2) {
      page = const PurchasePage();
    } else if (index == 3) {
      page = const TerimaPage();
    } else if (index == 4) {
      page = const OpnamePage();
    }

    if (page == null) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page!,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  void _handleTap(BuildContext context, int index) =>
      navigateToTab(context, currentIndex, index, onTap: onTap);

  @override
  Widget build(BuildContext context) {
    final index = currentIndex;
    final from = _prevIndex;
    _prevIndex = index;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          height: _rise + _barH,
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final span = (w - 2 * _inset) / (_items.length - 1);
              double centerOf(double i) => _inset + span * i;

              return TweenAnimationBuilder<double>(
                tween: Tween<double>(
                  begin: from.toDouble(),
                  end: index.toDouble(),
                ),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (context, pos, _) {
                  final cx = centerOf(pos);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _NotchPainter(
                            cx: cx,
                            rise: _rise,
                            barH: _barH,
                            side: _side,
                          ),
                        ),
                      ),
                      for (var i = 0; i < _items.length; i++)
                        Positioned(
                          left: centerOf(i.toDouble()) - span / 2,
                          width: span,
                          top: _rise,
                          height: _barH,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _handleTap(context, i),
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                Positioned(
                                  top: 13,
                                  child: Opacity(
                                    opacity:
                                        ((pos - i).abs() * 1.3).clamp(0.0, 1.0),
                                    child: Icon(
                                      _items[i].$1,
                                      size: 24,
                                      color: KP.sand.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 9,
                                  child: Text(
                                    _items[i].$3,
                                    style: ks(
                                      KT.caption,
                                      w: i == index
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      c: i == index
                                          ? KP.yellow
                                          : KP.sand.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        left: cx - _circleR,
                        top: _rise + _cyOff - _circleR,
                        width: _circleR * 2,
                        height: _circleR * 2,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              color: KP.orange,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: KP.orange.withValues(alpha: 0.55),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(
                                scale: anim,
                                child: FadeTransition(
                                  opacity: anim,
                                  child: child,
                                ),
                              ),
                              child: Icon(
                                _items[index].$2,
                                key: ValueKey(index),
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NotchPainter extends CustomPainter {
  final double cx;
  final double rise;
  final double barH;
  final double side;

  const _NotchPainter({
    required this.cx,
    required this.rise,
    required this.barH,
    required this.side,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const r = 26.0;
    const circleR = 28.0;
    const gap = 5.0;
    const f = 10.0;
    const cyOff = 2.0;
    const notchR = circleR + gap;

    final left = side;
    final right = size.width - side;
    final top = rise;
    final bottom = rise + barH;
    final cy = top + cyOff;

    final xs = math.sqrt(math.pow(notchR + f, 2) - math.pow(f - cyOff, 2));
    const k = notchR / (notchR + f);
    final t1 = Offset(cx - xs * k, cy + (top + f - cy) * k);
    final t2 = Offset(cx + xs * k, t1.dy);

    const corner = Radius.circular(r);
    final path = Path()
      ..moveTo(left, top + r)
      ..arcToPoint(Offset(left + r, top), radius: corner)
      ..lineTo(cx - xs, top)
      ..arcToPoint(t1, radius: const Radius.circular(f))
      ..arcToPoint(t2, radius: const Radius.circular(notchR), clockwise: false)
      ..arcToPoint(Offset(cx + xs, top), radius: const Radius.circular(f))
      ..lineTo(right - r, top)
      ..arcToPoint(Offset(right, top + r), radius: corner)
      ..lineTo(right, bottom - r)
      ..arcToPoint(Offset(right - r, bottom), radius: corner)
      ..lineTo(left + r, bottom)
      ..arcToPoint(Offset(left, bottom - r), radius: corner)
      ..close();

    canvas.drawShadow(path, KP.navy.withValues(alpha: 0.55), 10, true);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(path, Paint()..color = KP.navy);
  }

  @override
  bool shouldRepaint(_NotchPainter old) =>
      old.cx != cx || old.rise != rise || old.barH != barH || old.side != side;
}

/// Kerangka halaman utama Purchasing yang adaptif (mengikuti pola Kasir & Owner).
class PurchasingPageScaffold extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabTap;
  final Color backgroundColor;
  final Widget? floatingActionButton;
  final Widget body;

  const PurchasingPageScaffold({
    super.key,
    required this.currentIndex,
    required this.body,
    this.onTabTap,
    this.backgroundColor = KP.bg,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    return Scaffold(
      extendBody: !layout.useSideRail,
      backgroundColor: backgroundColor,
      floatingActionButton: floatingActionButton,
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: AdaptiveRoleBody(
              index: currentIndex,
              navItems: AppBottomNav.navItems,
              onNavTap: (i) => AppBottomNav.navigateToTab(
                context,
                currentIndex,
                i,
                onTap: onTabTap,
              ),
              child: body,
            ),
          ),
        ],
      ),
      bottomNavigationBar: adaptiveBottomNav(
        context,
        AppBottomNav(currentIndex: currentIndex, onTap: onTabTap),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../item/item_page.dart';
import '../supplier/daftar_supplier.dart'; 
import '../dashboard.dart';
import '../staff/daftar_staff.dart';
import '../aktivitas/aktivitas_page.dart';
import 'dart:math' as math;
import '../../kitchen/kitchen_chrome.dart' show KP, KT;
import '../../widgets/adaptive_layout.dart';
import 'header.dart';

class OwnerBottomNav extends StatelessWidget {
  final int currentIndex;

  /// Opsional: kalau diisi, dipanggil setelah navigasi bawaan.
  final ValueChanged<int>? onTap;

  const OwnerBottomNav({
    super.key,
    required this.currentIndex,
    this.onTap,
  });

  /// Pindah halaman sesuai tab. Urutan: 0 Beranda, 1 Item, 2 Supplier,
  /// 3 Staff, 4 Aktivitas.
  static void navigateToTab(BuildContext context, int currentIndex, int index) {
    if (index == currentIndex) return;

    final Widget page;
    switch (index) {
      case 0:
        page = const DashboardOwnerPage();
        break;
      case 1:
        page = const ItemPage();
        break;
      case 2:
        page = const DaftarSupplierPage();  
        break;
      case 3:
        page = const DaftarStaffPage();
        break;
      case 4:
        page = const AktivitasPage();
        break;
      default:
        return;
    }

    // pushReplacement + tanpa animasi supaya terasa seperti ganti tab
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  void _navigate(BuildContext context, int index) =>
      navigateToTab(context, currentIndex, index);

  static const List<KasirNavItem> navItems = [
    (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Beranda'),
    (icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded, label: 'Item'),
    (icon: Icons.local_shipping_outlined, activeIcon: Icons.local_shipping, label: 'Supplier'),
    (icon: Icons.people_alt_outlined, activeIcon: Icons.people_alt, label: 'Staff'),
    (icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: 'Aktivitas'),
  ];

  static const _items = [
    (Icons.home_outlined, Icons.home, 'Beranda'),
    (Icons.grid_view_outlined, Icons.grid_view_rounded, 'Item'),
    (Icons.local_shipping_outlined, Icons.local_shipping, 'Supplier'),
    (Icons.people_alt_outlined, Icons.people_alt, 'Staff'),
    (Icons.history_rounded, Icons.history_rounded, 'Aktivitas'),
  ];

  /// Tab terakhir yang ditampilkan. Tiap tab adalah halaman baru (pushReplacement),
  /// jadi posisi lama disimpan di sini supaya lingkaran bisa meluncur dari tab sebelumnya.
  static int _prevIndex = 0;

  /// Tinggi area yang tertutup nav (untuk padding daftar & tombol melayang).
  static double clearance(BuildContext context) =>
      KasirAdaptive.of(context).useSideRail
          ? 0
          : _rise + _barH + 8 + MediaQuery.of(context).viewPadding.bottom;

  // --- ukuran (px), sama dengan nav Kitchen ---
  static const double _rise = 34;
  static const double _barH = 66;
  static const double _side = 10;
  static const double _inset = 80.3;
  static const double _cyOff = 2;
  static const double _circleR = 28;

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
                tween: Tween<double>(begin: from.toDouble(), end: index.toDouble()),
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
                            onTap: () {
                              _navigate(context, i);
                              onTap?.call(i);
                            },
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
                                child:
                                    FadeTransition(opacity: anim, child: child),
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

/// Kerangka halaman utama Owner yang adaptif:
/// - Mobile: identik dengan Scaffold + DashboardHeader + OwnerBottomNav.
/// - Tablet portrait: bottom nav terpusat (maxWidth 560).
/// - Tablet landscape: AdaptiveNavRail di kiri + konten utama di kanan.
class OwnerPageScaffold extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTabTap;
  final Color backgroundColor;
  final Widget? floatingActionButton;
  final Widget body;

  const OwnerPageScaffold({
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
          const DashboardHeader(),
          Expanded(
            child: AdaptiveRoleBody(
              index: currentIndex,
              navItems: OwnerBottomNav.navItems,
              onNavTap: (i) {
                OwnerBottomNav.navigateToTab(context, currentIndex, i);
                onTabTap?.call(i);
              },
              child: body,
            ),
          ),
        ],
      ),
      bottomNavigationBar: adaptiveBottomNav(
        context,
        OwnerBottomNav(currentIndex: currentIndex, onTap: onTabTap),
      ),
    );
  }
}

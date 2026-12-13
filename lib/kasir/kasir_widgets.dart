import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/auth_widgets.dart';
import '../constants/menu_options.dart' show menuIconForCategory;
import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration, kCardShadow;
import 'kasir_model.dart';
import 'kasir_theme.dart';

// ---------------------------------------------------------------------------
// Gambar dari assets/images/ (ada placeholder kalau file belum ditemukan)
// ---------------------------------------------------------------------------

class KImage extends StatelessWidget {
  static const logo = 'logo.png';
  static const profil = 'profil.png';

  final String name;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;
  final IconData? fallbackIcon;

  const KImage(
    this.name, {
    super.key,
    this.width,
    this.height,
    this.radius = 0,
    this.fit = BoxFit.cover,
    this.fallbackIcon,
  });

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: fallbackIcon != null ? const Color(0xFFFFEAD8) : KColors.sand,
        child: Icon(
          fallbackIcon ?? Icons.image_outlined,
          size: (height != null && height! >= 120) ? 44 : 28,
          color: fallbackIcon != null ? KP.brown : KColors.muted,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: trimmed.isEmpty
          ? _placeholder()
          : trimmed.startsWith('http')
          ? Image.network(
              trimmed, // URL foto dari Cloudinary
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => _placeholder(),
            )
          : Image.asset(
              'assets/images/$trimmed',
              width: width,
              height: height,
              fit: fit,
              errorBuilder: (_, __, ___) => _placeholder(),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header & top bar (selaras dengan KitchenHeader & KitchenTopBar)
// ---------------------------------------------------------------------------

class _KasirSurface extends StatelessWidget {
  final Widget child;
  const _KasirSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [KP.yellow, KP.cream, KP.paper],
          stops: [0.0, 0.6, 1.0],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: KP.navy.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Header halaman utama (logo + "SO LALI LALI" + pill role + tombol profil).
class KasirHeader extends StatelessWidget {
  const KasirHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    if (layout.isTablet) {
      return _KasirSurface(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  layout.horizontalPadding,
                  8,
                  layout.horizontalPadding,
                  10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const KImage(
                            KImage.logo,
                            width: 38,
                            height: 38,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'SO LALI LALI',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ks(
                                KT.section,
                                w: FontWeight.w800,
                                c: KP.brown,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Staff Kasir',
                              style: ks(
                                KT.caption,
                                w: FontWeight.w700,
                                c: KP.navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => showProfileLogoutSheet(
                          context,
                          roleLabel: 'Staff Kasir',
                        ),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: KP.navy.withValues(alpha: 0.22),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: KP.navy,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return _KasirSurface(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - t)),
                child: child,
              ),
            ),
            child: Row(
              children: [
                const KImage(
                  KImage.logo,
                  width: 50,
                  height: 50,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SO LALI LALI',
                        style: ks(KT.section + 1, w: FontWeight.w800, c: KP.brown),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Staff Kasir',
                          style: ks(KT.caption + 1, w: FontWeight.w700, c: KP.navy),
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => showProfileLogoutSheet(
                    context,
                    roleLabel: 'Staff Kasir',
                  ),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: KP.navy.withValues(alpha: 0.22),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: KP.navy,
                      size: 26,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top bar halaman dalam (tombol back bulat putih + judul di tengah + aksi opsional).
class KasirTopBar extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool showBack;

  const KasirTopBar({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final compactV = layout.isTablet || layout.isCompactHeight;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: _KasirSurface(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth:
                    layout.isExpanded ? layout.maxContentWidth : double.infinity,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  layout.isTablet ? layout.horizontalPadding : 20,
                  compactV ? 8 : 10,
                  layout.isTablet ? layout.horizontalPadding : 20,
                  compactV ? 10 : 16,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: showBack
                          ? GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap:
                                  onBack ?? () => Navigator.maybePop(context),
                              child: Center(
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: KP.navy.withValues(alpha: 0.22),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: KP.navy,
                                    size: 24,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(KT.section, w: FontWeight.w800, c: KP.brown),
                      ),
                    ),
                    SizedBox(width: 48, child: trailing),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom navigation 3 tab dengan "notch" bergerak (selaras Kitchen & Owner)
// ---------------------------------------------------------------------------

typedef KasirNavItem = ({IconData icon, IconData activeIcon, String label});

class KasirBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const KasirBottomNav({super.key, required this.index, required this.onTap});

  static const List<KasirNavItem> items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Beranda'),
    (icon: Icons.rice_bowl_outlined, activeIcon: Icons.rice_bowl, label: 'Menu'),
    (icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: 'Riwayat'),
  ];

  /// Tinggi area yang tertutup nav (dipakai tombol melayang & padding daftar).
  static double clearance(BuildContext context) =>
      KasirAdaptive.of(context).useSideRail
          ? 0
          : _rise + _barH + 8 + MediaQuery.of(context).padding.bottom;

  // --- ukuran (px), sama dengan nav Kitchen & Owner ---
  static const double _rise = 34;
  static const double _barH = 66;
  static const double _side = 10;
  static const double _inset = 80.3;
  static const double _cyOff = 2;
  static const double _circleR = 28;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SizedBox(
          height: _rise + _barH,
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final span = (w - 2 * _inset) / (items.length - 1);
              double centerOf(double i) => _inset + span * i;

              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: index.toDouble()),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (context, pos, _) {
                  final cx = centerOf(pos);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _KasirNotchPainter(
                            cx: cx,
                            rise: _rise,
                            barH: _barH,
                            side: _side,
                          ),
                        ),
                      ),
                      for (var i = 0; i < items.length; i++)
                        Positioned(
                          left: centerOf(i.toDouble()) - span / 2,
                          width: span,
                          top: _rise,
                          height: _barH,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onTap(i),
                            child: Stack(
                              alignment: Alignment.topCenter,
                              children: [
                                Positioned(
                                  top: 13,
                                  child: Opacity(
                                    opacity: ((pos - i).abs() * 1.3)
                                        .clamp(0.0, 1.0),
                                    child: Icon(
                                      items[i].icon,
                                      size: 24,
                                      color: KP.sand.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 9,
                                  child: Text(
                                    items[i].label,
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
                                items[index].activeIcon,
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

class _KasirNotchPainter extends CustomPainter {
  final double cx;
  final double rise;
  final double barH;
  final double side;

  const _KasirNotchPainter({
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
  bool shouldRepaint(_KasirNotchPainter old) =>
      old.cx != cx || old.rise != rise || old.barH != barH || old.side != side;
}

/// Navigasi rail vertikal untuk tablet landscape (versi vertikal dari bottom bar HP).
/// Tinggi mengikuti isi (pil navy membulat penuh), mendukung jumlah item dinamis (3, 5, dst.).
class AdaptiveNavRail extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<KasirNavItem> items;

  const AdaptiveNavRail({
    super.key,
    required this.index,
    required this.onTap,
    this.items = KasirBottomNav.items,
  });

  static const double width = 80;
  static const double _itemHeight = 72;
  static const double _itemGap = 4;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final slideDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 340);
    final iconDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return SafeArea(
      top: false,
      right: false,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
          child: Container(
            width: width,
            decoration: BoxDecoration(
              color: KP.navy,
              borderRadius: BorderRadius.circular(width / 2),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: KP.navy.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(width / 2),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: index.toDouble()),
                  duration: slideDuration,
                  curve: Curves.easeOutCubic,
                  builder: (context, pos, _) {
                    final totalH = items.length * _itemHeight +
                        (items.length - 1) * _itemGap;
                    final circleTop = pos * (_itemHeight + _itemGap) + 6;

                    return SizedBox(
                      height: totalH,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          Positioned(
                            top: circleTop,
                            left: 0,
                            right: 0,
                            child: IgnorePointer(
                              child: Center(
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: KP.orange,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: KP.orange.withValues(alpha: 0.50),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: iconDuration,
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
                                      items[index].activeIcon,
                                      key: ValueKey(index),
                                      size: 22,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < items.length; i++) ...[
                                if (i > 0) const SizedBox(height: _itemGap),
                                _AdaptiveRailItem(
                                  item: items[i],
                                  selected: i == index,
                                  iconOpacity: ((pos - i).abs() * 1.4)
                                      .clamp(0.0, 1.0),
                                  duration: iconDuration,
                                  height: _itemHeight,
                                  onTap: () => onTap(i),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdaptiveRailItem extends StatelessWidget {
  final KasirNavItem item;
  final bool selected;
  final double iconOpacity;
  final Duration duration;
  final double height;
  final VoidCallback onTap;

  const _AdaptiveRailItem({
    required this.item,
    required this.selected,
    required this.iconOpacity,
    required this.duration,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          focusColor: Colors.white.withValues(alpha: 0.16),
          hoverColor: Colors.white.withValues(alpha: 0.08),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: 48, minHeight: height),
            child: SizedBox(
              width: double.infinity,
              height: height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Opacity(
                        opacity: iconOpacity,
                        child: Icon(
                          item.icon,
                          size: 22,
                          color: KP.sand.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        style: ks(
                          KT.caption,
                          w: selected ? FontWeight.w800 : FontWeight.w500,
                          c: selected ? KP.yellow : KP.cream,
                        ),
                        child: Text(
                          item.label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Komponen kecil
// ---------------------------------------------------------------------------

class KSearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const KSearchField({super.key, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: kCardDecoration(),
      child: TextField(
        onChanged: onChanged,
        style: ks(KT.body, c: KP.ink),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: hint,
          hintStyle: ks(KT.secondary, c: KP.inkSoft),
          prefixIcon: const Icon(Icons.search, color: KP.navy, size: 24),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

class KFilterButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool active;
  const KFilterButton({super.key, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: active ? KP.cream : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: active ? KP.orange : KP.line),
        boxShadow: kCardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Icon(
            Icons.tune_rounded,
            size: 24,
            color: active ? KP.orange : KP.brown,
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final bool tersedia;
  const StatusPill({super.key, required this.tersedia});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 103),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      decoration: BoxDecoration(
        color: tersedia ? KColors.greenBg : KColors.redBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        tersedia ? 'Tersedia' : 'Tidak Tersedia',
        textAlign: TextAlign.center,
        style: ks(
          12,
          w: FontWeight.w700,
          c: tersedia ? KColors.green : KColors.red,
        ),
      ),
    );
  }
}

/// Satu baris menu (dipakai di Daftar Menu & Pilih Menu).
class MenuRow extends StatelessWidget {
  final MenuProduk menu;
  final bool selected;
  final VoidCallback? onTap;
  const MenuRow({
    super.key,
    required this.menu,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tablet = isKasirTablet(context);
    final dim = !menu.tersedia;
    final textColor = dim ? KColors.grey : KP.ink;
    final thumbSize = tablet ? 56.0 : 64.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(tablet ? 0 : 20, 0, tablet ? 0 : 20, 10),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? KP.cream : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? KP.orange : KP.line,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: kCardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Opacity(
                opacity: dim ? 0.40 : 1,
                child: Row(
                children: [
                  KImage(
                    menu.gambar,
                    width: thumbSize,
                    height: thumbSize,
                    radius: 12,
                    fallbackIcon: menuIconForCategory(menu.kategoriKey),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        menu.nama,
                        maxLines: tablet ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: ks(
                          KT.body,
                          w: FontWeight.w700,
                          c: textColor,
                          h: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        menu.kategori,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(
                          KT.caption,
                          w: FontWeight.w500,
                          c: dim ? KColors.grey : KP.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusPill(tersedia: menu.tersedia),
                    const SizedBox(height: 6),
                    Text(
                      rupiah(menu.harga),
                      style: ks(KT.body, w: FontWeight.w800, c: textColor),
                    ),
                  ],
                ),
              ],
            ),
            ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Deretan chip kategori horizontal dengan fade di tepi kanan agar jelas bisa digeser.
class KasirCategoryStrip extends StatelessWidget {
  final List<String> categories;
  final bool Function(String? value) isSelected;
  final ValueChanged<String?> onSelect;
  final EdgeInsetsGeometry padding;

  const KasirCategoryStrip({
    super.key,
    required this.categories,
    required this.isSelected,
    required this.onSelect,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0.0, 0.92, 1.0],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: padding,
          children: [
            _chip('Semua', null),
            for (final k in categories) _chip(k, k),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, String? value) {
    final on = isSelected(value);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: on ? KP.orange : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onSelect(value),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? KP.orange : KP.line),
            ),
            child: Text(
              label,
              style: ks(
                KT.caption + 1,
                w: FontWeight.w700,
                c: on ? Colors.white : KP.brown,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  const QtyButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: KColors.qtyBg,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: size * 0.6, color: KColors.rust),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  final int qty;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final double size;
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onMinus,
    required this.onPlus,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        QtyButton(icon: Icons.remove, onTap: onMinus, size: size),
        SizedBox(
          width: 34,
          child: Text(
            '$qty',
            textAlign: TextAlign.center,
            style: ks(16, c: KColors.navyDark),
          ),
        ),
        QtyButton(icon: Icons.add, onTap: onPlus, size: size),
      ],
    );
  }
}

/// Judul section biru + garis bawah (mis. "Detail Menu", "Detail Pesanan").
class SectionTitle extends StatelessWidget {
  final String text;
  final double size;
  final Color lineColor;
  const SectionTitle(
    this.text, {
    super.key,
    this.size = KT.section,
    this.lineColor = KP.line,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 5,
              height: 18,
              decoration: BoxDecoration(
                color: KP.orange,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ks(size, w: FontWeight.w800, c: KP.navy),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(height: 1.5, color: lineColor),
      ],
    );
  }
}

/// Daftar baris pesanan: "Kopi Latte   2 × Rp25.000   Rp 50.000".
class OrderLines extends StatelessWidget {
  final List<CartItem> items;
  const OrderLines({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var idx = 0; idx < items.length; idx++) ...[
          if (idx > 0) const Divider(height: 1, color: KP.line),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[idx].menu.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ks(
                          KT.secondary,
                          w: FontWeight.w700,
                          c: KP.brown,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${items[idx].qty} × ${rupiah(items[idx].menu.harga, space: false)}',
                        style: ks(KT.caption, c: KP.inkSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  rupiah(items[idx].subtotal),
                  textAlign: TextAlign.right,
                  style: ks(KT.secondary, w: FontWeight.w800, c: KP.ink),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class TotalBar extends StatelessWidget {
  final int jumlahItem;
  final int total;
  const TotalBar({super.key, required this.jumlahItem, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: kCardDecoration(color: KP.cream),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Total ($jumlahItem Item)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ks(KT.secondary, w: FontWeight.w700, c: KP.navy),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                rupiah(total),
                style: ks(24, w: FontWeight.w800, c: KP.brown),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol utama (oranye) atau outline (navy).
class KButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool outlined;

  const KButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = outlined ? KP.navy : Colors.white;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Material(
        color: outlined
            ? Colors.white
            : (enabled ? KP.orange : KColors.amberDisabled),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: outlined
              ? const BorderSide(color: KP.navy, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: fg, size: 22),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ks(KT.body, w: FontWeight.w700, c: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom sheet helpers (selaras dengan Purchasing / Kitchen / Owner)
// ---------------------------------------------------------------------------

Future<T?> showKasirSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    constraints: isKasirTablet(context)
        ? const BoxConstraints(maxWidth: 540)
        : null,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: builder,
  );
}

class KasirSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const KasirSheetHeader({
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
                      color: KP.inkSoft,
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

class KasirFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  const KasirFilterChip({
    super.key,
    required this.label,
    required this.count,
    this.dotColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final dur = Duration(milliseconds: reduce ? 0 : 150);

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: count == 0 && !selected ? 0.5 : 1.0,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFFF4E5) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? KP.orange : KP.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: ks(
                  13,
                  w: selected ? FontWeight.w700 : FontWeight.w500,
                  c: selected ? KP.brown : KP.ink,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? KP.orange.withValues(alpha: 0.16)
                      : KP.cream,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: ks(
                    11,
                    w: FontWeight.w700,
                    c: selected ? KP.brown : KP.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class KasirStickyFilterFooter extends StatelessWidget {
  final bool canReset;
  final int matchCount;
  final bool showShadow;
  final VoidCallback onReset;
  final VoidCallback onApply;
  final String unitLabel;

  const KasirStickyFilterFooter({
    super.key,
    required this.canReset,
    required this.matchCount,
    required this.showShadow,
    required this.onReset,
    required this.onApply,
    this.unitLabel = 'menu',
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final hasResults = matchCount > 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: KP.line)),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ]
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      child: Row(
        children: [
          TextButton(
            onPressed: canReset ? onReset : null,
            style: TextButton.styleFrom(
              minimumSize: const Size(64, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: Text(
              'Reset',
              style: ks(
                14,
                w: FontWeight.w700,
                c: canReset ? KP.navy : KP.inkSoft.withValues(alpha: 0.45),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Material(
              color: hasResults
                  ? KP.orange
                  : KP.line.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: hasResults ? onApply : null,
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 48,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: reduce ? 0 : 150),
                      child: Text(
                        hasResults
                            ? 'Terapkan Filter'
                            : 'Tidak ada $unitLabel yang cocok',
                        key: ValueKey('${hasResults}_$unitLabel'),
                        style: ks(
                          14,
                          w: FontWeight.w700,
                          c: hasResults ? Colors.white : KP.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Custom Date & DateRange Picker (seragam untuk seluruh aplikasi)
// ---------------------------------------------------------------------------

Future<DateTime?> showCustomDateDialog(
  BuildContext context, {
  DateTime? initial,
  DateTime? firstDate,
  DateTime? lastDate,
  String title = 'Pilih Tanggal',
}) async {
  final res = await showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _CustomDateDialog(
      title: title,
      isRange: false,
      initialStart: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
  return res?.start;
}

Future<DateTimeRange?> showCustomDateRangeDialog(
  BuildContext context, {
  DateTimeRange? initial,
  DateTime? firstDate,
  DateTime? lastDate,
  String title = 'Pilih Tanggal',
}) {
  return showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _CustomDateDialog(
      title: title,
      isRange: true,
      initialStart: initial?.start,
      initialEnd: initial?.end,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class _CustomDateDialog extends StatefulWidget {
  final String title;
  final bool isRange;
  final DateTime? initialStart;
  final DateTime? initialEnd;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const _CustomDateDialog({
    required this.title,
    required this.isRange,
    this.initialStart,
    this.initialEnd,
    this.firstDate,
    this.lastDate,
  });

  @override
  State<_CustomDateDialog> createState() => _CustomDateDialogState();
}

class _CustomDateDialogState extends State<_CustomDateDialog> {
  static const _bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static const _hari = ['MIN', 'SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB'];

  late int _year;
  late int _month;
  late DateTime _minDate;
  late DateTime _maxDate;
  DateTime? _start;
  DateTime? _end;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _minDate = DateUtils.dateOnly(widget.firstDate ?? DateTime(now.year - 2));
    _maxDate = DateUtils.dateOnly(widget.lastDate ?? DateTime(now.year + 1));
    final base = widget.initialStart ?? now;
    _year = base.year.clamp(_minDate.year, _maxDate.year);
    _month = base.month;
    if (widget.initialStart != null) {
      _start = DateUtils.dateOnly(widget.initialStart!);
      if (widget.isRange && widget.initialEnd != null) {
        _end = DateUtils.dateOnly(widget.initialEnd!);
      }
    }
  }

  List<int> get _years => [
        for (var y = _minDate.year; y <= _maxDate.year; y++) y,
      ];

  bool _isDisabled(DateTime d) => d.isBefore(_minDate) || d.isAfter(_maxDate);

  List<DateTime> _calendarDays() {
    final first = DateTime(_year, _month, 1);
    final leading = first.weekday % 7;
    final gridStart = first.subtract(Duration(days: leading));
    final daysInMonth = DateUtils.getDaysInMonth(_year, _month);
    final totalCells = ((leading + daysInMonth) <= 35) ? 35 : 42;
    return [
      for (var i = 0; i < totalCells; i++)
        DateTime(gridStart.year, gridStart.month, gridStart.day + i),
    ];
  }

  void _onTapDay(DateTime day) {
    final d = DateUtils.dateOnly(day);
    if (_isDisabled(d)) return;
    setState(() {
      if (!widget.isRange) {
        _start = d;
        _end = null;
      } else if (_start == null || _end != null) {
        _start = d;
        _end = null;
      } else {
        if (d.isBefore(_start!)) {
          _end = _start;
          _start = d;
        } else {
          _end = d;
        }
      }
      _year = d.year.clamp(_minDate.year, _maxDate.year);
      _month = d.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final days = _calendarDays();
    final badgeDay = (_end ?? _start ?? today).day.toString().padLeft(2, '0');
    final canConfirm = _start != null;

    final String summaryText;
    if (!widget.isRange) {
      summaryText = _start == null ? 'Pilih tanggal' : formatTanggal(_start!);
    } else {
      summaryText = _start == null
          ? 'Pilih tanggal mulai & akhir'
          : _end == null
              ? '${formatTanggal(_start!)} — Pilih tanggal akhir'
              : '${formatTanggal(_start!)} — ${formatTanggal(_end!)}';
    }

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isKasirTablet(context) ? 420 : double.infinity,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: ks(22, w: FontWeight.w800, c: KP.ink),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _DateDropdownPill<int>(
                            value: _month,
                            items: [
                              for (var m = 1; m <= 12; m++)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(_bulan[m - 1]),
                                ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _month = v);
                            },
                          ),
                          const SizedBox(width: 8),
                          _DateDropdownPill<int>(
                            value: _year,
                            items: [
                              for (final y in _years)
                                DropdownMenuItem(value: y, child: Text('$y')),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _year = v);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _DateCalendarBadge(dayText: badgeDay),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: KP.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                summaryText,
                textAlign: TextAlign.center,
                style: ks(KT.caption, w: FontWeight.w700, c: KP.brown),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < _hari.length; i++)
                  Expanded(
                    child: Center(
                      child: Text(
                        _hari[i],
                        style: ks(
                          11,
                          w: FontWeight.w700,
                          c: i == 0 ? KP.orange : KP.ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < days.length ~/ 7; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _DateDayCell(
                          day: days[row * 7 + col],
                          inMonth: days[row * 7 + col].month == _month,
                          disabled: _isDisabled(days[row * 7 + col]),
                          isSunday: col == 0,
                          isToday: days[row * 7 + col] == today,
                          start: _start,
                          end: widget.isRange ? _end : null,
                          onTap: () => _onTapDay(days[row * 7 + col]),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(72, 46),
                  ),
                  child: Text(
                    'Batal',
                    style: ks(KT.secondary, w: FontWeight.w700, c: KP.inkSoft),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Material(
                    color: canConfirm
                        ? KP.orange
                        : KP.line.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                    elevation: canConfirm ? 2 : 0,
                    shadowColor: KP.orange.withValues(alpha: 0.4),
                    child: InkWell(
                      onTap: !canConfirm
                          ? null
                          : () => Navigator.pop(
                                context,
                                DateTimeRange(
                                  start: _start!,
                                  end: widget.isRange
                                      ? (_end ?? _start!)
                                      : _start!,
                                ),
                              ),
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        height: 46,
                        child: Center(
                          child: Text(
                            'Konfirmasi',
                            style: ks(
                              KT.secondary,
                              w: FontWeight.w700,
                              c: canConfirm ? Colors.white : KP.inkSoft,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _DateDropdownPill<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _DateDropdownPill({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: KP.bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: KP.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          onChanged: onChanged,
          isDense: true,
          borderRadius: BorderRadius.circular(14),
          dropdownColor: Colors.white,
          icon: const Icon(
            Icons.arrow_drop_down_rounded,
            color: KP.inkSoft,
            size: 20,
          ),
          style: ks(13, w: FontWeight.w600, c: KP.ink),
        ),
      ),
    );
  }
}

class _DateCalendarBadge extends StatelessWidget {
  final String dayText;
  const _DateCalendarBadge({required this.dayText});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 66,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            top: 0,
            left: 14,
            child: Container(
              width: 7,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFFD84315),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 14,
            child: Container(
              width: 7,
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFFD84315),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Container(
            width: 62,
            height: 58,
            decoration: BoxDecoration(
              color: KP.orange,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: KP.orange.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              dayText,
              style: ks(26, w: FontWeight.w800, c: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateDayCell extends StatelessWidget {
  final DateTime day;
  final bool inMonth;
  final bool disabled;
  final bool isSunday;
  final bool isToday;
  final DateTime? start;
  final DateTime? end;
  final VoidCallback onTap;

  const _DateDayCell({
    required this.day,
    required this.inMonth,
    required this.disabled,
    required this.isSunday,
    required this.isToday,
    required this.start,
    required this.end,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isStart = start != null && day == start;
    final isEnd = end != null && day == end;
    final isEndpoint = isStart || isEnd;
    final inRange =
        start != null && end != null && day.isAfter(start!) && day.isBefore(end!);
    final showRangeBg =
        start != null && end != null && start != end && (inRange || isEndpoint);

    Color textColor;
    if (isEndpoint) {
      textColor = Colors.white;
    } else if (disabled || !inMonth) {
      textColor = KP.inkSoft.withValues(alpha: 0.32);
    } else if (isSunday || isToday) {
      textColor = KP.orange;
    } else {
      textColor = KP.ink;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: disabled ? null : onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: showRangeBg ? KP.cream : Colors.transparent,
          borderRadius: isStart && end != null
              ? const BorderRadius.horizontal(left: Radius.circular(12))
              : isEnd && start != null
                  ? const BorderRadius.horizontal(right: Radius.circular(12))
                  : null,
        ),
        alignment: Alignment.center,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isEndpoint ? KP.orange : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                day.day.toString().padLeft(2, '0'),
                style: ks(
                  13,
                  w: (isEndpoint || isToday) ? FontWeight.w700 : FontWeight.w600,
                  c: textColor,
                ),
              ),
              if (isToday && !isEndpoint)
                Container(
                  width: 14,
                  height: 2,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: KP.orange,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Popup hapus item keranjang. Mengembalikan true kalau user menekan "Hapus".
// ---------------------------------------------------------------------------

Future<bool> showHapusDialog(BuildContext context, String namaItem) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isKasirTablet(context) ? 380 : double.infinity,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: KColors.dangerBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: KColors.danger,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text.rich(
              TextSpan(
                style: ks(KT.section, w: FontWeight.w800, c: KP.ink, h: 1.35),
                children: [
                  const TextSpan(text: 'Hapus Item '),
                  TextSpan(
                    text: namaItem,
                    style: const TextStyle(color: KP.orange),
                  ),
                  const TextSpan(text: ' dari Keranjang?'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: KP.navy),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Batal',
                        style: ks(KT.secondary, w: FontWeight.w700, c: KP.navy),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KColors.danger,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Hapus',
                        style: ks(KT.secondary, w: FontWeight.w700, c: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    ),
  );
  return res ?? false;
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/auth_widgets.dart';
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/notification_bell.dart';

// ---------------------------------------------------------------------------
// "Kerangka" tampilan Kitchen: Header, Bottom Nav, dan Top Bar.
//
// Semua gaya kerangka ada di file ini, jadi mengubah tampilan cukup di sini.
// Nama kelas (KitchenHeader, KitchenBottomNav) sama seperti sebelumnya, dan
// kitchen_widgets.dart meng-export file ini, jadi file lain tidak perlu diubah.
//
// Gaya mengikuti splash screen: gradasi putih -> krem, lengkung navy & emas
// di sudut, cahaya kuning lembut, dan teks cokelat tua.
// ---------------------------------------------------------------------------

/// Warna dari style guide (sama dengan yang dipakai di splash).
class KP {
  static const orange = Color(0xFFE59E2C);
  static const yellow = Color(0xFFF3D58D);
  static const sand = Color(0xFFEDDDC6);
  static const navy = Color(0xFF2F4366);
  static const brown = Color(0xFF8B3B08);
  static const cream = Color(0xFFFFF1D2);
  static const paper = Color(0xFFFFFAF0); // latar header/top bar
  static const bg = Color(0xFFFFFBF4); // latar halaman (krem sangat muda)
  static const ink = Color(0xFF2B2A28); // teks utama
  static const inkSoft = Color(0xFF6B645C); // teks sekunder
  static const line = Color(0xFFEFE3D0); // garis/border kartu
}

/// Skala tipografi baku (mengikuti standar mobile: isi >= 14, caption >= 12).
/// Pakai ini di semua halaman supaya ukuran judul dst. selalu sama.
class KT {
  static const double pageTitle = 22; // judul besar / angka utama
  static const double section = 18; // judul seksi / kartu
  static const double body = 16; // nama item, teks utama
  static const double secondary = 14; // teks pendukung, tombol
  static const double caption = 12; // label kecil, pill, jam
}

/// Bayangan kartu yang seragam.
List<BoxShadow> kCardShadow = [
  BoxShadow(
    color: KP.navy.withValues(alpha: 0.07),
    blurRadius: 14,
    offset: const Offset(0, 5),
  ),
];

/// Kartu putih standar (radius 18, border tipis, bayangan lembut).
BoxDecoration kCardDecoration({Color color = Colors.white}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: KP.line),
  boxShadow: kCardShadow,
);

/// Kolom cari seragam untuk semua halaman Kitchen.
class KitchenSearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String>? onChanged;
  const KitchenSearchField({super.key, required this.hint, this.onChanged});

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

/// Tombol filter seragam (navy, ikon putih) untuk semua halaman Kitchen.
class KitchenFilterButton extends StatelessWidget {
  final VoidCallback onTap;
  const KitchenFilterButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => KFilterButton(onTap: onTap);
}

/// Baris "cari + filter" yang dipakai berulang.
class KitchenSearchRow extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;
  const KitchenSearchRow({
    super.key,
    required this.hint,
    required this.onChanged,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Row(
        children: [
          Expanded(child: KitchenSearchField(hint: hint, onChanged: onChanged)),
          const SizedBox(width: 10),
          KitchenFilterButton(onTap: onFilter),
        ],
      ),
    );
  }
}

/// Latar header & top bar: polos, bersih, sudut bawah membulat dan
/// bayangan tipis. Tanpa ornamen supaya konten yang jadi pusat perhatian.
class _FlatSurface extends StatelessWidget {
  final Widget child;
  const _FlatSurface({required this.child});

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

// ---------------------------------------------------------------------------
// Header (ada tombol lonceng)
// ---------------------------------------------------------------------------

class KitchenHeader extends StatelessWidget {
  const KitchenHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final inner = Padding(
      padding: layout.isTablet
          ? EdgeInsets.fromLTRB(
              layout.horizontalPadding, 10, layout.horizontalPadding, 14)
          : const EdgeInsets.fromLTRB(20, 12, 20, 18),
      // Isi header muncul pelan saat halaman dibuka (fade + naik sedikit).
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
                          'Staff Kitchen',
                          style: ks(KT.caption + 1, w: FontWeight.w700, c: KP.navy),
                        ),
                      ),
                    ],
                  ),
                ),
                NotificationBellButton(
                  role: NotificationRole.kitchen,
                  size: 42,
                  backgroundColor: Colors.white,
                  borderColor: Colors.transparent,
                  iconColor: KP.navy,
                  iconSize: 24,
                  boxShadow: [
                    BoxShadow(
                      color: KP.navy.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => showProfileLogoutSheet(
                    context,
                    roleLabel: 'Staff Kitchen',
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
        );

    return _FlatSurface(
      child: SafeArea(
        bottom: false,
        child: layout.isTablet
            ? Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                  child: inner,
                ),
              )
            : inner,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom nav 5 tab dengan "notch" bergerak
//
// Bar navy melengkung. Lekukan (notch) dan lingkaran oranye bergeser mengikuti
// tab yang dipilih. Ikon tab lain memudar saat lingkaran melewatinya.
// Ukuran-ukuran utama ada di konstanta di bawah ini, mudah disetel.
// ---------------------------------------------------------------------------

class KitchenBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const KitchenBottomNav({super.key, required this.index, required this.onTap});

  static const List<KasirNavItem> navItems = [
    (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Beranda'),
    (icon: Icons.rice_bowl_outlined, activeIcon: Icons.rice_bowl, label: 'Menu'),
    (icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: 'Stok'),
    (icon: Icons.delete_outline, activeIcon: Icons.delete, label: 'Waste'),
    (icon: Icons.assignment_outlined, activeIcon: Icons.assignment, label: 'Opname'),
  ];

  static const _items = [
    (Icons.home_outlined, Icons.home, 'Beranda'),
    (Icons.rice_bowl_outlined, Icons.rice_bowl, 'Menu'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Stok'),
    (Icons.delete_outline, Icons.delete, 'Waste'),
    (Icons.assignment_outlined, Icons.assignment, 'Opname'),
  ];

  /// Tinggi area yang tertutup nav (dipakai tombol melayang & padding daftar).
  static double clearance(BuildContext context) =>
      KasirAdaptive.of(context).useSideRail
          ? 0
          : _rise + _barH + 8 + MediaQuery.of(context).padding.bottom;

  // --- ukuran (px) ---
  static const double _rise = 34; // lingkaran menonjol di atas bar
  static const double _barH = 66; // tinggi bar
  static const double _side = 10; // jarak bar ke tepi layar
  static const double _inset = 80.3; // pusat tab pertama/terakhir dari tepi layar
  static const double _cyOff = 2; // pusat lingkaran sedikit di bawah tepi atas bar
  static const double _circleR = 28; // jari-jari lingkaran oranye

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
              final span = (w - 2 * _inset) / (_items.length - 1);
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
                      // bar + lekukan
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

                      // ikon + label tiap tab (juga area sentuh)
                      for (var i = 0; i < _items.length; i++)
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
                                // ikon memudar saat lingkaran mendekat
                                Positioned(
                                  top: 13,
                                  child: Opacity(
                                    opacity: ((pos - i).abs() * 1.3).clamp(0.0, 1.0),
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

                      // lingkaran oranye berisi ikon tab aktif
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
                              transitionBuilder: (child, anim) => ScaleTransition(
                                scale: anim,
                                child: FadeTransition(opacity: anim, child: child),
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

/// Menggambar bar navy dengan lekukan BULAT yang mengikuti lingkaran oranye
/// (celah sama rata di sekelilingnya), sudut lekukan dihaluskan.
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
    const r = 26.0; // lengkung sudut bar
    const circleR = 28.0; // harus sama dengan _circleR di KitchenBottomNav
    const gap = 5.0; // celah antara lingkaran dan lekukan
    const f = 10.0; // kehalusan sudut lekukan
    const cyOff = 2.0; // harus sama dengan _cyOff
    const notchR = circleR + gap;

    final left = side;
    final right = size.width - side;
    final top = rise;
    final bottom = rise + barH;
    final cy = top + cyOff;

    // titik singgung lengkung penghalus dengan tepi atas & lekukan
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
    // border putih tipis mengikuti bentuk bar (termasuk lekukan)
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

// ---------------------------------------------------------------------------
// Top bar halaman dalam (pengganti KasirTopBar khusus Kitchen)
// API sama dengan KasirTopBar: title, trailing, onBack, showBack.
// ---------------------------------------------------------------------------

class KitchenTopBar extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;
  final bool showBack;

  const KitchenTopBar({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    // Sama dengan header (gradasi kuning), judul di tengah.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: _FlatSurface(
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: showBack
                      ? GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onBack ?? () => Navigator.maybePop(context),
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
                            child: const Icon(Icons.arrow_back_rounded,
                                color: KP.navy, size: 24),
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
                SizedBox(width: 44, child: trailing),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

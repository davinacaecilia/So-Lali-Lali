import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../auth/login.dart';
import '../services/auth_service.dart';

/// Splash screen SO LALI-LALI
///
/// Urutan animasi:
/// 1. Ornamen atas dan bawah "membuka" dari tengah ke tepi layar
/// 2. Logo muncul (fade + membesar + naik) dengan cahaya lembut di belakangnya
/// 3. Tagline muncul (fade + naik + huruf merapat)
/// 4. Titik loading berdenyut, logo melayang pelan
/// 5. Pindah ke halaman berikutnya
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// Route tujuan kalau belum login (didaftarkan di main.dart).
  static const String nextRoute = '/login';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Durasi total animasi (ms). Ubah di sini kalau mau lebih cepat/lambat.
  static const int _totalMs = 5200;

  // Bagian ornamen yang tetap terlihat setelah animasi selesai.
  // 0.07 berarti sekitar 7% tinggi layar di bagian atas dan bawah.
  static const double _visibleOrnamentFactor = 0.19;

  // Rasio asli file PNG (1236 x 1602). Jangan stretch ke ukuran layar.
  static const double _ornamentAspectRatio = 1602 / 1236;

  // Warna dari style guide
  static const Color _orange = Color(0xFFE59E2C);
  static const Color _yellow = Color(0xFFF3D58D);
  static const Color _cream = Color(0xFFFFF1D2);
  static const Color _brown = Color(0xFF8B3B08);
  static const Color _navy = Color(0xFF2F4366);

  late final AnimationController _controller; // timeline utama
  late final AnimationController _loop; // efek melayang + titik loading
  late final AnimationController _morph; // transisi single-canvas ke login

  late final Animation<double> _open;
  late final Animation<double> _portraitOpen;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoRise;
  late final Animation<double> _glow;
  late final Animation<double> _textFade;
  late final Animation<double> _textSpacing;

  final GlobalKey _rootKey = GlobalKey();
  final GlobalKey _splashLogoKey = GlobalKey();
  final GlobalKey _targetLogoKey = GlobalKey();

  Rect? _startLogoRect;
  Rect? _endLogoRect;
  bool _started = false;
  bool _assetsReady = false;
  bool _loginReady = false;
  bool _morphing = false;
  bool _morphDone = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _totalMs),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _morph = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );

    CurvedAnimation curve(double begin, double end, Curve c) =>
        CurvedAnimation(parent: _controller, curve: Interval(begin, end, curve: c));

    // 5% - 40% (tablet): ornamen membuka
    _open = curve(0.05, 0.40, Curves.easeInOutCubic);

    // 0% - 36% (HP): satu gerakan kontinu tanpa jeda awal, menyapu dari atas
    // lalu terbelah mulus di tengah persis seperti mekanisme tablet.
    _portraitOpen = curve(0.0, 0.36, const Cubic(0.32, 0.0, 0.20, 1.0));

    // 35% - 65%: logo + cahaya
    _logoFade = curve(0.35, 0.55, Curves.easeOut);
    _logoScale = Tween<double>(begin: 0.7, end: 1.0)
        .animate(curve(0.35, 0.65, Curves.easeOutBack));
    _logoRise = Tween<double>(begin: 24, end: 0)
        .animate(curve(0.35, 0.65, Curves.easeOutCubic));
    _glow = curve(0.35, 0.75, Curves.easeOut);

    // 60% - 90%: tagline
    _textFade = curve(0.60, 0.80, Curves.easeOut);
    _textSpacing = Tween<double>(begin: 3.0, end: 0.3)
        .animate(curve(0.60, 0.90, Curves.easeOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _preloadAndStart();
  }

  Rect? _measureRect(GlobalKey key) {
    final rootBox = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (rootBox == null || box == null || !box.hasSize) return null;
    final topLeft = rootBox.globalToLocal(box.localToGlobal(Offset.zero));
    return topLeft & box.size;
  }

  /// Muat semua gambar dulu supaya animasi tidak patah-patah.
  Future<void> _preloadAndStart() async {
    await Future.wait([
      precacheImage(const AssetImage('assets/images/logo.png'), context),
      precacheImage(const AssetImage('assets/images/ornament-top.png'), context),
      precacheImage(
          const AssetImage('assets/images/ornament-bottom.png'), context),
      precacheImage(
          const AssetImage('assets/images/ornament-top-2.png'), context),
    ]);
    if (!mounted) return;
    setState(() => _assetsReady = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await _controller.forward();
    if (!mounted) return;

    // Sudah login -> langsung ke dashboard sesuai role; belum -> morph ke login.
    await FirebaseAuth.instance.authStateChanges().first; // tunggu sesi dipulihkan
    final route = await AuthService.instance.currentRoute();
    if (!mounted) return;
    if (route != null) {
      debugPrint('SPLASH route=$route');
      Navigator.of(context).pushReplacementNamed(route);
      return;
    }

    setState(() => _loginReady = true);
    await WidgetsBinding.instance.endOfFrame;
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    _loop.stop();

    final startRect = _measureRect(_splashLogoKey);
    final endRect = _measureRect(_targetLogoKey);
    if (startRect != null && endRect != null) {
      setState(() {
        _startLogoRect = startRect;
        _endLogoRect = endRect;
        _morphing = true;
      });
      await _morph.forward();
      if (!mounted) return;
      setState(() => _morphDone = true);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const LoginScreen(animateEntrance: false),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _loop.dispose();
    _morph.dispose();
    super.dispose();
  }

  Widget _loadingDots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final phase = (_loop.value - i * 0.18) % 1.0;
        final o = 0.3 + 0.7 * (0.5 + 0.5 * math.sin(phase * 2 * math.pi));
        return Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _orange.withValues(alpha: o),
          ),
        );
      }),
    );
  }

  /// Sayap mode HP: ornamen atas & bawah dengan rasio asli + perpanjangan navy
  /// di sisi luar. Menggunakan RepaintBoundary + Transform.translate supaya
  /// animasi berjalan mulus di GPU tanpa relayout tiap frame.
  List<Widget> _portraitWings({
    required double width,
    required double height,
    required double imageHeight,
    required double topY,
    required double bottomY,
    required double topOpacity,
    required double bottomOpacity,
  }) {
    const seam = 2.0;
    return [
      // Ornamen atas + perpanjangan navy ke atas (di bawah ornamen bawah)
      Positioned(
        top: -height,
        left: 0,
        right: 0,
        height: height + imageHeight,
        child: Transform.translate(
          offset: Offset(0, topY),
          child: Opacity(
            opacity: topOpacity,
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: height + seam,
                    child: const ColoredBox(color: _navy),
                  ),
                  Positioned(
                    top: height,
                    left: 0,
                    right: 0,
                    height: imageHeight,
                    child: Image.asset(
                      'assets/images/ornament-top.png',
                      width: width,
                      height: imageHeight,
                      fit: BoxFit.fill,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      // Ornamen bawah + perpanjangan navy ke bawah (digambar di atas ornamen atas)
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: imageHeight + height,
        child: Transform.translate(
          offset: Offset(0, bottomY),
          child: Opacity(
            opacity: bottomOpacity,
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: imageHeight,
                    child: Image.asset(
                      'assets/images/ornament-bottom.png',
                      width: width,
                      height: imageHeight,
                      fit: BoxFit.fill,
                    ),
                  ),
                  Positioned(
                    top: imageHeight - seam,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: const ColoredBox(color: _navy),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final height = size.height;
    final isLandscape = width > height;

    // Pastikan tinggi ornamen >= 108% tinggi layar di semua ukuran (mobile & tablet)
    // agar saat awal layar tertutup navy penuh (ujung sayap di luar layar) lalu
    // tersapu mulus membuka dari tengah seperti di tablet.
    final ornamentSpan = isLandscape ? math.min(width, height * 0.95) : width;
    final ornamentHeight =
        math.max(ornamentSpan * _ornamentAspectRatio, height * 1.08);
    final visibleOrnamentHeight = height * _visibleOrnamentFactor;
    final ornamentTravel =
        (ornamentHeight - visibleOrnamentHeight).clamp(0.0, ornamentHeight);
    // ── Mode HP (portrait): satu kurva kontinu persis mekanisme tablet ──
    // Awal: pita emas ornamen bawah tepat di tepi atas layar, sedangkan
    // ornamen atas di tepi bawah (tersembunyi di balik navy ornamen bawah).
    // Keduanya bergerak berlawanan arah dalam SATU kurva mulus sehingga
    // berpapasan tepat di tengah layar pada kecepatan puncak lalu terbelah dua.
    final naturalHeight = width * _ornamentAspectRatio;
    final bottomStartTop = -naturalHeight * 0.22;
    final topStartTop = height - naturalHeight * 0.78;
    final topEndTop = visibleOrnamentHeight - naturalHeight;
    final bottomEndTop = height - visibleOrnamentHeight;
    final logoWidth = math.min(width * 0.72, height * 0.42);
    final glowSize = math.min(width, height * 0.9);

    return Scaffold(
      body: Stack(
        key: _rootKey,
        fit: StackFit.expand,
        children: [
          if (_loginReady)
            IgnorePointer(
              ignoring: !_morphDone,
              child: LoginScreen(
                entranceAnimation: _morph,
                logoKey: _targetLogoKey,
                hideLogo: !_morphDone,
              ),
            ),
          if (!_morphDone)
            IgnorePointer(
              ignoring: _morphing,
              child: AnimatedBuilder(
                animation: Listenable.merge([_controller, _loop, _morph]),
                builder: (context, _) {
                  final bgFade = _morphing
                      ? (1.0 -
                              Curves.easeOut
                                  .transform((_morph.value / 0.38).clamp(0.0, 1.0)))
                          .clamp(0.0, 1.0)
                      : 1.0;
                  final extrasFade = _morphing
                      ? (1.0 -
                              Curves.easeOut
                                  .transform((_morph.value / 0.25).clamp(0.0, 1.0)))
                          .clamp(0.0, 1.0)
                      : 1.0;
                  // Posisi sayap HP: satu kurva kontinu (tanpa jeda/patah di tengah)
                  final pOpen = _portraitOpen.value;
                  final wingTopY = topStartTop + (topEndTop - topStartTop) * pOpen;
                  final wingBottomY =
                      bottomStartTop + (bottomEndTop - bottomStartTop) * pOpen;
                  // Logo melayang pelan setelah muncul
                  final float = _morphing
                      ? 0.0
                      : math.sin(_loop.value * 2 * math.pi) *
                          5 *
                          _logoFade.value;

                  final logoT = const Cubic(0.22, 1.0, 0.36, 1.0)
                      .transform((_morph.value / 0.65).clamp(0.0, 1.0));
                  final flyingRect = (_morphing &&
                          _startLogoRect != null &&
                          _endLogoRect != null)
                      ? Rect.lerp(_startLogoRect, _endLogoRect, logoT)
                      : null;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Background gradient (leaf DecoratedBox, tanpa saveLayer seluruh Stack)
                      Opacity(
                        opacity: bgFade,
                        child: Container(
                          width: double.infinity,
                          height: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.white, _cream],
                              stops: [0.5, 0.917],
                            ),
                          ),
                        ),
                      ),

                      // Cahaya lembut di belakang logo
                      Center(
                        child: Opacity(
                          opacity: (_glow.value * extrasFade).clamp(0.0, 1.0),
                          child: Container(
                            width: glowSize,
                            height: glowSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  _yellow.withValues(alpha: 0.55),
                                  _yellow.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Logo + tagline + titik loading
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Opacity(
                              opacity: _morphing
                                  ? 0.0
                                  : _logoFade.value.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, _logoRise.value + float),
                                child: Transform.scale(
                                  scale: _logoScale.value,
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    key: _splashLogoKey,
                                    width: logoWidth,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Opacity(
                              opacity:
                                  (_textFade.value * extrasFade).clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, 16 * (1 - _textFade.value)),
                                child: Text(
                                  'Supply Organizer, Laporan & Inventory',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: _textSpacing.value,
                                    color: _brown,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            Opacity(
                              opacity:
                                  (_textFade.value * extrasFade).clamp(0.0, 1.0),
                              child: _loadingDots(),
                            ),
                          ],
                        ),
                      ),

                      if (!isLandscape)
                        ..._portraitWings(
                          width: width,
                          height: height,
                          imageHeight: naturalHeight,
                          topY: wingTopY,
                          bottomY: wingBottomY,
                          topOpacity: bgFade,
                          bottomOpacity: extrasFade,
                        ),
                      // Sebelum gambar ornamen siap, tutup layar navy penuh
                      // supaya frame pertama tidak "bolong" putih.
                      if (!isLandscape && !_assetsReady)
                        const Positioned.fill(
                          child: ColoredBox(color: _navy),
                        ),

                      // Penutup navy: memudar cepat saat ornamen mulai terbelah dari tengah
                      if (isLandscape && !_morphing)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: (1 -
                                      Curves.easeOut.transform(
                                          (_open.value * 2.2).clamp(0.0, 1.0)))
                                  .clamp(0.0, 1.0),
                              child: const ColoredBox(color: _navy),
                            ),
                          ),
                        ),

                      // Ornamen atas (opacity langsung di Image, tanpa saveLayer)
                      if (isLandscape)
                      Positioned(
                        top: -ornamentTravel * _open.value,
                        left: 2,
                        right: -2,
                        child: Image.asset(
                          'assets/images/ornament-top.png',
                          width: width,
                          height: ornamentHeight,
                          fit: BoxFit.fill,
                          opacity: AlwaysStoppedAnimation(bgFade),
                        ),
                      ),

                      // Ornamen bawah (opacity langsung di Image, tanpa saveLayer)
                      if (isLandscape)
                      Positioned(
                        bottom: -ornamentTravel * _open.value,
                        left: -2,
                        right: 2,
                        child: Image.asset(
                          'assets/images/ornament-bottom.png',
                          width: width,
                          height: ornamentHeight,
                          fit: BoxFit.fill,
                          opacity: AlwaysStoppedAnimation(extrasFade),
                        ),
                      ),
                      if (flyingRect != null)
                        Positioned.fromRect(
                          rect: flyingRect,
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
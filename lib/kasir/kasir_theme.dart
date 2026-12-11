import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KColors {
  static const brown = Color(0xFF754A13);
  static const brownDark = Color(0xFF4C300D);
  static const ink = Color(0xFF271908);
  static const inkSoft = Color(0xFF514535);
  static const muted = Color(0xFF847563);
  static const grey = Color(0xFF7A6A5E);

  static const navy = Color(0xFF3A5482);
  static const navyDark = Color(0xFF2F4366);
  static const navyLight = Color(0xFF4B5F83);

  static const amber = Color(0xFFE59E2C);
  static const amberDisabled = Color(0xFFEFC78A);
  static const rust = Color(0xFFB5530F);
  static const rustDark = Color(0xFF8E3B0B);

  static const border = Color(0xFFE5CFB1);
  static const divider = Color(0xFFF1E4D0);
  static const cream = Color(0xFFFAF7F0);
  static const creamField = Color(0xFFFFF1E6);
  static const creamCard = Color(0xFFFFF7F0);
  static const peach = Color(0xFFFFE3CA);
  static const sand = Color(0xFFF4EBDB);
  static const iconBg = Color(0xFFFBE3B6);
  static const qtyBg = Color(0xFFFCE2B8);

  static const green = Color(0xFF2E7D32);
  static const greenBg = Color(0xFFDDF1D8);
  static const red = Color(0xFFD4372A);
  static const redBg = Color(0xFFFBDDD8);
  static const danger = Color(0xFFC62828);
  static const dangerBg = Color(0xFFFDE2E0);
}

/// Breakpoint lebar layar adaptif:
/// - Compact: < 600dp (HP)
/// - Medium: 600–1024dp (tablet kecil / portrait)
/// - Expanded: > 1024dp (tablet besar / landscape)
enum KasirSizeClass { compact, medium, expanded }

class KasirAdaptive {
  final double width;
  final double height;
  final KasirSizeClass sizeClass;

  const KasirAdaptive._({
    required this.width,
    required this.height,
    required this.sizeClass,
  });

  factory KasirAdaptive.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final w = size.width;
    final fullShortestSide = math.min(
      w + pad.horizontal,
      size.height + pad.vertical,
    );
    final KasirSizeClass sc;
    // HP memiliki shortestSide <= 450dp; Small_Tablet 7" Android 14/15 terpotong bar sistem hingga ~544-592dp.
    if (fullShortestSide < 520) {
      sc = KasirSizeClass.compact;
    } else if (w <= 1024) {
      sc = KasirSizeClass.medium;
    } else {
      sc = KasirSizeClass.expanded;
    }
    return KasirAdaptive._(width: w, height: size.height, sizeClass: sc);
  }

  bool get isCompact => sizeClass == KasirSizeClass.compact;
  bool get isMedium => sizeClass == KasirSizeClass.medium;
  bool get isExpanded => sizeClass == KasirSizeClass.expanded;
  bool get isTablet => sizeClass != KasirSizeClass.compact;
  bool get isLandscape => width > height;
  bool get useSideRail => isTablet && isLandscape;
  bool get useCenteredBottomNav => isTablet && !isLandscape;
  bool get isCompactHeight => height < 660;

  /// Padding horizontal konsisten per breakpoint (compact tetap 20dp agar HP tidak berubah).
  double get horizontalPadding => switch (sizeClass) {
        KasirSizeClass.compact => 20,
        KasirSizeClass.medium => 24,
        KasirSizeClass.expanded => 32,
      };

  /// Lebar maksimum konten pada layar expanded agar tidak terlalu melebar.
  double get maxContentWidth => 1400;
}

const double kKasirTabletBreakpoint = 600.0;

bool isKasirTablet(BuildContext context) => KasirAdaptive.of(context).isTablet;

/// Shortcut gaya teks (font Plus Jakarta Sans).
TextStyle ks(
  double size, {
  FontWeight w = FontWeight.w400,
  Color c = KColors.ink,
  double? h,
}) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
    );

import 'package:flutter/material.dart';

/// Kumpulan warna global aplikasi SO LALI LALI.
/// Pakai `AppColors.xxx` di semua widget agar warna konsisten.
class AppColors {
  AppColors._();

  // Background
  static const Color background = Color(0xFFFFFBF4); // KP.bg
  static const Color headerBg = Color(0xFFFFFAF0); // KP.paper

  // Brand
  static const Color primary = Color(0xFF2F4366); // KP.navy
  static const Color brown = Color(0xFF8B3B08); // KP.brown
  static const Color brownDark = Color(0xFF2B2A28); // KP.ink
  static const Color iconBrown = Color(0xFF8B3B08); // KP.brown
  static const Color orange = Color(0xFFE59E2C); // KP.orange

  // Text
  static const Color subText = Color(0xFF6B645C); // KP.inkSoft
  static const Color red = Color(0xFFD01F1F);

  // Card & border
  static const Color cardWarnBg = Color(0xFFFFF1D2); // KP.cream
  static const Color cardWarnBorder = Color(0xFFEDDDC6); // KP.sand
  static const Color cardBorder = Color(0xFFEFE3D0); // KP.line
  static const Color divider = Color(0xFFEFE3D0); // KP.line
  static const Color iconTile = Color(0xFFFFF1D2); // KP.cream

  // Bottom nav
  static const Color navActiveBg = Color(0xFFF3E6D0);

  // Status badge
  static const Color diprosesBg = Color(0xFFD5E3FA);
  static const Color diprosesText = Color(0xFF3A5A9B);
  static const Color menungguBg = Color(0xFFFDE5B0);
  static const Color menungguText = Color(0xFFC4861B);
  static const Color disetujuiBg = Color(0xFFD7EFD3);
  static const Color disetujuiText = Color(0xFF3C8D40);
  static const Color ditolakBg = Color(0xFFFBD3D3);
  static const Color ditolakText = Color(0xFFD13B3B);

  // Stok & Filter
  static const Color tilePeach = Color(0xFFFDE8D8);
  static const Color filterItemBg = Color(0xFFFFEBDD);
  static const Color filterItemSelectedBg = Color(0xFFFDE3CD);
  static const Color pillBg = Color(0xFFFBE0C8);
  static const Color sectionTitle = Color(0xFF9C3F0F);
  static const Color sheetHandle = Color(0xFFD9C8B8);

  // Status stok
  static const Color amanChipBg = Color(0xFFE3F4E8);
  static const Color amanChipText = Color(0xFF2E7D4F);
  static const Color menipisChipBg = Color(0xFFFDE9B8);
  static const Color menipisChipText = Color(0xFF8A5A00);
  static const Color habisChipBg = Color(0xFFFDE0E3);
  static const Color habisChipText = Color(0xFFC62828);
}

const String kFont = 'Plus Jakarta Sans';
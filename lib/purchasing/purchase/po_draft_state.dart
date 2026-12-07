import 'package:flutter/material.dart';

import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/purchase_order.dart' show PurchaseOrder;
import 'purchase_widgets.dart' show kPurchaseAccent;

/// Token warna dan gaya khusus alur Buat PO (Material 3 ThemeExtension).
@immutable
class PoFlowTheme extends ThemeExtension<PoFlowTheme> {
  final Color accent;
  final Color accentSoft;
  final Color navy;
  final Color surface;
  final Color background;
  final Color border;
  final Color error;
  final Color warning;

  const PoFlowTheme({
    required this.accent,
    required this.accentSoft,
    required this.navy,
    required this.surface,
    required this.background,
    required this.border,
    required this.error,
    required this.warning,
  });

  static const PoFlowTheme standard = PoFlowTheme(
    accent: kPurchaseAccent,
    accentSoft: Color(0xFFFFF4E5),
    navy: KP.navy,
    surface: Colors.white,
    background: KP.bg,
    border: KP.line,
    error: Color(0xFFC62828),
    warning: Color(0xFFB45309),
  );

  @override
  PoFlowTheme copyWith({
    Color? accent,
    Color? accentSoft,
    Color? navy,
    Color? surface,
    Color? background,
    Color? border,
    Color? error,
    Color? warning,
  }) {
    return PoFlowTheme(
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      navy: navy ?? this.navy,
      surface: surface ?? this.surface,
      background: background ?? this.background,
      border: border ?? this.border,
      error: error ?? this.error,
      warning: warning ?? this.warning,
    );
  }

  @override
  PoFlowTheme lerp(ThemeExtension<PoFlowTheme>? other, double t) {
    if (other is! PoFlowTheme) return this;
    return PoFlowTheme(
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t) ?? accentSoft,
      navy: Color.lerp(navy, other.navy, t) ?? navy,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      background: Color.lerp(background, other.background, t) ?? background,
      border: Color.lerp(border, other.border, t) ?? border,
      error: Color.lerp(error, other.error, t) ?? error,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
    );
  }
}

/// Satu baris item immutable dalam draft Buat PO.
@immutable
class PoDraftItem {
  final String uid;
  final String ingredientId;
  final String name;
  final String unit;
  final double qty;
  final bool sudahPo;
  final String? supplier;
  final bool checked;
  final int price;
  final int? lastPrice;

  const PoDraftItem({
    required this.uid,
    this.ingredientId = '',
    required this.name,
    required this.unit,
    required this.qty,
    this.sudahPo = false,
    this.supplier,
    this.checked = true,
    this.price = 0,
    this.lastPrice,
  });

  int get subtotal => (qty * price).round();

  bool get isSelectable => !sudahPo;

  PoDraftItem copyWith({
    String? supplier,
    bool clearSupplier = false,
    bool? checked,
    double? qty,
    int? price,
    int? lastPrice,
    bool clearLastPrice = false,
  }) {
    return PoDraftItem(
      uid: uid,
      ingredientId: ingredientId,
      name: name,
      unit: unit,
      qty: qty ?? this.qty,
      sudahPo: sudahPo,
      supplier: clearSupplier ? null : (supplier ?? this.supplier),
      checked: checked ?? this.checked,
      price: price ?? this.price,
      lastPrice: clearLastPrice ? null : (lastPrice ?? this.lastPrice),
    );
  }
}

/// Kelompok PO per supplier pada langkah Review.
@immutable
class PoDraftGroup {
  final String supplierId;
  final String supplier;
  final List<PoDraftItem> items;

  const PoDraftGroup({
    required this.supplierId,
    required this.supplier,
    required this.items,
  });

  int get total => items.fold(0, (sum, e) => sum + e.subtotal);
}

/// State immutable seluruh alur Buat PO (Langkah 1, Langkah 2, Sukses).
@immutable
class PoDraftState {
  final bool isFromRequest;
  final String? requestCode;
  final List<PoDraftItem> items;
  final int step; // 0 = Pilih item, 1 = Review, 2 = Sukses
  final bool submitting;
  final bool showValidationErrors;
  final int submittedCount;
  final PurchaseOrder? submittedPo;

  const PoDraftState({
    required this.isFromRequest,
    this.requestCode,
    required this.items,
    this.step = 0,
    this.submitting = false,
    this.showValidationErrors = false,
    this.submittedCount = 0,
    this.submittedPo,
  });

  List<PoDraftItem> get selectableItems =>
      items.where((e) => !e.sudahPo).toList();

  List<PoDraftItem> get selectedItems => items
      .where((e) => !e.sudahPo && (isFromRequest ? e.checked : true))
      .toList();

  PoDraftItem? get firstMissingSupplier {
    for (final item in selectedItems) {
      if (item.supplier == null || item.supplier!.trim().isEmpty) {
        return item;
      }
    }
    return null;
  }

  Map<String, List<PoDraftItem>> get groupedItems {
    final map = <String, List<PoDraftItem>>{};
    for (final item in selectedItems) {
      final sup = item.supplier;
      if (sup == null || sup.trim().isEmpty) continue;
      map.putIfAbsent(sup, () => []).add(item);
    }
    return map;
  }

  Map<String, int> get countPerSupplier => {
        for (final entry in groupedItems.entries) entry.key: entry.value.length,
      };

  bool get isStep1Valid =>
      selectedItems.isNotEmpty &&
      firstMissingSupplier == null &&
      selectedItems.every((e) => e.qty > 0);

  bool get isStep2Valid =>
      selectedItems.isNotEmpty &&
      firstMissingSupplier == null &&
      selectedItems.every((e) => e.qty > 0 && e.price > 0);

  int get grandTotal =>
      selectedItems.fold(0, (sum, item) => sum + item.subtotal);

  PoDraftState copyWith({
    List<PoDraftItem>? items,
    int? step,
    bool? submitting,
    bool? showValidationErrors,
    int? submittedCount,
    PurchaseOrder? submittedPo,
  }) {
    return PoDraftState(
      isFromRequest: isFromRequest,
      requestCode: requestCode,
      items: items ?? this.items,
      step: step ?? this.step,
      submitting: submitting ?? this.submitting,
      showValidationErrors: showValidationErrors ?? this.showValidationErrors,
      submittedCount: submittedCount ?? this.submittedCount,
      submittedPo: submittedPo ?? this.submittedPo,
    );
  }
}

/// Format nominal rupiah dengan pemisah ribuan ("Rp 20.000").
String formatPoRupiah(int v) {
  final s = v.abs().toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return v < 0 ? '-Rp $b' : 'Rp $b';
}

/// Format angka ribuan tanpa awalan "Rp" ("20.000").
String formatRibuan(int v) {
  if (v <= 0) return '';
  final s = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Format qty tanpa ".0" jika bilangan bulat.
String formatPoQty(double q) =>
    q % 1 == 0 ? q.toInt().toString() : q.toString();

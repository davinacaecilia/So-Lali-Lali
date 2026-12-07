import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../kitchen/kitchen_chrome.dart' show KP;
import '../kitchen/kitchen_widgets.dart'
    show FilterChipX, FilterSectionLabel, FilterSheetFrame;
import '../purchasing/purchase/purchase_widgets.dart' show PurchaseStatusColors;
import 'kasir_model.dart';

class MenuFilter {
  final Set<String> kategori; // kosong = semua kategori
  final Set<bool> ketersediaan; // kosong = semua; true = tersedia; false = tidak

  const MenuFilter({
    this.kategori = const {},
    this.ketersediaan = const {},
  });

  bool get aktif => kategori.isNotEmpty || ketersediaan.isNotEmpty;

  int get activeCount => kategori.length + ketersediaan.length;

  MenuFilter copyWith({
    Set<String>? kategori,
    Set<bool>? ketersediaan,
  }) =>
      MenuFilter(
        kategori: kategori ?? this.kategori,
        ketersediaan: ketersediaan ?? this.ketersediaan,
      );

  MenuFilter toggleKategori(String label) {
    final next = Set<String>.from(kategori);
    if (!next.add(label)) next.remove(label);
    return copyWith(kategori: next);
  }

  MenuFilter toggleKetersediaan(bool val, {bool single = false}) {
    final next = Set<bool>.from(ketersediaan);
    if (!next.add(val)) {
      next.remove(val);
    } else if (single) {
      next
        ..clear()
        ..add(val);
    }
    return copyWith(ketersediaan: next);
  }

  bool cocok(MenuProduk m) {
    if (kategori.isNotEmpty && !kategori.contains(m.kategori)) return false;
    if (ketersediaan.isNotEmpty && !ketersediaan.contains(m.tersedia)) {
      return false;
    }
    return true;
  }
}

Future<MenuFilter?> showFilterMenuSheet(
  BuildContext context,
  MenuFilter current, {
  List<MenuProduk>? menus,
  bool ketersediaanTunggal = false,
}) {
  return showModalBottomSheet<MenuFilter>(
    context: context,
    backgroundColor: KP.bg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _FilterSheet(
      initial: current,
      menus: menus,
      ketersediaanTunggal: ketersediaanTunggal,
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  final MenuFilter initial;
  final List<MenuProduk>? menus;
  final bool ketersediaanTunggal;

  const _FilterSheet({
    required this.initial,
    this.menus,
    this.ketersediaanTunggal = false,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late MenuFilter _draft = widget.initial;

  List<MenuProduk> get _allMenus =>
      widget.menus ?? KasirStore.instance.menus;

  List<String> get _kategoriList =>
      ({for (final x in _allMenus) if (x.kategori.trim().isNotEmpty) x.kategori})
          .toList()
        ..sort();

  int _catCount(String? k) {
    return _allMenus.where((m) {
      if (_draft.ketersediaan.isNotEmpty &&
          !_draft.ketersediaan.contains(m.tersedia)) {
        return false;
      }
      if (k != null && m.kategori != k) return false;
      return true;
    }).length;
  }

  int _ketCount(bool? v) {
    return _allMenus.where((m) {
      if (_draft.kategori.isNotEmpty && !_draft.kategori.contains(m.kategori)) {
        return false;
      }
      if (v != null && m.tersedia != v) return false;
      return true;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    const sc = PurchaseStatusColors.standard;
    final matchCount = _allMenus.where(_draft.cocok).length;

    return FilterSheetFrame(
      title: 'Filter menu',
      subtitle: 'Pilih kategori (bisa lebih dari 1) dan ketersediaan',
      canReset: _draft.aktif,
      matchCount: matchCount,
      itemUnitLabel: 'menu',
      onReset: () => setState(() => _draft = const MenuFilter()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Kategori'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: _catCount(null),
                selected: _draft.kategori.isEmpty,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.copyWith(kategori: const {}));
                },
              ),
              for (final k in _kategoriList)
                FilterChipX(
                  label: k,
                  count: _catCount(k),
                  selected: _draft.kategori.contains(k),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft = _draft.toggleKategori(k));
                  },
                ),
            ],
          ),
        ),
        const FilterSectionLabel('Ketersediaan'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: _ketCount(null),
                selected: _draft.ketersediaan.isEmpty,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                      () => _draft = _draft.copyWith(ketersediaan: const {}));
                },
              ),
              FilterChipX(
                label: 'Tersedia',
                count: _ketCount(true),
                dotColor: sc.receivedFg,
                selected: _draft.ketersediaan.contains(true),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.toggleKetersediaan(true,
                      single: widget.ketersediaanTunggal));
                },
              ),
              FilterChipX(
                label: 'Tidak tersedia',
                count: _ketCount(false),
                dotColor: sc.rejectedFg,
                selected: _draft.ketersediaan.contains(false),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.toggleKetersediaan(false,
                      single: widget.ketersediaanTunggal));
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

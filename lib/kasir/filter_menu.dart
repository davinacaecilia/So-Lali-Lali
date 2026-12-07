import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../kitchen/kitchen_widgets.dart' show FilterSectionLabel;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart'
    show KasirFilterChip, KasirSheetHeader, KasirStickyFilterFooter, showKasirSheet;

class MenuFilter {
  final String? kategori; // null = semua kategori
  final Set<bool> ketersediaan; // kosong = semua; true = tersedia; false = tidak
  const MenuFilter({this.kategori, this.ketersediaan = const {}});

  bool get aktif => kategori != null || ketersediaan.isNotEmpty;

  bool cocok(MenuProduk m) {
    if (kategori != null && m.kategori != kategori) return false;
    if (ketersediaan.isNotEmpty && !ketersediaan.contains(m.tersedia)) return false;
    return true;
  }
}

Future<MenuFilter?> showFilterMenuSheet(
  BuildContext context,
  MenuFilter current, {
  List<MenuProduk>? menus,
  bool ketersediaanTunggal = false,
}) {
  return showKasirSheet<MenuFilter>(
    context,
    (_) => _FilterSheet(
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
  late String? _kategori = widget.initial.kategori;
  late final Set<bool> _ket = {...widget.initial.ketersediaan};
  bool _hasScrollShadow = false;

  List<MenuProduk> get _allMenus => widget.menus ?? KasirStore.instance.menus;

  List<String> get _kategoriList =>
      ({
        for (final x in _allMenus)
          if (x.kategori.trim().isNotEmpty) x.kategori,
      }).toList()
        ..sort();

  int _catCount(String? k) {
    return _allMenus.where((m) {
      if (_ket.isNotEmpty && !_ket.contains(m.tersedia)) return false;
      if (k != null && m.kategori != k) return false;
      return true;
    }).length;
  }

  int _ketCount(bool? v) {
    return _allMenus.where((m) {
      if (_kategori != null && m.kategori != _kategori) return false;
      if (v != null && m.tersedia != v) return false;
      return true;
    }).length;
  }

  MenuFilter get _draft => MenuFilter(kategori: _kategori, ketersediaan: {..._ket});

  int get _matchCount => _allMenus.where(_draft.cocok).length;

  void _toggleKet(bool value) {
    HapticFeedback.selectionClick();
    setState(() {
      if (widget.ketersediaanTunggal) {
        final wasOn = _ket.contains(value);
        _ket.clear();
        if (!wasOn) _ket.add(value);
      } else {
        if (!_ket.add(value)) _ket.remove(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KasirSheetHeader(
            title: 'Filter Menu',
            subtitle: 'Pilih kategori dan ketersediaan daftar menu',
          ),
          Flexible(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                final show = n.metrics.pixels < n.metrics.maxScrollExtent - 2;
                if (show != _hasScrollShadow) {
                  setState(() => _hasScrollShadow = show);
                }
                return false;
              },
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 4, bottom: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FilterSectionLabel('Kategori'),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            KasirFilterChip(
                              label: 'Semua Kategori',
                              count: _catCount(null),
                              selected: _kategori == null,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _kategori = null);
                              },
                            ),
                            for (final k in _kategoriList)
                              KasirFilterChip(
                                label: k,
                                count: _catCount(k),
                                selected: _kategori == k,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () => _kategori = _kategori == k ? null : k,
                                  );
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
                            KasirFilterChip(
                              label: 'Semua',
                              count: _ketCount(null),
                              selected: _ket.isEmpty,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _ket.clear());
                              },
                            ),
                            KasirFilterChip(
                              label: 'Tersedia',
                              count: _ketCount(true),
                              dotColor: KColors.green,
                              selected: _ket.contains(true),
                              onTap: () => _toggleKet(true),
                            ),
                            KasirFilterChip(
                              label: 'Tidak Tersedia',
                              count: _ketCount(false),
                              dotColor: KColors.red,
                              selected: _ket.contains(false),
                              onTap: () => _toggleKet(false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          KasirStickyFilterFooter(
            canReset: _draft.aktif,
            matchCount: _matchCount,
            showShadow: _hasScrollShadow,
            unitLabel: 'menu',
            onReset: () => setState(() {
              _kategori = null;
              _ket.clear();
            }),
            onApply: () => Navigator.pop(context, _draft),
          ),
        ],
      ),
    );
  }
}

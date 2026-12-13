import 'package:flutter/material.dart';

import '../constants/menu_options.dart' show menuIconForCategory;
import '../kasir/filter_menu.dart'; // MenuFilter + sheet filter menu (sama dengan Kasir)
import '../kasir/kasir_model.dart' show MenuProduk; // MenuProduk + KasirStore (data menu)
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/adaptive_layout.dart';
import 'informasi_menu.dart';
import 'kitchen_inventory.dart';
import 'kitchen_widgets.dart';

class DaftarMenuKitchenPage extends StatefulWidget {
  const DaftarMenuKitchenPage({super.key});

  @override
  State<DaftarMenuKitchenPage> createState() => _DaftarMenuKitchenPageState();
}

class _DaftarMenuKitchenPageState extends State<DaftarMenuKitchenPage> {
  String _query = '';
  MenuFilter _filter = const MenuFilter();
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final inv = KitchenInventory.instance;
    final layout = KasirAdaptive.of(context);
    return ListenableBuilder(
      listenable: inv,
      builder: (context, _) {
        final menus = inv.menus
            .where((m) => _filter.cocok(m))
            .where((m) => m.nama.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        final categories = ({
          for (final m in inv.menus)
            if (m.kategori.trim().isNotEmpty) m.kategori,
        }).toList()
          ..sort();

        final searchAndChips = Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: KitchenSearchField(
                    hint: 'Cari nama menu',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                const SizedBox(width: 10),
                FilterButtonWithBadge(
                  activeCount: _filter.activeCount,
                  onTap: () async {
                    final res = await showFilterMenuSheet(
                      context,
                      _filter,
                      menus: inv.menus,
                      ketersediaanTunggal: true,
                    );
                    if (res != null) setState(() => _filter = res);
                  },
                ),
              ],
            ),
            if (categories.isNotEmpty) ...[
              const SizedBox(height: 12),
              KasirCategoryStrip(
                categories: categories,
                isSelected: (v) => v == null
                    ? _filter.kategori.isEmpty
                    : _filter.kategori.contains(v),
                onSelect: (v) => setState(
                  () => _filter = _filter.copyWith(
                    kategori: v == null ? const {} : {v},
                  ),
                ),
              ),
            ],
            if (_filter.aktif) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final k in _filter.kategori)
                      RemovableFilterChip(
                        label: k,
                        onRemove: () => setState(
                          () => _filter = _filter.toggleKategori(k),
                        ),
                      ),
                    for (final v in _filter.ketersediaan)
                      RemovableFilterChip(
                        label: v ? 'Tersedia' : 'Tidak tersedia',
                        onRemove: () => setState(
                          () => _filter = _filter.toggleKetersediaan(v),
                        ),
                      ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _filter = const MenuFilter()),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: Text(
                        'Hapus semua',
                        style: ks(12, w: FontWeight.w700, c: KP.navy),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );

        if (layout.isTablet) {
          final clear = KitchenBottomNav.clearance(context);
          return AdaptiveStickyListLayout(
            bottomPadding: 24 + clear,
            scrollToTopBottom: 16 + clear,
            onRefresh: () async {
              inv.muatUlang();
              await Future<void>.delayed(const Duration(milliseconds: 350));
            },
            header: searchAndChips,
            body: inv.error != null && inv.menus.isEmpty
                ? Center(
                    child: Text(inv.error!,
                        textAlign: TextAlign.center,
                        style: ks(KT.secondary, c: KP.inkSoft)),
                  )
                : inv.loading && inv.menus.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : menus.isEmpty
                        ? AppEmptyState(
                            icon: Icons.restaurant_menu_rounded,
                            title: inv.menus.isEmpty
                                ? 'Menu belum tersedia'
                                : 'Menu tidak ditemukan',
                            subtitle: inv.menus.isEmpty
                                ? 'Daftar menu yang tersedia akan tampil di sini.'
                                : 'Coba ubah kata kunci atau filter kategori menu.',
                          )
                        : AdaptiveCardGrid(
                            children: [
                              for (final m in menus)
                                _MenuRow(
                                  menu: m,
                                  tablet: true,
                                  onTap: () => Navigator.push(
                                    context,
                                    slideRoute(
                                        builder: (_) =>
                                            InformasiMenuKitchenPage(menu: m)),
                                  ),
                                ),
                            ],
                          ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: searchAndChips,
            ),
            Expanded(child: _isi(inv, menus)),
          ],
        );
      },
    );
  }

  Widget _isi(
    KitchenInventory inv,
    List<MenuProduk> menus, {
    bool tablet = false,
    String? selectedId,
    ValueChanged<MenuProduk>? onSelect,
  }) {
    if (inv.error != null && inv.menus.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(inv.error!,
                textAlign: TextAlign.center,
                style: ks(KT.secondary, c: KP.inkSoft)),
            TextButton(onPressed: inv.muatUlang, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (inv.loading && inv.menus.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (menus.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Align(
          alignment: Alignment.topCenter,
          child: AppEmptyState(
            icon: Icons.restaurant_menu_rounded,
            title: inv.menus.isEmpty
                ? 'Menu belum tersedia'
                : 'Menu tidak ditemukan',
            subtitle: inv.menus.isEmpty
                ? 'Daftar menu yang tersedia akan tampil di sini.'
                : 'Coba ubah kata kunci atau filter kategori menu.',
          ),
        ),
      );
    }
    return appRefreshIndicator(
      onRefresh: () async {
        inv.muatUlang();
        await Future<void>.delayed(const Duration(milliseconds: 350));
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
            top: 4, bottom: 20 + KitchenBottomNav.clearance(context) + (tablet ? 0 : 90)),
        itemCount: menus.length,
        itemBuilder: (context, i) => _MenuRow(
          menu: menus[i],
          tablet: tablet,
          selected: tablet && selectedId == menus[i].id,
          onTap: () {
            if (tablet && onSelect != null) {
              onSelect(menus[i]);
              return;
            }
            Navigator.push(
              context,
              slideRoute(
                  builder: (_) => InformasiMenuKitchenPage(menu: menus[i])),
            );
          },
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final MenuProduk menu;
  final VoidCallback onTap;
  final bool tablet;
  final bool selected;
  const _MenuRow({
    required this.menu,
    required this.onTap,
    this.tablet = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final dim = !menu.tersedia;
    final textColor = dim ? KColors.grey : KP.ink;
    return Padding(
      padding: tablet
          ? const EdgeInsets.symmetric(vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: selected ? KP.cream : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: selected
                ? BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KP.orange, width: 1.5),
                  )
                : BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KP.line),
                    boxShadow: kCardShadow,
                  ),
            child: Opacity(
              opacity: dim ? 0.40 : 1,
              child: Row(
                children: [
                  KImage(
                    menu.gambar,
                    width: 72,
                    height: 72,
                    radius: 14,
                    fallbackIcon: menuIconForCategory(menu.kategoriKey),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(menu.nama,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ks(KT.body, w: FontWeight.w700, c: textColor, h: 1.25)),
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
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusPill(tersedia: menu.tersedia),
                      const SizedBox(height: 8),
                      Text('${menu.resep.length} bahan',
                          style: ks(KT.secondary, w: FontWeight.w700, c: textColor)),
                    ],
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

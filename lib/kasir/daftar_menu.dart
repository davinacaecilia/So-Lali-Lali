import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../widgets/adaptive_layout.dart' show AppEmptyState;
import 'filter_menu.dart';
import 'informasi_menu.dart';
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

class DaftarMenuPage extends StatefulWidget {
  const DaftarMenuPage({super.key});

  @override
  State<DaftarMenuPage> createState() => _DaftarMenuPageState();
}

class _DaftarMenuPageState extends State<DaftarMenuPage> {
  String _query = '';
  MenuFilter _filter = const MenuFilter();
  String? _selectedId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: KasirStore.instance,
        builder: (context, _) => _body(context),
      );

  Widget _body(BuildContext context) {
    final store = KasirStore.instance;
    final layout = KasirAdaptive.of(context);
    final tablet = layout.isTablet;
    final padH = layout.horizontalPadding;
    final menus = store.menus
        .where((m) => _filter.cocok(m))
        .where((m) => m.nama.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    final MenuProduk? activeMenu = tablet && menus.isNotEmpty
        ? menus.firstWhere(
            (m) => m.id == _selectedId,
            orElse: () => menus.first,
          )
        : null;

    if (!tablet) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: KSearchField(
                    hint: 'Cari nama menu',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                const SizedBox(width: 10),
                KFilterButton(
                  active: _filter.aktif,
                  onTap: () async {
                    final res = await showFilterMenuSheet(context, _filter);
                    if (res != null) setState(() => _filter = res);
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip('Semua', null),
                for (final k in store.kategoriList) _chip(k, k),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: menus.isEmpty
                ? AppEmptyState(
                    icon: store.menus.isEmpty
                        ? Icons.restaurant_menu_rounded
                        : Icons.search_off_rounded,
                    title: store.menus.isEmpty
                        ? 'Menu belum tersedia'
                        : 'Menu tidak ditemukan',
                    subtitle: store.menus.isEmpty
                        ? 'Menu yang ditambahkan Owner akan muncul di sini.'
                        : 'Tidak ada menu yang sesuai dengan pencarian atau filter.',
                  )
                : ListView.builder(
                    padding: EdgeInsets.only(
                      top: 4,
                      bottom: KasirBottomNav.clearance(context) + 12,
                    ),
                    itemCount: menus.length,
                    itemBuilder: (context, i) => MenuRow(
                      menu: menus[i],
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => InformasiMenuPage(menu: menus[i]),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      );
    }

    final listPane = Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(padH, 16, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: KSearchField(
                  hint: 'Cari nama menu',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(width: 10),
              KFilterButton(
                active: _filter.aktif,
                onTap: () async {
                  final res = await showFilterMenuSheet(context, _filter);
                  if (res != null) setState(() => _filter = res);
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: padH, right: 16),
          child: KasirCategoryStrip(
            categories: store.kategoriList,
            padding: const EdgeInsets.only(right: 24),
            isSelected: (v) => v == null
                ? _filter.kategori.isEmpty
                : _filter.kategori.contains(v),
            onSelect: (v) => setState(
              () => _filter = _filter.copyWith(
                kategori: v == null ? const {} : {v},
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: menus.isEmpty
              ? AppEmptyState(
                  icon: store.menus.isEmpty
                      ? Icons.restaurant_menu_rounded
                      : Icons.search_off_rounded,
                  title: store.menus.isEmpty
                      ? 'Menu belum tersedia'
                      : 'Menu tidak ditemukan',
                  subtitle: store.menus.isEmpty
                      ? 'Menu yang ditambahkan Owner akan muncul di sini.'
                      : 'Tidak ada menu yang sesuai dengan pencarian atau filter.',
                )
              : ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    padH,
                    4,
                    16,
                    16 + KasirBottomNav.clearance(context),
                  ),
                  itemCount: menus.length,
                  itemBuilder: (context, i) => MenuRow(
                    menu: menus[i],
                    selected: activeMenu?.id == menus[i].id,
                    onTap: () => setState(() => _selectedId = menus[i].id),
                  ),
                ),
        ),
      ],
    );

    return SafeArea(
      top: false,
      child: Row(
        children: [
          Expanded(flex: 55, child: listPane),
          Expanded(
            flex: 45,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                0,
                16,
                padH,
                16 + KasirBottomNav.clearance(context),
              ),
              child: Container(
                decoration: kCardDecoration(),
                clipBehavior: Clip.antiAlias,
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  child: activeMenu == null
                      ? Center(
                          child: Text(
                            'Pilih menu untuk melihat detail',
                            style: ks(KT.secondary, c: KP.inkSoft),
                          ),
                        )
                      : InformasiMenuBody(
                          key: ValueKey(activeMenu.id),
                          menu: activeMenu,
                          padding: const EdgeInsets.all(20),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String? value) {
    final on = value == null
        ? _filter.kategori.isEmpty
        : _filter.kategori.contains(value);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(
          () => _filter = _filter.copyWith(
            kategori: value == null ? const {} : {value},
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? KP.orange : Colors.white,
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
    );
  }
}

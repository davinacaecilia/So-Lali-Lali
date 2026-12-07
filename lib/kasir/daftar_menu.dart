import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT;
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

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: KasirStore.instance,
        builder: (context, _) => _body(context),
      );

  Widget _body(BuildContext context) {
    final store = KasirStore.instance;
    final menus = store.menus
        .where((m) => _filter.cocok(m))
        .where((m) => m.nama.toLowerCase().contains(_query.toLowerCase()))
        .toList();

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
              ? Center(
                  child: Text(
                    'Menu tidak ditemukan',
                    style: ks(KT.secondary, c: KP.inkSoft),
                  ),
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

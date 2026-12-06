import 'package:flutter/material.dart';

import '../kasir/filter_menu.dart'; // MenuFilter + sheet filter menu (sama dengan Kasir)
import '../kasir/kasir_model.dart' show MenuProduk; // MenuProduk + KasirStore (data menu)
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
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

  @override
  Widget build(BuildContext context) {
    final inv = KitchenInventory.instance;
    return ListenableBuilder(
      listenable: inv,
      builder: (context, _) {
        final menus = inv.menus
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
            ),
            if (_filter.aktif)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Align(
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
              ),
            Expanded(child: _isi(inv, menus)),
          ],
        );
      },
    );
  }

  Widget _isi(KitchenInventory inv, List<MenuProduk> menus) {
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
      return Center(
          child: Text('Menu tidak ditemukan', style: ks(KT.secondary, c: KP.inkSoft)));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 110),
      itemCount: menus.length,
      itemBuilder: (context, i) => _MenuRow(
        menu: menus[i],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => InformasiMenuKitchenPage(menu: menus[i])),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final MenuProduk menu;
  final VoidCallback onTap;
  const _MenuRow({required this.menu, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dim = !menu.tersedia;
    final textColor = dim ? KColors.grey : KP.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: KP.line),
              boxShadow: kCardShadow,
            ),
            child: Row(
              children: [
                Opacity(
                  opacity: dim ? 0.6 : 1,
                  child: KImage(menu.gambar, width: 72, height: 72, radius: 14),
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
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: KP.sand.withOpacity(dim ? 0.5 : 1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(menu.kategori,
                            style: ks(KT.caption, w: FontWeight.w600,
                                c: dim ? KColors.grey : KP.brown)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${menu.resep.length} bahan',
                        style: ks(KT.secondary, w: FontWeight.w700, c: textColor)),
                    const SizedBox(height: 8),
                    StatusPill(tersedia: menu.tersedia),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../constants/menu_options.dart' show menuIconForCategory;
import '../kitchen/kitchen_chrome.dart'
    show KP, KT, kCardDecoration;
import '../kitchen/kitchen_widgets.dart' show NamaQtyRow;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

class InformasiMenuPage extends StatelessWidget {
  final MenuProduk menu;
  const InformasiMenuPage({super.key, required this.menu});

  @override
  Widget build(BuildContext context) {
    final tablet = isKasirTablet(context);
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KasirTopBar(title: 'Informasi Menu'),
          Expanded(
            child: tablet
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: InformasiMenuBody(menu: menu),
                    ),
                  )
                : InformasiMenuBody(menu: menu),
          ),
        ],
      ),
    );
  }
}

/// Konten detail menu (dipakai ulang di halaman penuh & panel detail tablet).
class InformasiMenuBody extends StatelessWidget {
  final MenuProduk menu;
  final EdgeInsetsGeometry padding;

  const InformasiMenuBody({
    super.key,
    required this.menu,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 30),
  });

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final imageHeight = layout.isCompactHeight
        ? 132.0
        : (layout.isTablet ? 156.0 : 176.0);

    return ListView(
      padding: padding,
      children: [
        Container(
          decoration: kCardDecoration(),
          padding: const EdgeInsets.all(6),
          child: KImage(
            menu.gambar,
            height: imageHeight,
            radius: 14,
            fallbackIcon: menuIconForCategory(menu.kategoriKey),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.nama,
                    style: ks(
                      KT.pageTitle,
                      w: FontWeight.w800,
                      c: KP.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'ID: ${menu.kode}',
                    style: ks(KT.caption, c: KP.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            StatusPill(tersedia: menu.tersedia),
          ],
        ),
        const SizedBox(height: 22),
        const SectionTitle('Detail Menu'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          decoration: kCardDecoration(),
          child: Column(
            children: [
              _detailRow('Nama Menu', menu.nama, border: true),
              _detailRow('Kategori Menu', menu.kategori, border: true),
              _detailRow('Harga Jual', rupiah(menu.harga)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionTitle('Rincian Resep'),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: KasirStore.instance,
          builder: (context, _) {
            return Column(
              children: [
                for (final b in menu.resep)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ResepItemRow(
                      nama: b.nama,
                      takaran: b.takaran,
                      kurang: !menu.tersedia &&
                          !KasirStore.instance.isBahanCukup(b),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value, {bool border = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: border ? const Border(bottom: BorderSide(color: KP.line)) : null,
      ),
      child: Row(
        children: [
          Text(
            label,
            style: ks(KT.secondary, w: FontWeight.w600, c: KP.brown),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ks(KT.secondary, w: FontWeight.w700, c: KP.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResepItemRow extends StatelessWidget {
  final String nama;
  final String takaran;
  final bool kurang;

  const _ResepItemRow({
    required this.nama,
    required this.takaran,
    required this.kurang,
  });

  @override
  Widget build(BuildContext context) {
    if (!kurang) return NamaQtyRow(nama: nama, qty: takaran);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF5B7B1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: ks(KT.body, w: FontWeight.w600, c: KP.ink),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Stok tidak cukup',
                    style: ks(11.5, w: FontWeight.w700, c: KColors.red),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            takaran,
            style: ks(KT.body, w: FontWeight.w700, c: KColors.red),
          ),
        ],
      ),
    );
  }
}

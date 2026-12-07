import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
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
          child: KImage(menu.gambar, height: imageHeight, radius: 14),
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
        for (final b in menu.resep)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: NamaQtyRow(nama: b.nama, qty: b.takaran),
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

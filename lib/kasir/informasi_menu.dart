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
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KasirTopBar(title: 'Informasi Menu'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Container(
                  decoration: kCardDecoration(),
                  padding: const EdgeInsets.all(6),
                  child: KImage(menu.gambar, height: 176, radius: 14),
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
                const SizedBox(height: 26),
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
                const SizedBox(height: 26),
                const SectionTitle('Rincian Resep'),
                const SizedBox(height: 12),
                for (final b in menu.resep)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: NamaQtyRow(nama: b.nama, qty: b.takaran),
                  ),
              ],
            ),
          ),
        ],
      ),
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
          const Spacer(),
          Text(value, style: ks(KT.secondary, w: FontWeight.w700, c: KP.ink)),
        ],
      ),
    );
  }
}

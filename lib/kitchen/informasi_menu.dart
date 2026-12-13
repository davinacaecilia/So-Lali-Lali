import 'package:flutter/material.dart';

import '../constants/menu_options.dart' show menuIconForCategory;
import '../kasir/kasir_model.dart';
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/adaptive_layout.dart';
import '../widgets/opname_photo.dart' show showOpnamePhotoPreview;
import 'kitchen_widgets.dart';

class InformasiMenuKitchenPage extends StatelessWidget {
  final MenuProduk menu;
  final bool embedded;
  const InformasiMenuKitchenPage({
    super.key,
    required this.menu,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: const EdgeInsets.fromLTRB(25, 19, 25, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  GestureDetector(
                    onTap: menu.gambar.isNotEmpty
                        ? () => showOpnamePhotoPreview(
                              context,
                              photoUrl: menu.gambar,
                              title: menu.nama,
                            )
                        : null,
                    child: KImage(
                      menu.gambar,
                      height: 168,
                      radius: 8,
                      width: double.infinity,
                      fallbackIcon: menuIconForCategory(menu.kategoriKey),
                    ),
                  ),
                  if (menu.gambar.isNotEmpty)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.zoom_out_map_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(menu.nama, style: ks(24, w: FontWeight.w800)),
                        Text(menu.kategori, style: ks(12, c: KColors.inkSoft)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 103,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: menu.tersedia ? KColors.greenBg : KColors.redBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      menu.tersedia ? 'Tersedia' : 'Tidak Tersedia',
                      textAlign: TextAlign.center,
                      style: ks(13,
                          w: FontWeight.w500,
                          c: menu.tersedia ? KColors.green : KColors.red),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Rincian Resep', size: 20, lineColor: KP.line),
              const SizedBox(height: 14),
              for (final b in menu.resep)
                Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: NamaQtyRow(nama: b.nama, qty: b.takaran),
                ),
            ],
          ),
        ),
      ],
    );

    if (embedded) return content;

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Informasi Menu'),
          Expanded(
            child: AdaptiveCenteredPane(maxWidth: 820, child: content),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes/kasir/daftar_menu.dart';
import 'package:tubes/kasir/dashboard_kasir.dart';
import 'package:tubes/kasir/detail_transaksi.dart';
import 'package:tubes/kasir/informasi_menu.dart';
import 'package:tubes/kasir/kasir_model.dart';
import 'package:tubes/kasir/kasir_theme.dart';
import 'package:tubes/kasir/kasir_widgets.dart';
import 'package:tubes/kasir/konfirmasi.dart';
import 'package:tubes/kasir/pilih_menu.dart';
import 'package:tubes/kasir/riwayat.dart';
import 'package:tubes/kasir/transaksi_berhasil.dart';

void main() {
  const sizes = <(String, Size)>[
    ('HP portrait 360x800', Size(360, 800)),
    ('HP landscape 800x360', Size(800, 360)),
    ('Tablet kecil landscape 1024x600', Size(1024, 600)),
    ('Tablet kecil landscape 1280x800', Size(1280, 800)),
    ('Tablet portrait 800x1280', Size(800, 1280)),
    ('Tablet besar 1920x1200', Size(1920, 1200)),
  ];

  const longMenu = MenuProduk(
    id: 'm-1',
    kode: 'MNU-001-LONG',
    nama: 'Nasi Goreng Spesial Telur Asin Sambal Matah Extra Pedas',
    kategori: 'Makanan Berat Spesial',
    harga: 32000,
    resep: [
      Bahan('Nasi Putih Pulen', '200 gr'),
      Bahan('Telur Asin Matang', '1 butir'),
    ],
  );

  final sampleTrx = Transaksi(
    kode: 'TRX-261207-003-LONG-CODE',
    waktu: DateTime.now(),
    kasir: 'Staff Kasir Utama',
    metodeBayar: 'QRIS',
    namaPembeli: 'Pelanggan Dengan Nama Yang Sangat Panjang Sekali',
    items: [
      CartItem(longMenu, 2),
      CartItem(
        const MenuProduk(
          id: 'm-2',
          nama: 'Es Kopi Susu Gula Aren Large',
          kategori: 'Minuman',
          harga: 22000,
        ),
        1,
      ),
    ],
  );

  Widget wrap(Widget child, Size size, {double textScale = 1.0}) {
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        home: child,
      ),
    );
  }

  Widget shell(Widget body) {
    return Builder(
      builder: (context) {
        final layout = KasirAdaptive.of(context);
        return Scaffold(
          extendBody: !layout.useSideRail,
          body: Column(
            children: [
              const KasirHeader(),
              Expanded(
                child: layout.useSideRail
                    ? Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: layout.maxContentWidth,
                          ),
                          child: Row(
                            children: [
                              AdaptiveNavRail(index: 0, onTap: (_) {}),
                              Expanded(child: body),
                            ],
                          ),
                        ),
                      )
                    : body,
              ),
            ],
          ),
          bottomNavigationBar: layout.useSideRail
              ? null
              : (layout.useCenteredBottomNav
                  ? Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: KasirBottomNav(index: 0, onTap: (_) {}),
                      ),
                    )
                  : KasirBottomNav(index: 0, onTap: (_) {})),
        );
      },
    );
  }

  for (final (label, size) in sizes) {
    testWidgets('No overflow on $label (textScale 1.3x)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final page in [
        shell(const DashboardPage()),
        shell(const DaftarMenuPage()),
        shell(const RiwayatPage()),
        const InformasiMenuPage(menu: longMenu),
        DetailTransaksiPage(trx: sampleTrx),
        const PilihMenuPage(),
        const KonfirmasiPage(),
        TransaksiBerhasilPage(trx: sampleTrx),
      ]) {
        await tester.pumpWidget(wrap(page, size, textScale: 1.3));
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
      }
    });
  }

  testWidgets('AdaptiveNavRail supports 3 and 5 items across active tabs', (
    tester,
  ) async {
    const fiveItems = <KasirNavItem>[
      (icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Beranda'),
      (icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2, label: 'Stok'),
      (icon: Icons.shopping_bag_outlined, activeIcon: Icons.shopping_bag, label: 'Purchase'),
      (icon: Icons.volunteer_activism_outlined, activeIcon: Icons.volunteer_activism, label: 'Terima'),
      (icon: Icons.assignment_outlined, activeIcon: Icons.assignment, label: 'Opname'),
    ];

    for (final size in const [Size(1024, 600), Size(1280, 800), Size(1920, 1200)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      for (final items in [KasirBottomNav.items, fiveItems]) {
        for (var active = 0; active < items.length; active++) {
          await tester.pumpWidget(
            wrap(
              Scaffold(
                body: Row(
                  children: [
                    AdaptiveNavRail(
                      index: active,
                      items: items,
                      onTap: (_) {},
                    ),
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ),
              size,
              textScale: 1.3,
            ),
          );
          await tester.pumpAndSettle();
        }
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

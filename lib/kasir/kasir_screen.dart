import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP;
import 'daftar_menu.dart';
import 'dashboard_kasir.dart';
import 'kasir_model.dart';
import 'kasir_widgets.dart';
import 'riwayat.dart';

/// Kerangka utama Kasir: header + 3 tab (Beranda, Menu, Riwayat) + bottom nav.
class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  final store = KasirStore.instance;

  @override
  void initState() {
    super.initState();
    store.start(); // mulai dengar data Firestore
  }

  @override
  void dispose() {
    store.stop(); // berhenti dengar saat keluar dari halaman kasir
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: store.tab,
      builder: (context, index, _) {
        return Scaffold(
          backgroundColor: KP.bg,
          extendBody: true,
          body: Column(
            children: [
              const KasirHeader(),
              Expanded(
                child: IndexedStack(
                  index: index,
                  children: const [
                    DashboardPage(),
                    DaftarMenuPage(),
                    RiwayatPage(),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: KasirBottomNav(
            index: index,
            onTap: (i) => store.tab.value = i,
          ),
        );
      },
    );
  }
}

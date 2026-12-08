import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP;
import 'daftar_menu.dart';
import 'dashboard_kasir.dart';
import 'kasir_model.dart';
import 'kasir_theme.dart';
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
    final layout = KasirAdaptive.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: store.tab,
      builder: (context, index, _) {
        final content = IndexedStack(
          index: index,
          children: const [
            DashboardPage(),
            DaftarMenuPage(),
            RiwayatPage(),
          ],
        );

        Widget bodyContent;
        if (layout.useSideRail) {
          bodyContent = Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
              child: Row(
                children: [
                  AdaptiveNavRail(
                    index: index,
                    onTap: (i) => store.tab.value = i,
                  ),
                  Expanded(child: content),
                ],
              ),
            ),
          );
        } else if (layout.useCenteredBottomNav) {
          bodyContent = Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
              child: content,
            ),
          );
        } else {
          bodyContent = content;
        }

        Widget? bottomNav;
        if (layout.useSideRail) {
          bottomNav = null;
        } else if (layout.useCenteredBottomNav) {
          bottomNav = Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: KasirBottomNav(
                index: index,
                onTap: (i) => store.tab.value = i,
              ),
            ),
          );
        } else {
          bottomNav = KasirBottomNav(
            index: index,
            onTap: (i) => store.tab.value = i,
          );
        }

        return Scaffold(
          backgroundColor: KP.bg,
          extendBody: !layout.useSideRail,
          body: Column(
            children: [
              const KasirHeader(),
              Expanded(child: bodyContent),
            ],
          ),
          bottomNavigationBar: bottomNav,
        );
      },
    );
  }
}

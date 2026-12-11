import 'package:flutter/material.dart';

import '../widgets/adaptive_layout.dart';
import 'dashboard_kitchen.dart';
import 'daftar_menu.dart';
import 'kitchen_inventory.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';
import 'opname.dart';
import 'stok.dart';
import 'waste.dart';

/// Kerangka utama Kitchen: header + 5 tab + bottom nav.
class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

    @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  @override
  void initState() {
    super.initState();
    KitchenInventory.instance.start(); // data Menu & Stok dari Firestore
  }

  @override
  void dispose() {
    KitchenInventory.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = KitchenStore.instance;
    final layout = KasirAdaptive.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: store.tab,
      builder: (context, index, _) {
        final content = IndexedStack(
          index: index,
          children: const [
            DashboardKitchenPage(),
            DaftarMenuKitchenPage(),
            StokPage(),
            WastePage(),
            OpnamePage(),
          ],
        );

        final bodyContent = AdaptiveRoleBody(
          index: index,
          navItems: KitchenBottomNav.navItems,
          onNavTap: (i) => store.tab.value = i,
          child: content,
        );

        if (layout.isTablet) {
          return Scaffold(
            backgroundColor: KP.bg,
            extendBody: !layout.useSideRail,
            body: Column(
              children: [
                const KitchenHeader(),
                Expanded(child: bodyContent),
              ],
            ),
            bottomNavigationBar: adaptiveBottomNav(
              context,
              KitchenBottomNav(
                index: index,
                onTap: (i) => store.tab.value = i,
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: KP.bg,
          body: Stack(
            children: [
              Column(
                children: [
                  const KitchenHeader(),
                  Expanded(child: content),
                ],
              ),
              // Nav ditumpuk di atas isi (tanpa kotak latar), jadi hanya
              // bar navy + border bentuknya yang terlihat.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: KitchenBottomNav(
                  index: index,
                  onTap: (i) => store.tab.value = i,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

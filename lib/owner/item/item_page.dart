import '../../kitchen/kitchen_chrome.dart' show KP;
import 'package:flutter/material.dart';

import '../partials/bottom_nav.dart';
import '../partials/colors.dart';
import '../../widgets/adaptive_layout.dart';
import 'daftar_bahan.dart';
import 'daftar_menu.dart';
import 'filter_bahan.dart';

/// Halaman Item: header + toggle tab (Bahan / Menu) + bottom nav.
/// Isi tiap tab ada di file masing-masing:
///   - tab Bahan -> daftar_bahan.dart  (DaftarBahan)
///   - tab Menu  -> daftar_menu.dart   (belum dibuat)
class ItemPage extends StatefulWidget {
  /// Sheet filter yang dipakai tab Bahan. Bawaan: filter owner.
  final BahanFilterOpener openFilter;

  const ItemPage({super.key, this.openFilter = showFilterBahanSheet});

  @override
  State<ItemPage> createState() => _ItemPageState();
}

class _ItemPageState extends State<ItemPage> {
  static const _orange = Color(0xFF2F4366); // biru tua (tab aktif)
  static const _peach = Color(0xFFFFF1D2);  // biru muda (latar toggle)

  int _tab = 0; // 0 = Bahan, 1 = Menu
  int _navIndex = 1; // Item
  late final PageController _pageCtrl = PageController(initialPage: _tab);
  final ValueNotifier<VoidCallback?> _bahanFab = ValueNotifier(null);
  final ValueNotifier<VoidCallback?> _menuFab = ValueNotifier(null);

  @override
  void dispose() {
    _pageCtrl.dispose();
    _bahanFab.dispose();
    _menuFab.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_tab == index) return;
    setState(() => _tab = index);
    if (_pageCtrl.hasClients) {
      _pageCtrl.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    return OwnerPageScaffold(
      currentIndex: _navIndex,
      onTabTap: (i) => setState(() => _navIndex = i),
      backgroundColor: KP.bg,
      floatingActionButton: ValueListenableBuilder<VoidCallback?>(
        valueListenable: _tab == 0 ? _bahanFab : _menuFab,
        builder: (_, onTap, __) => onTap == null
            ? const SizedBox.shrink()
            : SizedBox(
                width: 54,
                height: 54,
                child: FloatingActionButton(
                  heroTag: null,
                  onPressed: onTap,
                  backgroundColor: KP.orange,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child:
                      const Icon(Icons.add, color: AppColors.white, size: 26),
                ),
              ),
      ),
      body: Column(
        children: [
          if (!layout.isTablet)
            Padding(
              padding: const EdgeInsets.fromLTRB(25, 23, 25, 12),
              child: _buildTabSwitch(),
            ),
          Expanded(
            child: _buildTabContent(
              tabletTabBar: layout.isTablet ? _buildTabSwitch() : null,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Isi tab ----------
  // PageView + AutomaticKeepAliveClientMixin menjaga stream Firestore kedua tab
  // tetap hidup sehingga animasi geser Bahan <-> Menu mulus tanpa macet/reload.
  Widget _buildTabContent({Widget? tabletTabBar}) {
    final bahanTab = DaftarBahan(
      key: const ValueKey('bahan'),
      openFilter: widget.openFilter,
      fab: _bahanFab,
      tabletTabBar: tabletTabBar,
    );
    final menuTab = DaftarMenu(
      key: const ValueKey('menu'),
      fab: _menuFab,
      tabletTabBar: tabletTabBar,
    );

    if (tabletTabBar != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            ignoring: _tab != 0,
            child: AnimatedOpacity(
              opacity: _tab == 0 ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: bahanTab,
            ),
          ),
          IgnorePointer(
            ignoring: _tab != 1,
            child: AnimatedOpacity(
              opacity: _tab == 1 ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: menuTab,
            ),
          ),
        ],
      );
    }

    return PageView(
      controller: _pageCtrl,
      onPageChanged: (i) => setState(() => _tab = i),
      children: [bahanTab, menuTab],
    );
  }

  // ---------- Toggle Bahan / Menu ----------
  Widget _buildTabSwitch() {
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _peach,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          // Pil yang bergeser
          AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: _tab == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: _orange,
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
          Row(children: [_tabItem('Bahan', 0), _tabItem('Menu', 1)]),
        ],
      ),
    );
  }

  Widget _tabItem(String label, int index) {
    final selected = _tab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _selectTab(index),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: ks(
              14,
              w: selected ? FontWeight.w700 : FontWeight.w600,
              c: selected ? Colors.white : KP.ink,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

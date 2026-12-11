import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, KitchenSearchRow, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks;
import 'package:flutter/material.dart';

import '../partials/bottom_nav.dart';
import '../partials/colors.dart';
import '../partials/header.dart';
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
  final ValueNotifier<VoidCallback?> _fab = ValueNotifier(null);

  @override
  void dispose() {
    _fab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const DashboardHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 23, 25, 12),
            child: _buildTabSwitch(),
          ),
          Expanded(child: _buildTabContent()),
        ],
      ),
      floatingActionButton: ValueListenableBuilder<VoidCallback?>(
        valueListenable: _fab,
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
      bottomNavigationBar: OwnerBottomNav(
        currentIndex: _navIndex,
        onTap: (i) => setState(() => _navIndex = i),
      ),
    );
  }

  // ---------- Isi tab ----------
  // Widget tab dibuat ulang tiap berpindah tab, jadi pencarian & filter
  // otomatis kembali ke awal (sama seperti perilaku sebelumnya).
  Widget _buildTabContent() {
    final isBahan = _tab == 0;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      // Penting: isi tab harus memenuhi ruang & menempel di atas
      // (bawaan AnimatedSwitcher menaruhnya di tengah).
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, anim) {
        // Tab baru masuk dari arah geser (Bahan <- kiri, Menu <- kanan).
        final fromRight = child.key == const ValueKey('menu');
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(fromRight ? 0.12 : -0.12, 0),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        );
      },
      child: isBahan
          ? DaftarBahan(
              key: const ValueKey('bahan'),
              openFilter: widget.openFilter,
              fab: _fab,
            )
          : DaftarMenu(key: const ValueKey('menu'), fab: _fab),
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
        onTap: () => setState(() => _tab = index),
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

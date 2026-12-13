import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../widgets/app_toast.dart';
import 'filter_menu.dart';
import '../constants/menu_options.dart' show menuIconForCategory;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';
import 'keranjang.dart';

/// Tambah Transaksi → Pilih Menu.
class PilihMenuPage extends StatefulWidget {
  const PilihMenuPage({super.key});

  @override
  State<PilihMenuPage> createState() => _PilihMenuPageState();
}

class _PilihMenuPageState extends State<PilihMenuPage> {
  final _store = KasirStore.instance;
  String _query = '';
  MenuFilter _filter = const MenuFilter();
  MenuProduk? _selected;
  int _qty = 1;

  void _openKeranjang() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const KeranjangPage()));
  }

  void _tambah() {
    final m = _selected!;
    _store.addToCart(m, _qty);
    showSuccessToast(
      ScaffoldMessenger.of(context),
      '$_qty × ${m.nama} ditambahkan ke keranjang',
      duration: const Duration(seconds: 1),
    );
    setState(() {
      _selected = null;
      _qty = 1;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _store,
        builder: (context, _) => _body(context),
      );

  Widget _body(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final tablet = layout.isTablet;
    final padH = layout.horizontalPadding;
    final menus = _store.menus
        .where((m) => _filter.cocok(m))
        .where((m) => m.nama.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    if (tablet) {
      final cols = layout.width >= 1150 ? 4 : (layout.width >= 760 ? 3 : 2);
      return Scaffold(
        backgroundColor: KP.bg,
        body: Column(
          children: [
            const KasirTopBar(title: 'Pilih Menu'),
            Expanded(
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 58,
                          child: Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(padH, 16, 16, 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: KSearchField(
                                        hint: 'Cari nama menu',
                                        onChanged: (v) =>
                                            setState(() => _query = v),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    KFilterButton(
                                      active: _filter.aktif,
                                      onTap: () async {
                                        final res = await showFilterMenuSheet(
                                          context,
                                          _filter,
                                        );
                                        if (res != null) {
                                          setState(() => _filter = res);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.only(left: padH, right: 16),
                                child: KasirCategoryStrip(
                                  categories: _store.kategoriList,
                                  padding: const EdgeInsets.only(right: 24),
                                  isSelected: (v) => v == null
                                      ? _filter.kategori.isEmpty
                                      : _filter.kategori.contains(v),
                                  onSelect: (v) => setState(
                                    () => _filter = _filter.copyWith(
                                      kategori: v == null ? const {} : {v},
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: menus.isEmpty
                                    ? Center(
                                        child: Text(
                                          'Menu tidak ditemukan',
                                          style: ks(KT.secondary, c: KP.inkSoft),
                                        ),
                                      )
                                    : GridView.builder(
                                        padding: EdgeInsets.fromLTRB(
                                          padH,
                                          4,
                                          16,
                                          20,
                                        ),
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: cols,
                                          mainAxisSpacing: 10,
                                          crossAxisSpacing: 10,
                                          mainAxisExtent: 176,
                                        ),
                                        itemCount: menus.length,
                                        itemBuilder: (context, i) {
                                          final m = menus[i];
                                          final inCart = _store.cart
                                              .where((c) => c.menu.id == m.id)
                                              .fold<int>(0, (s, c) => s + c.qty);
                                          return _PosMenuCard(
                                            menu: m,
                                            inCartQty: inCart,
                                            onTap: m.tersedia
                                                ? () => _store.addToCart(m, 1)
                                                : null,
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 42,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(0, 16, padH, 16),
                            child: Container(
                              decoration: kCardDecoration(),
                              clipBehavior: Clip.antiAlias,
                              child: const KeranjangPanel(embedded: true),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          ListenableBuilder(
            listenable: _store,
            builder: (context, _) => KasirTopBar(
              title: 'Pilih Menu',
              trailing: GestureDetector(
                onTap: _openKeranjang,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: KP.navy.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.shopping_cart_outlined,
                        size: 22,
                        color: KP.navy,
                      ),
                      if (_store.cart.isNotEmpty)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: KP.orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: KSearchField(
                    hint: 'Cari nama menu',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                const SizedBox(width: 10),
                KFilterButton(
                  active: _filter.aktif,
                  onTap: () async {
                    final res = await showFilterMenuSheet(context, _filter);
                    if (res != null) setState(() => _filter = res);
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip('Semua', null),
                for (final k in _store.kategoriList) _chip(k, k),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: menus.isEmpty
                ? Center(
                    child: Text(
                      'Menu tidak ditemukan',
                      style: ks(KT.secondary, c: KP.inkSoft),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: menus.length,
                    itemBuilder: (context, i) {
                      final m = menus[i];
                      return MenuRow(
                        menu: m,
                        selected: _selected?.id == m.id,
                        onTap: m.tersedia
                            ? () => setState(() {
                                  _selected = _selected?.id == m.id ? null : m;
                                  _qty = 1;
                                })
                            : null,
                      );
                    },
                  ),
          ),
          if (_selected != null) _bottomPanel(_selected!),
        ],
      ),
    );
  }

  Widget _chip(String label, String? value) {
    final on = value == null
        ? _filter.kategori.isEmpty
        : _filter.kategori.contains(value);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(
          () => _filter = _filter.copyWith(
            kategori: value == null ? const {} : {value},
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? KP.orange : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: on ? KP.orange : KP.line),
          ),
          child: Text(
            label,
            style: ks(
              KT.caption + 1,
              w: FontWeight.w700,
              c: on ? Colors.white : KP.brown,
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomPanel(MenuProduk m) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: KP.navy.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            decoration: const BoxDecoration(
              color: KP.cream,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(bottom: BorderSide(color: KP.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.nama,
                        style: ks(KT.body, w: FontWeight.w700, c: KP.brown),
                      ),
                      Text(
                        rupiah(m.harga),
                        style: ks(KT.secondary, w: FontWeight.w600, c: KP.inkSoft),
                      ),
                    ],
                  ),
                ),
                QtyStepper(
                  qty: _qty,
                  size: 30,
                  onMinus: () => setState(() => _qty = _qty > 1 ? _qty - 1 : 1),
                  onPlus: () => setState(() => _qty++),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: KButton(
                  label: 'Tambahkan ke Keranjang',
                  icon: Icons.shopping_cart_outlined,
                  onPressed: _tambah,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PosMenuCard extends StatelessWidget {
  final MenuProduk menu;
  final int inCartQty;
  final VoidCallback? onTap;

  const _PosMenuCard({
    required this.menu,
    required this.inCartQty,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dim = !menu.tersedia;
    return Container(
      decoration: BoxDecoration(
        color: inCartQty > 0 ? KP.cream : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: inCartQty > 0 ? KP.orange : KP.line,
          width: inCartQty > 0 ? 1.5 : 1,
        ),
        boxShadow: kCardDecoration().boxShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Opacity(
              opacity: dim ? 0.40 : 1,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    KImage(
                      menu.gambar,
                      width: double.infinity,
                      height: 76,
                      radius: 10,
                      fallbackIcon: menuIconForCategory(menu.kategoriKey),
                    ),
                  if (inCartQty > 0)
                    Positioned(
                      right: 5,
                      top: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: KP.orange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${inCartQty}x',
                          style: ks(
                            KT.caption - 1,
                            w: FontWeight.w800,
                            c: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (dim)
                    Positioned(
                      left: 5,
                      top: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: KColors.redBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Habis',
                          style: ks(
                            KT.caption - 1,
                            w: FontWeight.w700,
                            c: KColors.red,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                menu.nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ks(
                  KT.caption + 1,
                  w: FontWeight.w700,
                  c: dim ? KColors.grey : KP.ink,
                  h: 1.2,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rupiah(menu.harga),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(
                        KT.caption + 1,
                        w: FontWeight.w800,
                        c: dim ? KColors.grey : KP.brown,
                      ),
                    ),
                  ),
                  if (!dim)
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: KP.orange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                ],
              ),
            ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

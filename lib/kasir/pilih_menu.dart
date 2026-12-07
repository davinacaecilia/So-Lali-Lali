import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT;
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
  String? _kategori; // null = Semua
  MenuProduk? _selected;
  int _qty = 1;

  void _openKeranjang() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const KeranjangPage()));
  }

  void _tambah() {
    final m = _selected!;
    _store.addToCart(m, _qty);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 1),
        content: Text('$_qty × ${m.nama} ditambahkan ke keranjang'),
      ));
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
    final menus = _store.menus
        .where((m) => _kategori == null || m.kategori == _kategori)
        .where((m) => m.nama.toLowerCase().contains(_query.toLowerCase()))
        .toList();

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
            child: KSearchField(
              hint: 'Cari nama menu',
              onChanged: (v) => setState(() => _query = v),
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
    final on = _kategori == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _kategori = value),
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

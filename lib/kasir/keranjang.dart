import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import 'konfirmasi.dart';
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

/// Keranjang Pesanan. Geser item ke kiri untuk menghapus.
class KeranjangPage extends StatelessWidget {
  const KeranjangPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = KasirStore.instance;
    return Scaffold(
      backgroundColor: KP.bg,
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final cart = store.cart;
          return Column(
            children: [
              const KasirTopBar(title: 'Keranjang Pesanan'),
              Expanded(
                child: cart.isEmpty
                    ? Center(
                        child: Text(
                          'Keranjang masih kosong',
                          style: ks(KT.secondary, c: KP.inkSoft),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(0, 16, 0, 16),
                        itemCount: cart.length,
                        itemBuilder: (context, i) => _CartRow(item: cart[i]),
                      ),
              ),
              TotalBar(jumlahItem: store.cartCount, total: store.cartTotal),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        KButton(
                          label: 'Checkout Pesanan',
                          onPressed: cart.isEmpty
                              ? null
                              : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const KonfirmasiPage(),
                                    ),
                                  ),
                        ),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: KP.navy,
                          ),
                          label: Text(
                            'Tambah Menu',
                            style: ks(
                              KT.secondary,
                              w: FontWeight.w700,
                              c: KP.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  final CartItem item;
  const _CartRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final store = KasirStore.instance;
    final menu = item.menu;

    Future<void> hapus() async {
      if (await showHapusDialog(context, menu.nama)) {
        store.removeFromCart(item);
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Dismissible(
          key: ObjectKey(item),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => showHapusDialog(context, menu.nama),
          onDismissed: (_) => store.removeFromCart(item),
          background: Container(
            color: KColors.danger,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white,
                  size: 26,
                ),
                const SizedBox(height: 2),
                Text(
                  'Hapus',
                  style: ks(KT.caption, w: FontWeight.w700, c: Colors.white),
                ),
              ],
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: kCardDecoration(),
            child: Row(
              children: [
                KImage(menu.gambar, width: 64, height: 64, radius: 12),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        menu.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ks(
                          KT.body,
                          w: FontWeight.w700,
                          c: KP.ink,
                          h: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        rupiah(menu.harga),
                        style: ks(KT.caption, c: KP.inkSoft),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      rupiah(item.subtotal),
                      style: ks(KT.body, w: FontWeight.w800, c: KP.brown),
                    ),
                    const SizedBox(height: 6),
                    QtyStepper(
                      qty: item.qty,
                      size: 26,
                      onMinus: () {
                        if (item.qty > 1) {
                          store.setQty(item, item.qty - 1);
                        } else {
                          hapus();
                        }
                      },
                      onPlus: () => store.setQty(item, item.qty + 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

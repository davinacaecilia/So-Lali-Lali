import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT;
import 'konfirmasi.dart';
import '../constants/menu_options.dart' show menuIconForCategory;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

/// Keranjang Pesanan. Geser item ke kiri untuk menghapus.
class KeranjangPage extends StatelessWidget {
  const KeranjangPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tablet = isKasirTablet(context);
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KasirTopBar(title: 'Keranjang Pesanan'),
          Expanded(
            child: tablet
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: const KeranjangPanel(embedded: false),
                    ),
                  )
                : const KeranjangPanel(embedded: false),
          ),
        ],
      ),
    );
  }
}

/// Panel keranjang (dipakai penuh di KeranjangPage & sebagai panel kanan POS tablet).
class KeranjangPanel extends StatelessWidget {
  final bool embedded;
  const KeranjangPanel({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final store = KasirStore.instance;
    final compactH = KasirAdaptive.of(context).isCompactHeight;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final cart = store.cart;
        return Column(
          children: [
            if (embedded)
              Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  compactH ? 10 : 16,
                  20,
                  compactH ? 10 : 14,
                ),
                decoration: const BoxDecoration(
                  color: KP.cream,
                  border: Border(bottom: BorderSide(color: KP.line)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      color: KP.brown,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Keranjang Pesanan',
                        style: ks(KT.section, w: FontWeight.w800, c: KP.navy),
                      ),
                    ),
                    if (cart.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: KP.orange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${store.cartCount} Item',
                          style: ks(
                            KT.caption,
                            w: FontWeight.w700,
                            c: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: cart.isEmpty
                  ? Center(
                      child: Text(
                        'Keranjang masih kosong',
                        style: ks(KT.secondary, c: KP.inkSoft),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.fromLTRB(
                        0,
                        embedded ? 10 : 16,
                        0,
                        embedded ? 10 : 16,
                      ),
                      itemCount: cart.length,
                      itemBuilder: (context, i) => _CartRow(
                        item: cart[i],
                        compact: embedded,
                      ),
                    ),
            ),
            TotalBar(jumlahItem: store.cartCount, total: store.cartTotal),
            Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(20, compactH ? 10 : 16, 20, 0),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: compactH ? 10 : (embedded ? 16 : 10),
                  ),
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
                      if (!embedded) ...[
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
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CartRow extends StatelessWidget {
  final CartItem item;
  final bool compact;
  const _CartRow({required this.item, this.compact = false});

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
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 20),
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
          padding: EdgeInsets.symmetric(vertical: compact ? 10 : 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: KP.line)),
          ),
          child: Row(
              children: [
                KImage(
                  menu.gambar,
                  width: compact ? 48 : 64,
                  height: compact ? 48 : 64,
                  radius: compact ? 10 : 12,
                  fallbackIcon: menuIconForCategory(menu.kategoriKey),
                ),
                SizedBox(width: compact ? 10 : 14),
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
      );
  }
}

import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../widgets/success_view_widgets.dart';
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'pilih_menu.dart';

class TransaksiBerhasilPage extends StatelessWidget {
  final Transaksi trx;
  const TransaksiBerhasilPage({super.key, required this.trx});

  @override
  Widget build(BuildContext context) {
    final rawName = trx.namaPembeli ?? KasirStore.instance.customerNameFor(trx.kode);
    final customerName = (rawName == null || rawName.isEmpty) ? null : rawName;

    final receiptCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: kCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: KP.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: KP.brown,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trx.kode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(
                        KT.section,
                        w: FontWeight.w800,
                        c: KP.navy,
                      ),
                    ),
                    Text(
                      formatWaktu(trx.waktu),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(KT.caption, c: KP.inkSoft),
                    ),
                    if (customerName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'a.n. $customerName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(
                          KT.caption,
                          w: FontWeight.w700,
                          c: KP.brown,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: KP.line),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                Text(
                  'Total Pembayaran',
                  style: ks(KT.caption, c: KP.inkSoft),
                ),
                const SizedBox(height: 2),
                Text(
                  rupiah(trx.total),
                  style: ks(30, w: FontWeight.w800, c: KP.brown),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return SuccessPageView(
      title: 'Transaksi Berhasil',
      subtitle:
          'Transaksi penjualan berhasil disimpan dan stok bahan telah diperbarui.',
      statusLabel: 'Pembayaran berhasil',
      statusBg: const Color(0xFFE6F4EA),
      statusFg: const Color(0xFF1E8E4E),
      statusDotColor: const Color(0xFF1E8E4E),
      summary: receiptCard,
      primaryLabel: 'Buat Transaksi Baru',
      onPrimaryTap: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const PilihMenuPage()),
      ),
      secondaryLabel: 'Kembali ke Beranda',
      onSecondaryTap: () {
        KasirStore.instance.tab.value = 0;
        Navigator.popUntil(context, (route) => route.isFirst);
      },
    );
  }
}

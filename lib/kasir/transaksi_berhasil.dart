import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';
import 'pilih_menu.dart';

class TransaksiBerhasilPage extends StatelessWidget {
  final Transaksi trx;
  const TransaksiBerhasilPage({super.key, required this.trx});

  @override
  Widget build(BuildContext context) {
    final rawName = trx.namaPembeli ?? KasirStore.instance.customerNameFor(trx.kode);
    final customerName = (rawName == null || rawName.isEmpty) ? null : rawName;
    return Scaffold(
      backgroundColor: KP.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: 124,
                height: 124,
                decoration: const BoxDecoration(
                  color: KP.cream,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 94,
                    height: 94,
                    decoration: BoxDecoration(
                      color: KP.orange,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: KP.orange.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 58,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Transaksi Berhasil',
                style: ks(28, w: FontWeight.w800, c: KP.brown),
              ),
              const SizedBox(height: 6),
              Text(
                'Transaksi penjualan berhasil disimpan dan stok bahan telah diperbarui.',
                textAlign: TextAlign.center,
                style: ks(KT.secondary, c: KP.inkSoft, h: 1.4),
              ),
              const SizedBox(height: 32),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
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
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trx.kode,
                              style: ks(
                                KT.section,
                                w: FontWeight.w800,
                                c: KP.navy,
                              ),
                            ),
                            Text(
                              formatWaktu(trx.waktu),
                              style: ks(KT.caption, c: KP.inkSoft),
                            ),
                            if (customerName != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'a.n. $customerName',
                                style: ks(
                                  KT.caption,
                                  w: FontWeight.w700,
                                  c: KP.brown,
                                ),
                              ),
                            ],
                          ],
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
              ),
              const Spacer(flex: 4),
              KButton(
                label: 'Buat Transaksi Baru',
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const PilihMenuPage()),
                ),
              ),
              const SizedBox(height: 12),
              KButton(
                label: 'Kembali ke Beranda',
                outlined: true,
                onPressed: () {
                  KasirStore.instance.tab.value = 0;
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

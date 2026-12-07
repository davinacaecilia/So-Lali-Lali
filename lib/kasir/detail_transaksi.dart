import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

class DetailTransaksiPage extends StatelessWidget {
  final Transaksi trx;
  const DetailTransaksiPage({super.key, required this.trx});

  @override
  Widget build(BuildContext context) {
    final rawName = trx.namaPembeli ?? KasirStore.instance.customerNameFor(trx.kode);
    final customerName = (rawName == null || rawName.isEmpty) ? null : rawName;
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KasirTopBar(title: 'Detail Transaksi'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: kCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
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
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              trx.kode,
                              style: ks(
                                KT.pageTitle,
                                w: FontWeight.w800,
                                c: KP.brown,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(height: 1, color: KP.line),
                      const SizedBox(height: 10),
                      _infoRow('Tanggal & Waktu', formatWaktu(trx.waktu)),
                      _infoRow('Kasir', trx.kasir),
                      if (customerName != null)
                        _infoRow('Atas Nama', customerName),
                      _infoRow('Metode Pembayaran', trx.metodeBayar),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const SectionTitle('Detail Pesanan'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: kCardDecoration(),
                  child: OrderLines(items: trx.items),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: kCardDecoration(color: KP.cream),
                  child: Row(
                    children: [
                      Text(
                        'Total (${trx.jumlahItem} Item)',
                        style: ks(KT.secondary, w: FontWeight.w700, c: KP.navy),
                      ),
                      const Spacer(),
                      Text(
                        rupiah(trx.total),
                        style: ks(22, w: FontWeight.w800, c: KP.brown),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: ks(KT.secondary, w: FontWeight.w600, c: KP.brown),
          ),
          const Spacer(),
          Text(value, style: ks(KT.secondary, w: FontWeight.w600, c: KP.ink)),
        ],
      ),
    );
  }
}

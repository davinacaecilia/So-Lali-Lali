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
    final tablet = isKasirTablet(context);
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KasirTopBar(title: 'Detail Transaksi'),
          Expanded(
            child: tablet
                ? Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: DetailTransaksiBody(trx: trx),
                    ),
                  )
                : DetailTransaksiBody(trx: trx),
          ),
        ],
      ),
    );
  }
}

/// Konten detail transaksi (dipakai ulang di halaman penuh & panel detail tablet).
class DetailTransaksiBody extends StatelessWidget {
  final Transaksi trx;
  final EdgeInsetsGeometry padding;
  final bool stickyTotal;
  final VoidCallback? onOpenFullPage;

  const DetailTransaksiBody({
    super.key,
    required this.trx,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 24),
    this.stickyTotal = false,
    this.onOpenFullPage,
  });

  @override
  Widget build(BuildContext context) {
    final rawName =
        trx.namaPembeli ?? KasirStore.instance.customerNameFor(trx.kode);
    final customerName = (rawName == null || rawName.isEmpty) ? null : rawName;

    final totalSummary = Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: kCardDecoration(color: KP.cream),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Total (${trx.jumlahItem} Item)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ks(KT.secondary, w: FontWeight.w700, c: KP.navy),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            rupiah(trx.total),
            style: ks(22, w: FontWeight.w800, c: KP.brown),
          ),
        ],
      ),
    );

    final scrollContent = ListView(
      padding: padding,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(
                        KT.pageTitle,
                        w: FontWeight.w800,
                        c: KP.brown,
                      ),
                    ),
                  ),
                  if (onOpenFullPage != null) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Buka halaman penuh',
                      child: InkWell(
                        onTap: onOpenFullPage,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: KP.cream,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: KP.line),
                          ),
                          child: const Icon(
                            Icons.open_in_full_rounded,
                            size: 18,
                            color: KP.brown,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: KP.line),
              const SizedBox(height: 10),
              _infoRow('Tanggal & Waktu', formatWaktu(trx.waktu)),
              _infoRow('Kasir', trx.kasir),
              if (customerName != null) _infoRow('Atas Nama', customerName),
              _infoRow('Metode Pembayaran', trx.metodeBayar),
            ],
          ),
        ),
        const SizedBox(height: 22),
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
        if (!stickyTotal) ...[
          const SizedBox(height: 14),
          totalSummary,
        ],
      ],
    );

    if (!stickyTotal) return scrollContent;

    return Column(
      children: [
        Expanded(child: scrollContent),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: KP.line)),
          ),
          child: totalSummary,
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 4,
            fit: FlexFit.tight,
            child: Text(
              label,
              style: ks(KT.secondary, w: FontWeight.w600, c: KP.brown),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            flex: 5,
            fit: FlexFit.tight,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ks(KT.secondary, w: FontWeight.w600, c: KP.ink),
            ),
          ),
        ],
      ),
    );
  }
}

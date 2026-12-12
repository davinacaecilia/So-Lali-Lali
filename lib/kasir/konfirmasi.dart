import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';
import 'transaksi_berhasil.dart';

/// Konfirmasi Transaksi (tombol baru aktif setelah metode pembayaran dipilih).
class KonfirmasiPage extends StatefulWidget {
  const KonfirmasiPage({super.key});

  @override
  State<KonfirmasiPage> createState() => _KonfirmasiPageState();
}

class _KonfirmasiPageState extends State<KonfirmasiPage> {
  // Tambah / hapus metode di sini sesuai kebutuhan.
  static const _metode = ['Cash', 'QRIS', 'Transfer Bank'];

  final _store = KasirStore.instance;
  final _namaCtrl = TextEditingController();
  String? _dipilih;
  bool _menyimpan = false;

  @override
  void dispose() {
    _namaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihMetode() async {
    final res = await showKasirSheet<String>(
      context,
      (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KasirSheetHeader(
                title: 'Metode Pembayaran',
                subtitle: 'Pilih metode pembayaran untuk transaksi ini',
              ),
              const SizedBox(height: 8),
              for (final m in _metode)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context, m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: _dipilih == m
                            ? const Color(0xFFFFF4E5)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _dipilih == m ? KP.orange : KP.line,
                          width: _dipilih == m ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: KP.cream,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.payments_rounded,
                              color: KP.orange,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              m,
                              style: ks(
                                KT.body,
                                w: _dipilih == m
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                c: _dipilih == m ? KP.brown : KP.ink,
                              ),
                            ),
                          ),
                          Icon(
                            _dipilih == m
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            color: _dipilih == m ? KP.orange : KP.line,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (res != null) setState(() => _dipilih = res);
  }

  Future<void> _konfirmasi() async {
    if (_menyimpan) return; // cegah dobel tap
    setState(() => _menyimpan = true);
    try {
      final trx = await _store.checkout(
        _dipilih!,
        namaPembeli: _namaCtrl.text,
      );
      _store.setCustomerName(trx.kode, _namaCtrl.text);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TransaksiBerhasilPage(trx: trx)),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tablet = isKasirTablet(context);
    final infoBanner = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KP.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KP.sand),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: KP.brown,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Periksa kembali detail pesanan sebelum menyelesaikan transaksi.',
              style: ks(
                KT.caption + 1,
                w: FontWeight.w600,
                c: KP.brown,
                h: 1.4,
              ),
            ),
          ),
        ],
      ),
    );

    final namaField = Container(
      decoration: kCardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: TextField(
        controller: _namaCtrl,
        textCapitalization: TextCapitalization.words,
        style: ks(KT.body, c: KP.ink),
        decoration: InputDecoration(
          border: InputBorder.none,
          icon: const Icon(
            Icons.person_outline_rounded,
            color: KP.brown,
            size: 22,
          ),
          hintText: 'Masukkan nama pembeli',
          hintStyle: ks(KT.secondary, c: KP.inkSoft),
        ),
      ),
    );

    final orderLinesCard = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: kCardDecoration(),
      child: OrderLines(items: _store.cart),
    );

    if (tablet) {
      final layout = KasirAdaptive.of(context);
      final padH = layout.horizontalPadding;
      return Scaffold(
        backgroundColor: KP.bg,
        body: Column(
          children: [
            const KasirTopBar(title: 'Konfirmasi Transaksi'),
            Expanded(
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 55,
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(padH, 16, 16, 20),
                            children: [
                              infoBanner,
                              const SizedBox(height: 20),
                              const SectionTitle('Atas Nama Pembeli'),
                              const SizedBox(height: 12),
                              namaField,
                              const SizedBox(height: 20),
                              const SectionTitle('Detail Pesanan'),
                              const SizedBox(height: 12),
                              orderLinesCard,
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 45,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(0, 16, padH, 16),
                            child: Container(
                              decoration: kCardDecoration(),
                              clipBehavior: Clip.antiAlias,
                              child: LayoutBuilder(
                                builder: (context, cardBox) {
                                  final paymentCards = <Widget>[
                                    const SectionTitle('Metode Pembayaran'),
                                    const SizedBox(height: 12),
                                    for (final m in _metode)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: GestureDetector(
                                          onTap: () =>
                                              setState(() => _dipilih = m),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 14,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _dipilih == m
                                                  ? const Color(0xFFFFF4E5)
                                                  : Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: _dipilih == m
                                                    ? KP.orange
                                                    : KP.line,
                                                width: _dipilih == m ? 1.5 : 1,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 38,
                                                  height: 38,
                                                  decoration: BoxDecoration(
                                                    color: KP.cream,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: const Icon(
                                                    Icons.payments_rounded,
                                                    color: KP.orange,
                                                    size: 22,
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Text(
                                                    m,
                                                    style: ks(
                                                      KT.body,
                                                      w: _dipilih == m
                                                          ? FontWeight.w700
                                                          : FontWeight.w600,
                                                      c: _dipilih == m
                                                          ? KP.brown
                                                          : KP.ink,
                                                    ),
                                                  ),
                                                ),
                                                Icon(
                                                  _dipilih == m
                                                      ? Icons
                                                          .check_circle_rounded
                                                      : Icons
                                                          .radio_button_unchecked_rounded,
                                                  color: _dipilih == m
                                                      ? KP.orange
                                                      : KP.line,
                                                  size: 22,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ];
                                  final totalWidget = TotalBar(
                                    jumlahItem: _store.cartCount,
                                    total: _store.cartTotal,
                                  );
                                  final buttonWidget = Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: KButton(
                                      label: 'Konfirmasi Transaksi',
                                      onPressed:
                                          (_dipilih == null || _menyimpan)
                                              ? null
                                              : _konfirmasi,
                                    ),
                                  );

                                  if (cardBox.maxHeight < 280) {
                                    return ListView(
                                      padding: EdgeInsets.zero,
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: paymentCards,
                                          ),
                                        ),
                                        totalWidget,
                                        buttonWidget,
                                      ],
                                    );
                                  }

                                  return Column(
                                    children: [
                                      Expanded(
                                        child: ListView(
                                          padding: const EdgeInsets.all(20),
                                          children: paymentCards,
                                        ),
                                      ),
                                      totalWidget,
                                      buttonWidget,
                                    ],
                                  );
                                },
                              ),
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
          const KasirTopBar(title: 'Konfirmasi Transaksi'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              children: [
                infoBanner,
                const SizedBox(height: 22),
                const SectionTitle('Atas Nama Pembeli'),
                const SizedBox(height: 12),
                namaField,
                const SizedBox(height: 22),
                const SectionTitle('Detail Pesanan'),
                const SizedBox(height: 12),
                orderLinesCard,
              ],
            ),
          ),
          TotalBar(jumlahItem: _store.cartCount, total: _store.cartTotal),
          Container(
            color: Colors.white,
            child: Column(
              children: [
                InkWell(
                  onTap: _pilihMetode,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: KP.line)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: KP.cream,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.payments_rounded,
                            color: KP.orange,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _dipilih ?? 'Pilih Metode Pembayaran',
                            style: ks(
                              KT.body,
                              w: FontWeight.w700,
                              c: _dipilih == null ? KP.inkSoft : KP.ink,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 22,
                          color: KP.inkSoft,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: KButton(
                        label: 'Konfirmasi Transaksi',
                        onPressed:
                            (_dipilih == null || _menyimpan) ? null : _konfirmasi,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import 'detail_transaksi.dart';
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart' show KasirBottomNav;
import 'pilih_menu.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = KasirStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        // Transaksi dibatalkan tidak dihitung.
        final valid = store.riwayat.where((t) => !t.dibatalkan).toList();
        final hariIni = valid.where((t) => isToday(t.waktu)).toList();
        final kemarin = valid.where((t) => isKemarin(t.waktu)).toList();
        final terjual = hariIni.fold<int>(0, (s, t) => s + t.jumlahItem);
        final terjualKemarin = kemarin.fold<int>(0, (s, t) => s + t.jumlahItem);
        final dTrx = _delta(hariIni.length, kemarin.length);
        final dMenu = _delta(terjual, terjualKemarin);
        final terbaru = store.riwayat.take(5).toList();

        final statTransaksi = _StatCard(
          label: 'Transaksi Hari Ini',
          value: '${hariIni.length}',
          delta: dTrx?.teks,
          naik: dTrx?.naik ?? true,
          icon: Icons.receipt_long_rounded,
          accent: KP.orange,
          tint: KP.yellow.withValues(alpha: 0.45),
        );
        final statMenu = _StatCard(
          label: 'Menu Terjual',
          value: '$terjual',
          delta: dMenu?.teks,
          naik: dMenu?.naik ?? true,
          icon: Icons.restaurant_menu_rounded,
          accent: KP.brown,
          tint: KP.sand,
        );
        final aktivitasHeader = Row(
          children: [
            const Expanded(child: _DashSectionTitle('Aktivitas Terbaru')),
            if (terbaru.isNotEmpty)
              GestureDetector(
                onTap: () => store.tab.value = 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: KP.line),
                  ),
                  child: Text(
                    'Lihat Semua',
                    style: ks(KT.caption, w: FontWeight.w700, c: KP.brown),
                  ),
                ),
              ),
          ],
        );
        final aktivitasCard = Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: kCardDecoration(),
          child: terbaru.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Belum ada aktivitas transaksi',
                      style: ks(KT.secondary, c: KP.inkSoft),
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < terbaru.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: KP.line),
                      _ActivityRow(trx: terbaru[i]),
                    ],
                  ],
                ),
        );

        if (isKasirTablet(context)) {
          final layout = KasirAdaptive.of(context);
          final padH = layout.horizontalPadding;
          final statRowOrStack = LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth >= 340) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: statTransaksi),
                    const SizedBox(width: 12),
                    Expanded(child: statMenu),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  statTransaksi,
                  const SizedBox(height: 12),
                  statMenu,
                ],
              );
            },
          );

          final aktivitasScrollCard = Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: kCardDecoration(),
            child: terbaru.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'Belum ada aktivitas transaksi',
                        style: ks(KT.secondary, c: KP.inkSoft),
                      ),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < terbaru.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: KP.line),
                        _ActivityRow(trx: terbaru[i]),
                      ],
                    ],
                  ),
          );

          return SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, box) {
                // Jika tinggi cukup (tablet normal/landscape >= 360dp), kunci 2 kolom sejajar
                // dengan aktivitas scroll di dalam kartu; jika sangat pendek, scroll seluruh halaman.
                if (box.maxHeight >= 360) {
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      padH,
                      16,
                      padH,
                      16 + KasirBottomNav.clearance(context),
                    ),
                    child: Column(
                      children: [
                        _banner(context, compactHeight: true),
                        const SizedBox(height: 16),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      const _DashSectionTitle(
                                          'Ringkasan Hari Ini'),
                                      const SizedBox(height: 12),
                                      statRowOrStack,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                      aktivitasHeader,
                                      const SizedBox(height: 12),
                                      Expanded(
                                        child: SingleChildScrollView(
                                          child: aktivitasScrollCard,
                                        ),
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

                return ListView(
                  padding: EdgeInsets.fromLTRB(padH, 16, padH, 20),
                  children: [
                    _banner(context, compactHeight: true),
                    const SizedBox(height: 16),
                    const _DashSectionTitle('Ringkasan Hari Ini'),
                    const SizedBox(height: 12),
                    statRowOrStack,
                    const SizedBox(height: 18),
                    aktivitasHeader,
                    const SizedBox(height: 12),
                    aktivitasCard,
                  ],
                );
              },
            ),
          );
        }

        return ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            KasirBottomNav.clearance(context) + 16,
          ),
          children: [
            _banner(context),
            const SizedBox(height: 24),
            const _DashSectionTitle('Ringkasan Hari Ini'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: statTransaksi),
                const SizedBox(width: 12),
                Expanded(child: statMenu),
              ],
            ),
            const SizedBox(height: 26),
            aktivitasHeader,
            const SizedBox(height: 12),
            aktivitasCard,
          ],
        );
      },
    );
  }

  Widget _banner(BuildContext context, {bool compactHeight = false}) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PilihMenuPage()),
        );
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(
          22,
          compactHeight ? 14 : 22,
          20,
          compactHeight ? 14 : 22,
        ),
        decoration: BoxDecoration(
          color: KP.navy,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: KP.navy.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buat Transaksi Baru',
                    style: ks(
                      compactHeight ? KT.section + 2 : KT.pageTitle,
                      w: FontWeight.w800,
                      c: Colors.white,
                    ),
                  ),
                  SizedBox(height: compactHeight ? 4 : 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Siap Melayani Pelanggan Hari Ini?',
                      style: ks(KT.caption, w: FontWeight.w600, c: KP.cream),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: compactHeight ? 48 : 52,
              height: compactHeight ? 48 : 52,
              decoration: BoxDecoration(
                color: KP.orange,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: KP.orange.withValues(alpha: 0.45),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashSectionTitle extends StatelessWidget {
  final String text;
  const _DashSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 5,
          height: 20,
          decoration: BoxDecoration(
            color: KP.orange,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ks(KT.section, w: FontWeight.w800, c: KP.navy),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? delta;
  final bool naik;
  final IconData icon;
  final Color accent;
  final Color tint;

  const _StatCard({
    required this.label,
    required this.value,
    this.delta,
    required this.naik,
    required this.icon,
    required this.accent,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
      decoration: kCardDecoration(color: tint),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ks(KT.caption, w: FontWeight.w700, c: KP.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: ks(28, w: FontWeight.w800, c: accent),
          ),
          if (delta != null) ...[
            const SizedBox(height: 4),
            Text(
              delta!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ks(
                KT.caption,
                w: FontWeight.w600,
                c: naik ? KColors.green : KColors.red,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final Transaksi trx;
  const _ActivityRow({required this.trx});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailTransaksiPage(trx: trx)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: KP.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                color: KP.brown,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trx.kode,
                    style: ks(KT.body, w: FontWeight.w700, c: KP.ink),
                  ),
                  Text(
                    '${trx.items.length} Menu • ${trx.metodeBayar}',
                    style: ks(KT.caption, c: KP.inkSoft),
                  ),
                ],
              ),
            ),
            Text(
              rupiah(trx.total, space: false),
              style: ks(KT.secondary, w: FontWeight.w800, c: KP.navy),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 20, color: KP.inkSoft),
          ],
        ),
      ),
    );
  }
}

class _Delta {
  final String teks;
  final bool naik;
  const _Delta(this.teks, this.naik);
}

/// Selisih persen hari ini dibanding kemarin (null jika kemarin belum ada data).
_Delta? _delta(int sekarang, int kemarin) {
  if (kemarin == 0) return null;
  final pct = (sekarang - kemarin) / kemarin * 100;
  final angka = pct.abs().toStringAsFixed(2).replaceAll('.', ',');
  return _Delta('${pct >= 0 ? '+' : '-'} $angka% dari kemarin', pct >= 0);
}
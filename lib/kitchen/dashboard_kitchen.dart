import 'package:flutter/material.dart';

import '../widgets/adaptive_layout.dart';
import 'informasi_waste.dart';
import 'kitchen_inventory.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';
import 'detail_hasil_opname.dart';
import 'detail_request.dart';
import 'request_restock.dart';
import 'tambah_waste.dart';

class DashboardKitchenPage extends StatelessWidget {
  const DashboardKitchenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = KitchenStore.instance;
    final inv = KitchenInventory.instance;
    final layout = KasirAdaptive.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([store, inv]),
      builder: (context, _) {
        final aktivitas = store.aktivitas.take(5).toList();
        final quickActions = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Aksi Cepat'),
            const SizedBox(height: 12),
            Row(
              children: [
                _QuickAction(
                  icon: Icons.delete_outline,
                  label: 'Catat\nWaste',
                  color: KP.orange,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TambahWastePage()),
                  ),
                ),
                const SizedBox(width: 12),
                _QuickAction(
                  icon: Icons.assignment_outlined,
                  label: 'Opname\nMingguan',
                  color: KP.navy,
                  onTap: () => store.tab.value = 4,
                ),
                const SizedBox(width: 12),
                _QuickAction(
                  icon: Icons.add_rounded,
                  label: 'Request\nRestock',
                  color: KP.brown,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RequestRestockPage()),
                  ),
                ),
              ],
            ),
          ],
        );

        final stockSummary = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Ringkasan Stok'),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Stock Menipis',
                      value: '${inv.jumlahMenipis}',
                      caption: 'di bawah minimum',
                      icon: Icons.warning_amber_rounded,
                      accent: KP.orange,
                      tint: KP.yellow.withValues(alpha: 0.45),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Hampir Expired',
                      value: '${inv.jumlahHampirExpired}',
                      caption: 'dalam 7 hari',
                      icon: Icons.timer_outlined,
                      accent: KP.brown,
                      tint: KP.sand,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final activityCard = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Aktivitas Terbaru'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: kCardDecoration(),
              child: aktivitas.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Belum ada aktivitas terbaru',
                          style: ks(14, c: KP.inkSoft),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < aktivitas.length; i++) ...[
                          if (i > 0) const Divider(height: 1, color: KP.line),
                          _AktivitasRow(item: aktivitas[i]),
                        ],
                      ],
                    ),
            ),
          ],
        );

        if (layout.isTablet) {
          final padH = layout.horizontalPadding;
          final bottomPad = 24.0 + KitchenBottomNav.clearance(context);
          if (layout.isLandscape || layout.isExpanded) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(padH, 20, padH, bottomPad),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        stockSummary,
                        const SizedBox(height: 24),
                        quickActions,
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 7,
                    child: activityCard,
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(padH, 20, padH, bottomPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                stockSummary,
                const SizedBox(height: 24),
                quickActions,
                const SizedBox(height: 24),
                activityCard,
              ],
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          children: [
            quickActions,
            const SizedBox(height: 28),
            stockSummary,
            const SizedBox(height: 28),
            activityCard,
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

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
        Text(text, style: ks(KT.section, w: FontWeight.w800, c: KP.navy)),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
          decoration: kCardDecoration(),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: ks(KT.secondary - 1, w: FontWeight.w700, c: KP.ink, h: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color accent;
  final Color tint;
  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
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
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ks(KT.secondary, w: FontWeight.w700, c: KP.ink, h: 1.2)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: ks(36, w: FontWeight.w800, c: accent, h: 1.0)),
          const SizedBox(height: 6),
          Text(caption, style: ks(KT.caption + 1, w: FontWeight.w600, c: KP.inkSoft)),
        ],
      ),
    );
  }
}

class _AktivitasRow extends StatelessWidget {
  final Aktivitas item;
  const _AktivitasRow({required this.item});

  IconData get _ikon => switch (item.jenis) {
        AktivitasJenis.restock => Icons.inventory_2,
        AktivitasJenis.waste => Icons.delete_outline,
        AktivitasJenis.opname => Icons.assignment_outlined,
      };

  (Color, Color) get _warna => switch (item.jenis) {
        AktivitasJenis.restock => (KP.yellow.withValues(alpha: 0.6), KP.brown),
        AktivitasJenis.waste => (KP.sand, KP.brown),
        AktivitasJenis.opname => (const Color(0xFFDCE4F2), KP.navy),
      };

  void _buka(BuildContext context) {
    final ref = item.ref;
    if (ref is RestockRequest) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => DetailRequestPage(request: ref)));
    } else if (ref is WasteRecord) {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => InformasiWastePage(waste: ref)));
    } else if (ref is OpnameSesi) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailHasilOpnamePage(sessionId: ref.id),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _warna;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: item.ref == null ? null : () => _buka(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(_ikon, color: fg, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.judul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(KT.body, w: FontWeight.w700, c: KP.ink)),
                  const SizedBox(height: 2),
                  Text(item.subjudul,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(KT.caption + 1, c: KP.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (item.status != null)
                  KPill.status(item.status!)
                else if (item.nilai != null)
                  Text(item.nilai!,
                      style: ks(KT.body, w: FontWeight.w800, c: KP.navy)),
                const SizedBox(height: 4),
                Text(formatJamWib(item.waktu),
                    style: ks(KT.caption, c: KP.inkSoft)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

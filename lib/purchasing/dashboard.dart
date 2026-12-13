import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../widgets/adaptive_layout.dart';
import '../kitchen/kitchen_widgets.dart' show KPill;
import '../kitchen/kitchen_model.dart' show KitchenStore, RestockStatus;
import '../models/opname_data.dart' show OpnameSession, OpnameStatus;
import '../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../services/opname_service.dart';
import '../services/po_service.dart';
import 'partials/colors.dart';
import 'partials/navbar.dart';
import 'partials/status_badge.dart';
import 'opname/hasil_opname.dart' show HasilOpnamePage;
import 'opname/opname_page.dart';
import 'purchase/detail_po.dart' show DetailPoPage;
import 'purchase/purchase_page.dart';
import 'stok/riwayat_restock.dart';
import 'terima/terima_page.dart';
import 'purchase/buat_po.dart';

// ============================ MODEL ============================
enum _ItemType { box, po, opname, terima }

class _RestockItem {
  final _ItemType type;
  final String title;
  final String subtitle;
  final String time;
  final DateTime sortAt;
  final AppStatus? status;
  final String? trailingText;
  final PurchaseOrder? po;
  final String? sessionId;

  const _RestockItem({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.sortAt,
    this.status,
    this.trailingText,
    this.po,
    this.sessionId,
  });
}

String _fmtJamWib(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m WIB';
}

// ============================ PAGE ============================
class DashboardPurchasing extends StatefulWidget {
  const DashboardPurchasing({super.key});

  @override
  State<DashboardPurchasing> createState() => _DashboardPurchasingState();
}

class _DashboardPurchasingState extends State<DashboardPurchasing> {
  late final Stream<List<OpnameSession>> _opnameStream;

  @override
  void initState() {
    super.initState();
    _opnameStream = OpnameService.instance.watchAll();
  }

  List<_RestockItem> _buildActivities(List<OpnameSession> sessions) {
    final items = <_RestockItem>[];

    // Request restock baru muncul setelah disetujui Owner. Yang masih
    // menunggu (belum di-ACC) atau ditolak tidak ditampilkan di sini.
    for (final r in KitchenStore.instance.requests) {
      if (r.status == RestockStatus.menunggu ||
          r.status == RestockStatus.ditolak) {
        continue;
      }
      final at = r.tglVerifikasi ?? r.waktu; // waktu disetujui Owner
      items.add(
        _RestockItem(
          type: _ItemType.box,
          title: 'Request Restock',
          subtitle: r.kode,
          time: _fmtJamWib(at),
          sortAt: at,
          trailingText: '${r.items.length} item',
        ),
      );
    }

    for (final po in PoService.instance.orders) {
      if (po.status == PoStatus.diterima) {
        final at = po.receivedAt ?? po.createdAt;
        items.add(
          _RestockItem(
            type: _ItemType.terima,
            title: 'Terima Barang',
            subtitle: po.code,
            time: _fmtJamWib(at),
            sortAt: at,
            trailingText: '${po.items.length} item',
            po: po,
          ),
        );
      } else {
        items.add(
          _RestockItem(
            type: _ItemType.po,
            title: 'Purchase Order',
            subtitle: po.code,
            time: _fmtJamWib(po.createdAt),
            sortAt: po.createdAt,
            trailingText: '${po.items.length} item',
            po: po,
          ),
        );
      }
    }

    for (final s in sessions) {
      if (s.status == OpnameStatus.draft) continue;
      final appStatus = switch (s.status) {
        OpnameStatus.menunggu => AppStatus.menunggu,
        OpnameStatus.selesai => AppStatus.disetujui,
        OpnameStatus.ditolak => AppStatus.ditolak,
        OpnameStatus.draft => AppStatus.menunggu,
      };
      final at = s.submittedAt ?? s.endDate;
      items.add(
        _RestockItem(
          type: _ItemType.opname,
          title: 'Opname Mingguan',
          subtitle: s.title,
          time: _fmtJamWib(at),
          sortAt: at,
          status: appStatus,
          sessionId: s.id,
        ),
      );
    }

    items.sort((a, b) => b.sortAt.compareTo(a.sortAt));
    if (items.length > 10) return items.sublist(0, 10);
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    return PurchasingPageScaffold(
      currentIndex: 0,
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          PoService.instance,
          KitchenStore.instance,
        ]),
        builder: (context, _) {
          final requestCount = KitchenStore.instance.requestUntukPO
              .where(
                (r) =>
            PoService.instance.statusEfektif(r) ==
                RestockStatus.diproses,
          )
              .length;
          final poMenungguCount = PoService.instance.orders
              .where((o) => o.status == PoStatus.menunggu)
              .length;

          return StreamBuilder<List<OpnameSession>>(
            stream: _opnameStream,
            builder: (context, opSnap) {
              final activities =
              _buildActivities(opSnap.data ?? const <OpnameSession>[]);

              final quickSection = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _SectionTitle('Aksi Cepat'),
                  SizedBox(height: 12),
                  _QuickActions(),
                ],
              );
              final summarySection = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle('Ringkasan'),
                  const SizedBox(height: 12),
                  _SummaryCards(
                    requestCount: requestCount,
                    poMenungguCount: poMenungguCount,
                  ),
                ],
              );
              final activitySection = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionTitle('Aktivitas Terbaru'),
                  const SizedBox(height: 12),
                  _RestockCard(items: activities),
                ],
              );

              if (layout.isTablet) {
                final padH = layout.horizontalPadding;
                final bottomPad = 24.0 + AppBottomNav.clearance(context);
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
                              quickSection,
                              const SizedBox(height: 24),
                              summarySection,
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 7,
                          child: activitySection,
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
                      quickSection,
                      const SizedBox(height: 24),
                      summarySection,
                      const SizedBox(height: 24),
                      activitySection,
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    20, 20, 20, 24 + AppBottomNav.clearance(context)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    quickSection,
                    const SizedBox(height: 28),
                    summarySection,
                    const SizedBox(height: 28),
                    activitySection,
                  ],
                ),
              );
            },
          );
        },
      ),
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

// ============================ QUICK ACTIONS ============================
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ActionButton(
          icon: Icons.add_rounded,
          label: 'Purchase\nOrder',
          color: KP.orange,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const BuatPoPage.manual())),
        ),
        const SizedBox(width: 12),
        _ActionButton(
          icon: Icons.inventory_2,
          label: 'Riwayat\nRestock',
          color: KP.navy,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RiwayatRestockPage())),
        ),
        const SizedBox(width: 12),
        _ActionButton(
          icon: Icons.assignment_outlined,
          label: 'Opname\nMingguan',
          color: KP.brown,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const OpnamePage())),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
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
                style: ks(
                  KT.secondary - 1,
                  w: FontWeight.w700,
                  c: KP.ink,
                  h: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================ SUMMARY CARDS ============================
class _SummaryCards extends StatelessWidget {
  final int requestCount;
  final int poMenungguCount;

  const _SummaryCards({
    required this.requestCount,
    required this.poMenungguCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const PurchasePage())),
            child: _SummaryCard(
              value: '$requestCount',
              label: 'Request Restock',
              caption: 'belum di PO',
              icon: Icons.inventory_2_outlined,
              accent: KP.orange,
              tint: KP.yellow.withValues(alpha: 0.45),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                    const PurchasePage(initialFilter: PoStatus.menunggu))),
            child: _SummaryCard(
              value: '$poMenungguCount',
              label: 'PO Menunggu',
              caption: 'approval Owner',
              icon: Icons.hourglass_bottom_rounded,
              accent: KP.brown,
              tint: KP.sand,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String value;
  final String label;
  final String caption;
  final IconData icon;
  final Color accent;
  final Color tint;

  const _SummaryCard({
    required this.value,
    required this.label,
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
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ks(KT.secondary, w: FontWeight.w700, c: KP.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: ks(36, w: FontWeight.w800, c: accent, h: 1.0)),
          const SizedBox(height: 6),
          Text(caption, style: ks(KT.caption, c: KP.inkSoft)),
        ],
      ),
    );
  }
}

// ============================ RESTOCK CARD ============================
class _RestockCard extends StatelessWidget {
  final List<_RestockItem> items;

  const _RestockCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: kCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Belum ada aktivitas terbaru.',
                  style: ks(KT.secondary, c: KP.inkSoft),
                ),
              ),
            )
          else
            for (int i = 0; i < items.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: 1,
                  color: KP.line,
                ),
              _RestockRow(item: items[i]),
            ],
        ],
      ),
    );
  }
}

class _RestockRow extends StatelessWidget {
  final _RestockItem item;

  const _RestockRow({required this.item});

  IconData get _icon {
    switch (item.type) {
      case _ItemType.box:
        return Icons.inventory_2;
      case _ItemType.po:
        return Icons.shopping_bag_outlined;
      case _ItemType.terima:
        return Icons.volunteer_activism_outlined;
      case _ItemType.opname:
        return Icons.assignment_outlined;
    }
  }

  void _open(BuildContext context) {
    final Widget page;
    switch (item.type) {
      case _ItemType.box:
        page = const PurchasePage();
        break;
      case _ItemType.po:
        page = DetailPoPage(po: item.po);
        break;
      case _ItemType.opname:
        page = HasilOpnamePage(
          sessionId: item.sessionId,
          waiting: item.status == AppStatus.menunggu,
        );
        break;
      case _ItemType.terima:
        page = item.po != null
            ? DetailPoPage(po: item.po)
            : const TerimaPage();
        break;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  (Color, Color) get _warna {
    switch (item.type) {
      case _ItemType.box:
        return (KP.yellow.withValues(alpha: 0.6), KP.brown);
      case _ItemType.po:
        return (KP.cream, KP.brown);
      case _ItemType.terima:
        return (KP.sand, KP.brown);
      case _ItemType.opname:
        return (const Color(0xFFDCE4F2), KP.navy);
    }
  }

  static String _statusLabel(AppStatus s) => switch (s) {
    AppStatus.diproses => 'Diproses',
    AppStatus.menunggu => 'Menunggu',
    AppStatus.disetujui => 'Disetujui',
    AppStatus.ditolak => 'Ditolak',
    AppStatus.selesai => 'Selesai',
  };

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => _open(context),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final (bg, fg) = _warna;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_icon, color: fg, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ks(KT.body, w: FontWeight.w700, c: KP.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ks(KT.caption + 1, c: KP.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (item.status != null)
                KPill.status(_statusLabel(item.status!))
              else
                Text(
                  item.trailingText!,
                  style: ks(KT.body, w: FontWeight.w800, c: KP.navy),
                ),
              const SizedBox(height: 4),
              Text(
                item.time,
                style: ks(KT.caption, c: KP.inkSoft),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
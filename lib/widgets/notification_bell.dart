import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../kitchen/detail_request.dart' as kitchen_req;
import '../kitchen/informasi_bahan.dart' as kitchen_bahan;
import '../kitchen/kitchen_chrome.dart'
    show KP, KitchenTopBar, kCardDecoration;
import '../kitchen/input_opname.dart' as kitchen_opname;
import '../kitchen/kitchen_model.dart' as kitchen_model;
import '../kitchen/riwayat_restock.dart' as kitchen_restock;
import '../models/ingredient.dart';
import '../models/opname_data.dart';
import '../models/restock_data.dart';
import '../owner/aktivitas/aktivitas_common.dart';
import '../owner/aktivitas/detail_aktivitas.dart';
import '../owner/item/informasi_bahan.dart' as owner_bahan;
import '../purchasing/opname/input_opname.dart' as purchasing_opname;
import '../purchasing/purchase/purchase_page.dart' as purchasing_po;
import '../purchasing/stok/informasi_bahan.dart' as purchasing_bahan;
import '../services/ingredient_service.dart';
import '../services/opname_service.dart';
import '../services/restock_service.dart';
import 'adaptive_layout.dart';

enum NotificationRole { owner, purchasing, kitchen }

/// Menyimpan ID notifikasi yang sudah dibaca dalam sesi aplikasi.
class _NotificationReadStore extends ChangeNotifier {
  _NotificationReadStore._();
  static final _NotificationReadStore instance = _NotificationReadStore._();

  final Set<String> _readIds = <String>{};
  final Map<String, DateTime> _firstSeenAt = <String, DateTime>{};

  bool isRead(String id) => _readIds.contains(id);

  DateTime seenAt(String id) => _firstSeenAt.putIfAbsent(id, DateTime.now);

  void markRead(String id) {
    if (_readIds.add(id)) {
      notifyListeners();
    }
  }

  void markAllRead(Iterable<String> ids) {
    final before = _readIds.length;
    _readIds.addAll(ids);
    if (_readIds.length != before) {
      notifyListeners();
    }
  }
}

String _formatNotifTime(DateTime? time) {
  if (time == null) return '';
  final now = DateTime.now();
  final diff = now.difference(time);
  final hhmm =
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  if (diff.isNegative || diff.inMinutes < 1) {
    return 'Baru saja · $hhmm';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} mnt lalu · $hhmm';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} jam lalu · $hhmm';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays} hr lalu · $hhmm';
  }
  const bln = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${time.day} ${bln[time.month - 1]} · $hhmm';
}

class _NotifEntry {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color bg;
  final Color fg;
  final DateTime? time;
  final VoidCallback? onTap;

  const _NotifEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bg,
    required this.fg,
    this.time,
    this.onTap,
  });
}

/// Tombol lonceng notifikasi dengan badge jumlah dan popover yang muncul
/// tepat di bawah ikon lonceng.
class NotificationBellButton extends StatefulWidget {
  final NotificationRole role;
  final double size;
  final Color backgroundColor;
  final Color borderColor;
  final Color iconColor;
  final double iconSize;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTapOverride;

  const NotificationBellButton({
    super.key,
    required this.role,
    this.size = 46,
    this.backgroundColor = Colors.white,
    this.borderColor = const Color(0xFFE5DED4),
    this.iconColor = const Color(0xFF5D3A1A),
    this.iconSize = 24,
    this.boxShadow,
    this.onTapOverride,
  });

  @override
  State<NotificationBellButton> createState() => _NotificationBellButtonState();
}

class _NotificationBellButtonState extends State<NotificationBellButton> {
  final GlobalKey _bellKey = GlobalKey();

  List<_NotifEntry> _buildEntries(
    BuildContext context,
    List<Ingredient> ingredients,
    List<OpnameSession> opnames,
    List<RestockRequest> requests,
  ) {
    final entries = <_NotifEntry>[];

    // 1. Opname notifications
    for (final s in opnames) {
      if (widget.role == NotificationRole.owner &&
          s.status == OpnameStatus.menunggu) {
        entries.add(_NotifEntry(
          id: 'opname_owner_${s.id}_${s.status.name}',
          title: 'Opname Menunggu Persetujuan',
          subtitle: '${s.dateRangeLabel} · oleh ${s.createdByName}',
          icon: Icons.assignment_outlined,
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFB45309),
          time: s.submittedAt ?? s.createdAt,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailOpnamePage(sessionId: s.id),
            ),
          ),
        ));
      } else if (widget.role != NotificationRole.owner &&
          s.status == OpnameStatus.draft) {
        final rejected = s.note != null && s.note!.isNotEmpty;
        entries.add(_NotifEntry(
          id: 'opname_draft_${s.id}_${rejected ? 'rejected' : 'draft'}',
          title: rejected
              ? 'Opname Ditolak Owner'
              : 'Opname Mingguan Belum Dikirim',
          subtitle: rejected
              ? '${s.dateRangeLabel} · ${s.note}'
              : '${s.dateRangeLabel} (${s.countedCount}/${s.totalCount} bahan)',
          icon: rejected
              ? Icons.cancel_outlined
              : Icons.assignment_late_outlined,
          bg: rejected ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
          fg: rejected ? const Color(0xFFC62828) : const Color(0xFFB45309),
          time: s.reviewedAt ?? s.submittedAt ?? s.createdAt,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => widget.role == NotificationRole.kitchen
                  ? kitchen_opname.InputOpnamePage(sessionId: s.id)
                  : purchasing_opname.InputOpnamePage(sessionId: s.id),
            ),
          ),
        ));
      }
    }

    // 2. Restock request notifications
    for (final r in requests) {
      if (widget.role == NotificationRole.owner &&
          r.status == RestockStatus.diajukan) {
        final storeReq = kitchen_model.KitchenStore.instance.requests
            .where((x) => x.kode == r.code)
            .firstOrNull;
        entries.add(_NotifEntry(
          id: 'restock_owner_${r.id}_${r.status}',
          title: 'Request Restock Baru',
          subtitle: '${r.code} · ${r.items.length} bahan (${r.requestedByName})',
          icon: Icons.inventory_2_outlined,
          bg: const Color(0xFFDBEAFE),
          fg: const Color(0xFF1D4ED8),
          time: r.createdAt,
          onTap: storeReq == null
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailRequestPage(
                        status: AkStatus.menunggu,
                        request: storeReq,
                      ),
                    ),
                  ),
        ));
      } else if (widget.role == NotificationRole.purchasing &&
          r.status == RestockStatus.disetujui) {
        entries.add(_NotifEntry(
          id: 'restock_purchasing_${r.id}_${r.status}',
          title: 'Request Disetujui Owner',
          subtitle: '${r.code} · ${r.items.length} bahan siap diproses',
          icon: Icons.check_circle_outline,
          bg: const Color(0xFFE6F4EA),
          fg: const Color(0xFF1E8E4E),
          time: r.createdAt,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const purchasing_po.PurchasePage(),
            ),
          ),
        ));
      } else if (widget.role == NotificationRole.kitchen &&
          r.status == RestockStatus.ditolak) {
        final storeReq = kitchen_model.KitchenStore.instance.requests
            .where((x) => x.kode == r.code)
            .firstOrNull;
        entries.add(_NotifEntry(
          id: 'restock_kitchen_${r.id}_${r.status}',
          title: 'Request Restock Ditolak',
          subtitle: r.rejectReason != null && r.rejectReason!.isNotEmpty
              ? '${r.code} · ${r.rejectReason}'
              : r.code,
          icon: Icons.cancel_outlined,
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFC62828),
          time: r.createdAt,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => storeReq != null
                  ? kitchen_req.DetailRequestPage(request: storeReq)
                  : const kitchen_restock.RiwayatRestockPage(),
            ),
          ),
        ));
      }
    }

    VoidCallback openIngredient(Ingredient ing) => () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => switch (widget.role) {
                NotificationRole.owner =>
                  owner_bahan.InformasiBahanPage(ingredientId: ing.id),
                NotificationRole.purchasing =>
                  purchasing_bahan.InformasiBahanPage(bahan: ing),
                NotificationRole.kitchen =>
                  kitchen_bahan.InformasiBahanPage(bahan: ing),
              },
            ),
          );
        };

    // 3. Stock & expiry alerts
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final ing in ingredients.where((i) => i.isActive)) {
      if (ing.totalStock <= 0) {
        final id = 'stock_empty_${ing.id}';
        entries.add(_NotifEntry(
          id: id,
          title: 'Stok Habis',
          subtitle: '${ing.name} (${ing.code})',
          icon: Icons.error_outline,
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFC62828),
          time: _NotificationReadStore.instance.seenAt(id),
          onTap: openIngredient(ing),
        ));
      } else if (ing.totalStock <= ing.minStock) {
        final val = ing.totalStock / ing.unit.factor;
        final qty = val == val.roundToDouble()
            ? val.round().toString()
            : val.toStringAsFixed(1);
        final id = 'stock_low_${ing.id}';
        entries.add(_NotifEntry(
          id: id,
          title: 'Stok Menipis',
          subtitle: '${ing.name} tersisa $qty ${ing.unit.label}',
          icon: Icons.warning_amber_rounded,
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFB45309),
          time: _NotificationReadStore.instance.seenAt(id),
          onTap: openIngredient(ing),
        ));
      }

      if (ing.nearestExpiry != null) {
        final exp = DateTime(
          ing.nearestExpiry!.year,
          ing.nearestExpiry!.month,
          ing.nearestExpiry!.day,
        );
        final diffDays = exp.difference(today).inDays;
        if (diffDays <= 3) {
          final id = 'expiry_${ing.id}_$diffDays';
          entries.add(_NotifEntry(
            id: id,
            title: diffDays < 0 ? 'Bahan Kadaluarsa' : 'Mendekati Kadaluarsa',
            subtitle: diffDays < 0
                ? '${ing.name} sudah melewati masa simpan'
                : diffDays == 0
                    ? '${ing.name} kadaluarsa hari ini'
                    : '${ing.name} kadaluarsa $diffDays hari lagi',
            icon: Icons.event_busy_outlined,
            bg: diffDays <= 0
                ? const Color(0xFFFEE2E2)
                : const Color(0xFFFFEDD5),
            fg: diffDays <= 0
                ? const Color(0xFFC62828)
                : const Color(0xFFC2410C),
            time: _NotificationReadStore.instance.seenAt(id),
            onTap: openIngredient(ing),
          ));
        }
      }
    }

    entries.sort((a, b) {
      final ta = a.time;
      final tb = b.time;
      if (ta == null && tb == null) return 0;
      if (ta == null) return 1;
      if (tb == null) return -1;
      return tb.compareTo(ta);
    });

    return entries;
  }

  void _handleBellTap(List<_NotifEntry> entries) {
    final unread = entries
        .where((e) => !_NotificationReadStore.instance.isRead(e.id))
        .toList();
    if (unread.length > 10) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _NotifikasiFullPage(
            role: widget.role,
            buildEntries: _buildEntries,
          ),
        ),
      );
      return;
    }
    _openPopover(entries);
  }

  void _openPopover(List<_NotifEntry> entries) {
    final renderBox = _bellKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final topRightOffset = renderBox.localToGlobal(
      Offset(renderBox.size.width, renderBox.size.height),
      ancestor: overlayBox,
    );
    final screenSize = MediaQuery.of(context).size;
    final screenWidth = screenSize.width;
    final topOffset = topRightOffset.dy + 8;
    final isTablet = KasirAdaptive.of(context).isTablet;
    final panelWidth =
        math.min(isTablet ? 420.0 : 380.0, screenWidth - 28.0);
    final maxPanelHeight = math.min(480.0, screenSize.height * 0.62);
    final leftInset = isTablet
        ? (topRightOffset.dx - panelWidth)
            .clamp(16.0, screenWidth - panelWidth - 16.0)
        : (screenWidth - panelWidth) / 2;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup notifikasi',
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 160),
      pageBuilder: (dialogCtx, anim, secondaryAnim) {
        return Stack(
          children: [
            Positioned(
              top: topOffset,
              left: leftInset,
              width: panelWidth,
              child: Material(
                color: Colors.white,
                elevation: 10,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: ListenableBuilder(
                  listenable: _NotificationReadStore.instance,
                  builder: (context, _) {
                    final readStore = _NotificationReadStore.instance;
                    final activeEntries =
                        entries.where((e) => !readStore.isRead(e.id)).toList();
                    final unreadCount = activeEntries.length;
                    return ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxPanelHeight),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFAF6F0),
                              border: Border(
                                bottom: BorderSide(color: Color(0xFFEAE2D6)),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  'Notifikasi',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF4A2E14),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: unreadCount == 0
                                        ? const Color(0xFFE5DED4)
                                        : const Color(0xFFC62828),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$unreadCount',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: unreadCount == 0
                                          ? const Color(0xFF6B5B4D)
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (unreadCount > 0)
                                  TextButton(
                                    onPressed: () => readStore.markAllRead(
                                      activeEntries.map((e) => e.id),
                                    ),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      'Tandai dibaca',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF8A5A00),
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => Navigator.pop(dialogCtx),
                                  borderRadius: BorderRadius.circular(14),
                                  child: const Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                      color: Color(0xFF7A6855),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (activeEntries.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                  vertical: 34, horizontal: 20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: Color(0xFFFFEAD8),
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(14)),
                                      ),
                                      child: Icon(
                                        Icons.notifications_none_rounded,
                                        size: 24,
                                        color: KP.brown,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Belum ada notifikasi',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: KP.ink,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Flexible(
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                shrinkWrap: true,
                                itemCount: activeEntries.length,
                                separatorBuilder: (_, __) => const Divider(
                                  height: 1,
                                  color: Color(0xFFF0E9DF),
                                ),
                                itemBuilder: (_, i) {
                                  final item = activeEntries[i];
                                  return InkWell(
                                    onTap: () {
                                      readStore.markRead(item.id);
                                      if (item.onTap != null) {
                                        Navigator.pop(dialogCtx);
                                        item.onTap!();
                                      }
                                    },
                                    child: Container(
                                      color: const Color(0xFFFFFBF4),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 14),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: item.bg,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                              item.icon,
                                              size: 21,
                                              color: item.fg,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  item.title,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w700,
                                                    color: Color(0xFF4A2E14),
                                                    height: 1.3,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  item.subtitle,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Color(0xFF6E5D4F),
                                                    height: 1.35,
                                                  ),
                                                ),
                                                if (item.time != null) ...[
                                                  const SizedBox(height: 5),
                                                  StreamBuilder<int>(
                                                    stream: Stream.periodic(
                                                      const Duration(seconds: 30),
                                                      (i) => i,
                                                    ),
                                                    builder: (_, __) => Text(
                                                      _formatNotifTime(item.time),
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color:
                                                            Color(0xFF968574),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          if (item.onTap != null)
                                            const Padding(
                                              padding:
                                                  EdgeInsets.only(left: 8, top: 10),
                                              child: Icon(
                                                Icons.chevron_right_rounded,
                                                size: 20,
                                                color: Color(0xFFA69888),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (context, anim, secondaryAnim, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Ingredient>>(
      stream: IngredientService.instance.watchAll(),
      builder: (context, ingSnap) {
        return StreamBuilder<List<OpnameSession>>(
          stream: OpnameService.instance.watchAll(),
          builder: (context, opSnap) {
            return StreamBuilder<List<RestockRequest>>(
              stream: RestockService.instance.watchAll(),
              builder: (context, reqSnap) {
                final entries = _buildEntries(
                  context,
                  ingSnap.data ?? const [],
                  opSnap.data ?? const [],
                  reqSnap.data ?? const [],
                );

                return ListenableBuilder(
                  listenable: _NotificationReadStore.instance,
                  builder: (context, _) {
                    final unreadCount = entries
                        .where((e) => !_NotificationReadStore.instance.isRead(e.id))
                        .length;
                    return InkWell(
                      key: _bellKey,
                      onTap: widget.onTapOverride ?? () => _handleBellTap(entries),
                      customBorder: const CircleBorder(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: widget.size,
                            height: widget.size,
                            decoration: BoxDecoration(
                              color: widget.backgroundColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: widget.borderColor,
                                width: 1.2,
                              ),
                              boxShadow: widget.boxShadow,
                            ),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              color: widget.iconColor,
                              size: widget.iconSize,
                            ),
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: -1,
                              top: -1,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1),
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC62828),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _NotifikasiFullPage extends StatelessWidget {
  final NotificationRole role;
  final List<_NotifEntry> Function(
    BuildContext context,
    List<Ingredient> ingredients,
    List<OpnameSession> opnames,
    List<RestockRequest> requests,
  ) buildEntries;

  const _NotifikasiFullPage({
    required this.role,
    required this.buildEntries,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: StreamBuilder<List<Ingredient>>(
        stream: IngredientService.instance.watchAll(),
        builder: (context, ingSnap) {
          return StreamBuilder<List<OpnameSession>>(
            stream: OpnameService.instance.watchAll(),
            builder: (context, opSnap) {
              return StreamBuilder<List<RestockRequest>>(
                stream: RestockService.instance.watchAll(),
                builder: (context, reqSnap) {
                  final allEntries = buildEntries(
                    context,
                    ingSnap.data ?? const [],
                    opSnap.data ?? const [],
                    reqSnap.data ?? const [],
                  );
                  return ListenableBuilder(
                    listenable: _NotificationReadStore.instance,
                    builder: (context, _) {
                      final readStore = _NotificationReadStore.instance;
                      final active = allEntries
                          .where((e) => !readStore.isRead(e.id))
                          .toList();

                      return Column(
                        children: [
                          KitchenTopBar(
                            title: 'Notifikasi (${active.length})',
                            trailing: active.isEmpty
                                ? null
                                : GestureDetector(
                                    onTap: () => readStore.markAllRead(
                                      active.map((e) => e.id),
                                    ),
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: KP.navy
                                                .withValues(alpha: 0.22),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.done_all_rounded,
                                        color: KP.navy,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                          ),
                          Expanded(
                            child: active.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 20, vertical: 24),
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      child: AppEmptyState(
                                        icon: Icons.notifications_none_rounded,
                                        title: 'Belum ada notifikasi',
                                        subtitle: '',
                                      ),
                                    ),
                                  )
                                : AdaptiveCenteredPane(
                                    maxWidth: 680,
                                    child: ListView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                          20, 16, 20, 24),
                                      itemCount: active.length,
                                      itemBuilder: (context, i) {
                                        final item = active[i];
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 10),
                                          child: Material(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                              onTap: () {
                                                readStore.markRead(item.id);
                                                if (item.onTap != null) {
                                                  item.onTap!();
                                                }
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(16),
                                                decoration: kCardDecoration(),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Container(
                                                      width: 44,
                                                      height: 44,
                                                      decoration: BoxDecoration(
                                                        color: item.bg,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12),
                                                      ),
                                                      child: Icon(
                                                        item.icon,
                                                        size: 22,
                                                        color: item.fg,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 14),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            item.title,
                                                            style: ks(
                                                              14.5,
                                                              w: FontWeight.w700,
                                                              c: KP.ink,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 3),
                                                          Text(
                                                            item.subtitle,
                                                            style: ks(
                                                              13,
                                                              c: KP.inkSoft,
                                                            ),
                                                          ),
                                                          if (item.time !=
                                                              null) ...[
                                                            const SizedBox(
                                                                height: 5),
                                                            StreamBuilder<int>(
                                                              stream: Stream
                                                                  .periodic(
                                                                const Duration(
                                                                    seconds:
                                                                        30),
                                                                (i) => i,
                                                              ),
                                                              builder: (_,
                                                                      __) =>
                                                                  Text(
                                                                _formatNotifTime(
                                                                    item.time),
                                                                style: ks(
                                                                  11.5,
                                                                  w: FontWeight
                                                                      .w500,
                                                                  c: const Color(
                                                                      0xFF968574),
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ],
                                                      ),
                                                    ),
                                                    if (item.onTap != null)
                                                      const Padding(
                                                        padding:
                                                            EdgeInsets.only(
                                                                left: 8,
                                                                top: 10),
                                                        child: Icon(
                                                          Icons
                                                              .chevron_right_rounded,
                                                          size: 20,
                                                          color: KP.inkSoft,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                          ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

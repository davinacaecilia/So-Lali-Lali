import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../constants/ingredient_options.dart' show cloudinaryResize, unitByKey;
import '../models/ingredient.dart' show Ingredient;
import '../models/waste_data.dart' show WasteItem;
import '../services/ingredient_service.dart';
import '../services/receipt_service.dart';
import '../services/transaction_service.dart';
import '../services/waste_service.dart';
import 'aktivitas/aktivitas_common.dart' show akWaktu, akTanggalPendek;

import '../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar;
import '../kitchen/kitchen_inventory.dart' show ikonKategoriBahan;
import '../kitchen/kitchen_widgets.dart' show BahanIcon;
import '../widgets/adaptive_layout.dart';
import '../kitchen/kitchen_model.dart' show KitchenStore, RestockStatus;
import '../models/opname_data.dart' show OpnameSession, OpnameStatus;
import '../models/purchase_order.dart' show PoStatus;
import '../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../services/opname_service.dart';
import '../services/po_service.dart';
import 'aktivitas/aktivitas_page.dart';
import 'partials/bottom_nav.dart';
import 'partials/colors.dart';

// ============================ DATA PERGERAKAN (dibaca dari backend) ============================
const _kMasukColor = Color(0xFFE39B2A);
const _kKeluarColor = Color(0xFF8B3A0A);

class _Gerak {
  final String nama;
  final String sumber;
  final String qty; // sudah berformat, mis. "+20 kg"
  final DateTime at;
  final bool masuk;
  final String ingredientId;
  final int base; // jumlah satuan dasar (positif)
  final String unitKey;
  final String? photoUrl;
  final String categoryKey;
  const _Gerak(this.nama, this.sumber, this.qty, this.at, this.masuk,
      this.ingredientId, this.base, this.unitKey, this.photoUrl,
      [this.categoryKey = 'lainnya']);

  String get waktu => akWaktu(at);
}

String _fmtQty(int base, String unitKey, {String sign = ''}) {
  final u = unitByKey(unitKey);
  final v = base / u.factor;
  final t = v == v.roundToDouble()
      ? v.round().toString()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return '$sign$t ${u.label}';
}

/// Gabungkan semua sumber pergerakan stok, terbaru dulu.
List<_Gerak> _susunGerakan({
  required Map<String, Ingredient> ing,
  required List<WasteItem> waste,
  required List<OpnameSession> sesi,
  required List<QueryDocumentSnapshot<Map<String, dynamic>>> trx,
}) {
  final out = <_Gerak>[];

  // Masuk: penerimaan barang dari Purchase Order.
  for (final po in PoService.instance.orders) {
    for (final r in ReceiptService.instance.of(po.code)) {
      for (final l in r.items) {
        if (l.received <= 0) continue;
        final i = ing[l.ingredientId];
        final base = i == null ? l.received.round() : (l.received * i.unit.factor).round();
        out.add(_Gerak(
          l.name,
          po.code,
          i == null ? '+${l.received} ${l.unit}' : _fmtQty(base, i.unitKey, sign: '+'),
          r.createdAt,
          true,
          l.ingredientId,
          base,
          i?.unitKey ?? 'pcs',
          i?.photoUrl,
          i?.categoryKey ?? 'lainnya',
        ));
      }
    }
  }

  // Waste: keluar.
  for (final w in waste) {
    out.add(_Gerak(
      w.ingredientName,
      'Waste · ${w.reason}',
      _fmtQty(w.quantity, w.unitKey, sign: '-'),
      w.createdAt,
      false,
      w.ingredientId,
      w.quantity,
      w.unitKey,
      ing[w.ingredientId]?.photoUrl,
      ing[w.ingredientId]?.categoryKey ?? w.categoryKey,
    ));
  }

  // Variance opname yang sudah disetujui.
  for (final s in sesi) {
    if (s.status != OpnameStatus.selesai) continue;
    final at = s.reviewedAt ?? s.submittedAt ?? s.endDate;
    for (final it in s.items) {
      if (!it.isCounted || it.diff == 0) continue;
      out.add(_Gerak(
        it.name,
        'Variance',
        it.formatQty(it.diff, withSign: true),
        at,
        it.diff > 0,
        it.ingredientId,
        it.diff.abs(),
        it.unitKey,
        ing[it.ingredientId]?.photoUrl,
        ing[it.ingredientId]?.categoryKey ?? it.categoryKey,
      ));
    }
  }

  // Transaksi: bahan terpakai (stockUsage).
  for (final d in trx) {
    final data = d.data();
    final at = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    for (final e in (data['stockUsage'] as List? ?? const [])) {
      if (e is! Map) continue;
      final id = (e['ingredientId'] ?? '') as String;
      final base = ((e['qty'] as num?) ?? 0).toInt();
      if (base <= 0) continue;
      final unitKey = ing[id]?.unitKey ?? 'pcs';
      out.add(_Gerak(
          (e['name'] ?? '') as String,
          '${data['code'] ?? ''}',
          _fmtQty(base, unitKey, sign: '-'),
          at,
          false,
          id,
          base,
          unitKey,
          ing[id]?.photoUrl,
          ing[id]?.categoryKey ?? 'lainnya'));
    }
  }

  out.sort((a, b) => b.at.compareTo(a.at));
  return out;
}

class _TopItem {
  final String nama;
  final String qty;
  final double ratio;
  const _TopItem(this.nama, this.qty, this.ratio);
}

// ============================ PAGE ============================
class DashboardOwnerPage extends StatefulWidget {
  const DashboardOwnerPage({super.key});

  @override
  State<DashboardOwnerPage> createState() => _DashboardOwnerPageState();
}

class _DashboardOwnerPageState extends State<DashboardOwnerPage> {
  int _navIndex = 0;
  int _filterGerak = 0; // 0 Semua, 1 Masuk, 2 Keluar
  final GlobalKey _weeklyInfoKey = GlobalKey();
  final List<StreamSubscription> _subs = [];
  Map<String, Ingredient> _ing = {};
  List<WasteItem> _waste = const [];
  List<OpnameSession> _sesi = const [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _trx = const [];

  @override
  void initState() {
    super.initState();
    void on<T>(Stream<T> st, void Function(T) f) =>
        _subs.add(st.listen((v) { if (mounted) setState(() => f(v)); }, onError: (_) {}));
    on(IngredientService.instance.watchAll(),
        (List<Ingredient> l) => _ing = {for (final i in l) i.id: i});
    on(WasteService.instance.watchAll(), (List<WasteItem> l) => _waste = l);
    on(OpnameService.instance.watchAll(), (List<OpnameSession> l) => _sesi = l);
    on(TransactionService.instance.watchRecent(),
        (List<QueryDocumentSnapshot<Map<String, dynamic>>> l) => _trx = l);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  DateTime get _awalMinggu {
    final n = DateTime.now();
    final d = DateTime(n.year, n.month, n.day);
    return d.subtract(Duration(days: d.weekday - 1)); // Senin
  }

  List<_Gerak> _mingguIni(List<_Gerak> all) {
    final a = _awalMinggu;
    return all.where((g) => !g.at.isBefore(a)).toList();
  }

  /// (jumlah masuk, jumlah keluar) per hari Senin..Minggu.
  List<(int, int)> _hitungHarian(List<_Gerak> week) {
    final a = _awalMinggu;
    final r = List.generate(7, (_) => [0, 0]);
    for (final g in week) {
      final i = DateTime(g.at.year, g.at.month, g.at.day).difference(a).inDays;
      if (i < 0 || i > 6) continue;
      r[i][g.masuk ? 0 : 1]++;
    }
    return [for (final x in r) (x[0], x[1])];
  }

  List<_TopItem> _topTerpakai(List<_Gerak> week) {
    final m = <String, _Gerak>{};
    final tot = <String, int>{};
    for (final g in week.where((g) => !g.masuk)) {
      final k = g.ingredientId.isNotEmpty ? g.ingredientId : g.nama;
      m[k] = g;
      tot[k] = (tot[k] ?? 0) + g.base;
    }
    final keys = tot.keys.toList()..sort((a, b) => tot[b]!.compareTo(tot[a]!));
    final top = keys.take(5).toList();
    if (top.isEmpty) return const [];
    final max = tot[top.first]!;
    return [
      for (final k in top)
        _TopItem(m[k]!.nama, _fmtQty(tot[k]!, m[k]!.unitKey), tot[k]! / max),
    ];
  }

  void _showWeeklyPopover() {
    final box = _weeklyInfoKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final pos = box.localToGlobal(Offset.zero);
    final size = box.size;
    final screenW = MediaQuery.sizeOf(context).width;
    const popW = 280.0;
    final left = (pos.dx - 16).clamp(16.0, screenW - popW - 16.0);
    final top = pos.dy + size.height + 6;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup info',
      barrierColor: Colors.transparent,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 160),
      pageBuilder: (ctx, _, __) => Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            width: popW,
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: KP.line),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Text.rich(
                  TextSpan(
                    style: ks(12.5, w: FontWeight.w400, c: KP.inkSoft, h: 1.5),
                    children: [
                      const TextSpan(
                        text:
                            'Jumlah kali aktivitas pergerakan stok per hari:\n• ',
                      ),
                      TextSpan(
                        text: 'Masuk',
                        style: ks(12.5, w: FontWeight.w700, c: KP.brown, h: 1.5),
                      ),
                      const TextSpan(
                        text: ': penerimaan PO & selisih lebih Opname.\n• ',
                      ),
                      TextSpan(
                        text: 'Keluar',
                        style: ks(12.5, w: FontWeight.w700, c: KP.brown, h: 1.5),
                      ),
                      const TextSpan(
                        text: ': Transaksi Kasir, Waste & selisih kurang Opname.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: (_, anim, __, child) => FadeTransition(
        opacity: anim,
        child: child,
      ),
    );
  }

  void _lihatAktivitas() => Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AktivitasPage(),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    return OwnerPageScaffold(
      currentIndex: _navIndex,
      onTabTap: (i) => setState(() => _navIndex = i),
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([PoService.instance, KitchenStore.instance, ReceiptService.instance]),
        builder: (context, _) {
          final nReq = KitchenStore.instance.requests
              .where((r) => r.status == RestockStatus.menunggu)
              .length;
          final nPo = PoService.instance.orders
              .where((o) => o.status == PoStatus.menunggu)
              .length;
          final nOp = _sesi.where((s) => s.status == OpnameStatus.menunggu).length;
          final all = _susunGerakan(ing: _ing, waste: _waste, sesi: _sesi, trx: _trx);
          final list = all
              .where((g) => _filterGerak == 0 || g.masuk == (_filterGerak == 1))
              .take(5)
              .toList();
          final week = _mingguIni(all);

          final approvalCard = _ApprovalCard(
            request: nReq,
            po: nPo,
            opname: nOp,
            onTap: _lihatAktivitas,
          );
          final weeklyHeader = _SectionTitle(
            'Ringkasan Mingguan',
            infoKey: _weeklyInfoKey,
            onInfo: _showWeeklyPopover,
          );
          final weeklyChart = _WeeklyChart(data: _hitungHarian(week));
          final topUsedCard = _TopUsedCard(rows: _topTerpakai(week));
          final pergerakanHeader = _SectionTitle(
            'Rincian Pergerakan',
            action: 'Lihat Semua',
            onAction: () => Navigator.push(
              context,
              slideFromRightRoute(RincianPergerakanPage(items: all)),
            ),
          );
          final filterChips = _FilterChips(
            selected: _filterGerak,
            onChanged: (i) => setState(() => _filterGerak = i),
          );
          final gerakCard = _GerakCard(items: list);

          if (layout.isTablet) {
            final padH = layout.horizontalPadding;
            final bottomPad = 24.0 + OwnerBottomNav.clearance(context);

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
                          approvalCard,
                          const SizedBox(height: 20),
                          topUsedCard,
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 7,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          weeklyHeader,
                          const SizedBox(height: 12),
                          weeklyChart,
                          const SizedBox(height: 24),
                          pergerakanHeader,
                          const SizedBox(height: 12),
                          filterChips,
                          const SizedBox(height: 12),
                          gerakCard,
                        ],
                      ),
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
                  approvalCard,
                  const SizedBox(height: 24),
                  weeklyHeader,
                  const SizedBox(height: 12),
                  AdaptiveSplitRow(
                    leftFlex: 6,
                    rightFlex: 5,
                    minWidthForRow: 540,
                    left: weeklyChart,
                    right: topUsedCard,
                  ),
                  const SizedBox(height: 24),
                  pergerakanHeader,
                  const SizedBox(height: 12),
                  filterChips,
                  const SizedBox(height: 12),
                  gerakCard,
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                16, 20, 16, 36 + OwnerBottomNav.clearance(context)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                approvalCard,
                const SizedBox(height: 24),
                weeklyHeader,
                const SizedBox(height: 12),
                weeklyChart,
                const SizedBox(height: 16),
                topUsedCard,
                const SizedBox(height: 24),
                pergerakanHeader,
                const SizedBox(height: 12),
                filterChips,
                const SizedBox(height: 12),
                gerakCard,
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================ KOMPONEN ============================
BoxDecoration _dashCardDeco() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: KP.line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    );

class _SectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onInfo;
  final GlobalKey? infoKey;
  const _SectionTitle(
    this.text, {
    this.action,
    this.onAction,
    this.onInfo,
    this.infoKey,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: KP.orange,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: ks(16, w: FontWeight.w600, c: KP.ink),
        ),
        if (onInfo != null) ...[
          const SizedBox(width: 6),
          GestureDetector(
            key: infoKey,
            onTap: onInfo,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: KP.inkSoft,
              ),
            ),
          ),
        ],
        const Spacer(),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Text(
              action!,
              style: ks(13.5, w: FontWeight.w600, c: KP.brown),
            ),
          ),
      ],
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  final int request, po, opname;
  final VoidCallback onTap;
  const _ApprovalCard({
    required this.request,
    required this.po,
    required this.opname,
    required this.onTap,
  });

  Widget _chip(int count, String label) {
    final active = count > 0;
    return Expanded(
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? Colors.white.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.25),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$count $label',
            maxLines: 1,
            style: ks(
              11.5,
              w: active ? FontWeight.w700 : FontWeight.w500,
              c: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = request + po + opname;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.brown,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$total',
                      style: ks(36, w: FontWeight.w700, c: Colors.white, h: 1.05)
                          .copyWith(fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'menunggu persetujuan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(15.5, w: FontWeight.w600, c: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _chip(request, 'Request'),
              const SizedBox(width: 8),
              _chip(po, 'PO'),
              const SizedBox(width: 8),
              _chip(opname, 'Opname'),
            ],
          ),
          const SizedBox(height: 14),
          Material(
            color: KP.orange,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                height: 44,
                alignment: Alignment.center,
                child: Text(
                  'Lihat Aktivitas',
                  style: ks(14.5, w: FontWeight.w700, c: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyChart extends StatefulWidget {
  final List<(int, int)> data; // (masuk, keluar) Senin..Minggu
  const _WeeklyChart({required this.data});

  @override
  State<_WeeklyChart> createState() => _WeeklyChartState();
}

class _WeeklyChartState extends State<_WeeklyChart> {
  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const double _h = 136;
  int? _selectedDay;

  Widget _legend(Color c, String t) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(t, style: ks(12, w: FontWeight.w500, c: KP.inkSoft)),
        ],
      );

  int get _niceMax {
    var m = 0;
    for (final d in widget.data) {
      if (d.$1 > m) m = d.$1;
      if (d.$2 > m) m = d.$2;
    }
    if (m <= 3) return 3;
    return ((m + 2) ~/ 3) * 3;
  }

  Widget _bar(Color c, int count, int maxVal, double anim, bool isToday) {
    final hasValue = count > 0;
    final rawH = hasValue ? (_h * (count / maxVal) * anim) : 3.0;
    final barH = hasValue ? rawH.clamp(6.0, _h) : 3.0;
    return Container(
      width: 12,
      height: barH,
      decoration: BoxDecoration(
        color: hasValue
            ? (isToday ? c : c.withValues(alpha: 0.78))
            : KP.line,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayIdx = DateTime.now().weekday - 1;
    final activeIdx = _selectedDay ?? todayIdx;
    final activeData = widget.data[activeIdx];
    final maxVal = _niceMax;
    final yTicks = [maxVal, (maxVal * 2) ~/ 3, maxVal ~/ 3, 0];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _dashCardDeco(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_hari[activeIdx]}: Masuk ${activeData.$1} · Keluar ${activeData.$2}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ks(12, w: FontWeight.w500, c: KP.inkSoft),
                ),
              ),
              const SizedBox(width: 8),
              _legend(_kMasukColor, 'Masuk'),
              const SizedBox(width: 12),
              _legend(_kKeluarColor, 'Keluar'),
            ],
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (context, anim, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  height: _h,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final tick in yTicks)
                        Text(
                          '$tick',
                          style: ks(11, w: FontWeight.w500, c: KP.inkSoft, h: 1.0)
                              .copyWith(fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ]),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Stack(
                    children: [
                      // Garis grid tipis + baseline
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        height: _h,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (int g = 0; g < 4; g++)
                              Container(
                                height: 1,
                                color: g == 3
                                    ? KP.line
                                    : KP.line.withValues(alpha: 0.45),
                              ),
                          ],
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (int i = 0; i < _hari.length; i++)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _selectedDay = i),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    SizedBox(
                                      height: _h,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          _bar(_kMasukColor, widget.data[i].$1,
                                              maxVal, anim, i == todayIdx),
                                          const SizedBox(width: 4),
                                          _bar(_kKeluarColor, widget.data[i].$2,
                                              maxVal, anim, i == todayIdx),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 5, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: i == todayIdx
                                            ? KP.cream
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        _hari[i],
                                        style: ks(
                                          12,
                                          w: i == todayIdx
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          c: i == todayIdx
                                              ? KP.brown
                                              : KP.inkSoft,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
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
}

class _TopUsedCard extends StatelessWidget {
  final List<_TopItem> rows;
  const _TopUsedCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _dashCardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Paling Banyak Terpakai Minggu Ini',
            style: ks(15, w: FontWeight.w600, c: KP.ink),
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada pemakaian minggu ini',
                style: ks(13, w: FontWeight.w400, c: KP.inkSoft),
              ),
            ),
          for (int i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == 0 ? KP.cream : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: ks(
                        12,
                        w: i == 0 ? FontWeight.w600 : FontWeight.w500,
                        c: i == 0 ? KP.brown : KP.inkSoft,
                      ).copyWith(fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: Text(
                      rows[i].nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(13.5, w: FontWeight.w500, c: KP.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: rows[i].ratio > 0
                            ? rows[i].ratio.clamp(0.12, 1.0)
                            : 0.0,
                        minHeight: 6,
                        backgroundColor: KP.cream,
                        valueColor: const AlwaysStoppedAnimation(KP.orange),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 76,
                    child: Text(
                      rows[i].qty,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(13, w: FontWeight.w600, c: KP.ink).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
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

class _FilterChips extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _FilterChips({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const labels = ['Semua', 'Masuk', 'Keluar'];
    return Row(children: [
      for (int i = 0; i < labels.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == selected ? AppColors.barDark : AppColors.filterRowBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(labels[i],
                  style: ks(14,
                      w: FontWeight.w600, c: i == selected ? Colors.white : KP.brown)),
            ),
          ),
        ),
      ],
    ]);
  }
}

class _GerakThumb extends StatelessWidget {
  final String? photoUrl;
  final String categoryKey;
  final double size;
  final double radius;
  final Color bg;
  final Color iconColor;
  const _GerakThumb(
    this.photoUrl, {
    this.categoryKey = 'lainnya',
    this.size = 44,
    this.radius = 12,
    this.bg = KP.cream,
    this.iconColor = KP.brown,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = BahanIcon(
      ikonKategoriBahan(categoryKey),
      size: size,
      bg: bg,
    );
    final url = photoUrl;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: (url == null || url.isEmpty)
          ? fallback
          : Image.network(
              cloudinaryResize(url, width: 120, height: 120),
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : fallback,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}

class _GerakRow extends StatelessWidget {
  final _Gerak g;
  const _GerakRow(this.g);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        _GerakThumb(g.photoUrl, categoryKey: g.categoryKey),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ks(14, w: FontWeight.w600, c: KP.ink)),
            const SizedBox(height: 2),
            Text(g.sumber,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ks(12, w: FontWeight.w400, c: KP.inkSoft)),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(g.qty,
              style: ks(14,
                  w: FontWeight.w600,
                  c: g.masuk ? AppColors.green : AppColors.red)
                  .copyWith(fontFeatures: const [
                FontFeature.tabularFigures(),
              ])),
          const SizedBox(height: 2),
          Text(g.waktu, style: ks(12, w: FontWeight.w400, c: KP.inkSoft)),
        ]),
      ]),
    );
  }
}

class _GerakCard extends StatelessWidget {
  final List<_Gerak> items;
  const _GerakCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: _dashCardDeco(),
      child: items.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                  child: Text('Belum ada pergerakan',
                      style: ks(13, w: FontWeight.w400, c: KP.inkSoft))),
            )
          : Column(children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: KP.line),
                _GerakRow(items[i]),
              ],
            ]),
    );
  }
}

// ============================ HALAMAN RINCIAN PERGERAKAN (log, tidak bisa diklik) ============================
class RincianPergerakanPage extends StatefulWidget {
  final List<_Gerak> items;
  const RincianPergerakanPage({super.key, required this.items});

  @override
  State<RincianPergerakanPage> createState() => _RincianPergerakanPageState();
}

class _RincianPergerakanPageState extends State<RincianPergerakanPage> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final list = widget.items
        .where((g) => _filter == 0 || g.masuk == (_filter == 1))
        .toList();
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Rincian Pergerakan'),
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 20, 25, 16),
            child: _FilterChips(selected: _filter, onChanged: (i) => setState(() => _filter = i)),
          ),
          Expanded(
            child: AdaptiveCenteredPane(
              maxWidth: 880,
              child: list.isEmpty
                  ? Center(child: Text('Belum ada pergerakan', style: ks(14, c: KP.inkSoft)))
                  : ListView(
                      padding: EdgeInsets.only(bottom: 16 + MediaQuery.of(context).padding.bottom),
                      children: [
                        for (int i = 0; i < list.length; i++) ...[
                          if (i == 0 || _hariLabel(list[i]) != _hariLabel(list[i - 1]))
                            Padding(
                              padding: EdgeInsets.fromLTRB(25, i == 0 ? 0 : 18, 25, 10),
                              child: Text(_hariLabel(list[i]),
                                  style: ks(17, w: FontWeight.w700, c: KP.ink)),
                            ),
                          _LogTile(list[i]),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

String _hariLabel(_Gerak g) {
  final n = DateTime.now();
  final hariIni = g.at.year == n.year && g.at.month == n.month && g.at.day == n.day;
  return hariIni ? 'Hari Ini' : akTanggalPendek(g.at);
}

// // Baris log: gaya sama dengan daftar staff (tidak bisa diklik).
class _LogTile extends StatelessWidget {
  final _Gerak g;
  const _LogTile(this.g);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
      decoration: const BoxDecoration(
        color: KP.bg,
        border: Border(bottom: BorderSide(color: AppColors.sheetDivider)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _GerakThumb(
          g.photoUrl,
          size: 48,
          radius: 14,
          bg: AppColors.iconBox,
          iconColor: AppColors.warningStatusText,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.nama, style: ks(17, w: FontWeight.w600, c: KP.ink)),
            const SizedBox(height: 2),
            Text(g.sumber, style: ks(13.5, c: AppColors.neutralText)),
            const SizedBox(height: 4),
            Text(g.waktu, style: ks(12, w: FontWeight.w500, c: AppColors.accent)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: g.masuk ? AppColors.safeTagBg : AppColors.exhaustedStatusBg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(g.qty,
              style: ks(12.5,
                  w: FontWeight.w700, c: g.masuk ? AppColors.green : AppColors.red)),
        ),
      ]),
    );
  }
}

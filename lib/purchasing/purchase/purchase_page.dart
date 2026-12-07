import 'package:flutter/material.dart';

import '../../kasir/kasir_model.dart' show formatTanggal;
import '../../kasir/kasir_theme.dart' show ks;
import '../../kasir/kasir_widgets.dart' show showCustomDateRangeDialog;
import '../../kitchen/kitchen_chrome.dart'
    show KP, KitchenSearchField, kCardDecoration;
import '../../kitchen/kitchen_widgets.dart' show RemovableFilterChip;
import '../../kitchen/kitchen_model.dart'
    show KitchenStore, RestockRequest, RestockStatus;
import '../../models/purchase_order.dart';
import '../../services/po_service.dart';
import '../partials/colors.dart';
import '../partials/header.dart';
import '../partials/navbar.dart';
import 'buat_po.dart';
import 'detail_po.dart';
import 'purchase_widgets.dart';

// Filter chip: null = Semua
const List<MapEntry<String, PoStatus?>> _filters = [
  MapEntry('Semua', null),
  MapEntry('Draft', PoStatus.draft),
  MapEntry('Menunggu', PoStatus.menunggu),
  MapEntry('Diproses', PoStatus.diproses),
  MapEntry('Diterima', PoStatus.diterima),
  MapEntry('Ditolak', PoStatus.ditolak),
];

// ============================ PAGE ============================
class PurchasePage extends StatefulWidget {
  final PoStatus? initialFilter;

  const PurchasePage({super.key, this.initialFilter});

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

class _PurchasePageState extends State<PurchasePage> {
  late int _selectedFilter;
  String _query = '';
  DateTimeRange? _range;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final res = await showCustomDateRangeDialog(
      context,
      initial: _range,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
    );
    if (res != null) setState(() => _range = res);
  }

  bool _cocokTanggal(DateTime t) {
    if (_range == null) return true;
    final mulai = DateTime(_range!.start.year, _range!.start.month, _range!.start.day);
    final akhir = DateTime(_range!.end.year, _range!.end.month, _range!.end.day)
        .add(const Duration(days: 1));
    return !t.isBefore(mulai) && t.isBefore(akhir);
  }

  @override
  void initState() {
    super.initState();
    final idx = widget.initialFilter == null
        ? 0
        : _filters.indexWhere((e) => e.value == widget.initialFilter);
    _selectedFilter = idx >= 0 ? idx : 0;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable:
            Listenable.merge([PoService.instance, KitchenStore.instance]),
        builder: (context, _) => _body(context),
      );

  void _openBuatPoManual() {
    Navigator.push(
      context,
      slideFromRightRoute(const BuatPoPage.manual()),
    );
  }

  void _openRequest(RestockRequest request) =>
      _openRequestRestock(context, request);

  Widget _body(BuildContext context) {
    final PoStatus? filter = _filters[_selectedFilter].value;
    final q = _query.trim().toLowerCase();

    final List<PurchaseOrder> items = PoService.instance.orders
        .where((e) => filter == null || e.status == filter)
        .where((e) => _cocokTanggal(e.createdAt))
        .where((e) =>
            q.isEmpty ||
            e.code.toLowerCase().contains(q) ||
            e.supplier.toLowerCase().contains(q))
        .toList();

    final requests = KitchenStore.instance.requests
        .where(
            (r) => PoService.instance.statusEfektif(r) == RestockStatus.diproses)
        .where((r) => PoService.instance.butuhPo(r))
        .where((r) => q.isEmpty || r.kode.toLowerCase().contains(q))
        .toList();
    final visibleRequests =
        requests.length > 5 ? requests.take(5).toList() : requests;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: KitchenSearchField(
                          hint: 'Cari nomor PO atau supplier',
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Material(
                        color: _range != null ? KP.cream : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          onTap: _pickRange,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: _range != null
                                ? BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: KP.orange),
                                  )
                                : kCardDecoration(),
                            child: Icon(
                              Icons.calendar_month_rounded,
                              color: _range != null ? KP.orange : KP.brown,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_range != null) ...[
                    const SizedBox(height: 10),
                    RemovableFilterChip(
                      label:
                          '${formatTanggal(_range!.start)} - ${formatTanggal(_range!.end)}',
                      onRemove: () => setState(() => _range = null),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // ---------- BAGIAN 1: PERLU DIBUATKAN PO ----------
                  _SectionHeader(
                    title: 'Perlu dibuatkan PO',
                    badgeCount: requests.length,
                    trailing: requests.length > 5
                        ? TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              slideFromRightRoute(
                                const SemuaRequestRestockPage(),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 36),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Lihat semua',
                              style: ks(13, w: FontWeight.w700, c: KP.navy),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  if (visibleRequests.isEmpty)
                    const _SectionEmpty(
                      text: 'Semua request restock sudah dibuatkan PO.',
                    )
                  else
                    for (final r in visibleRequests) ...[
                      RequestCard(
                        code: r.kode,
                        doneCount: r.items
                            .where((it) =>
                                PoService.instance
                                    .supplierUntuk(r.kode, it.bahan.nama) !=
                                null)
                            .length,
                        totalCount: r.items.length,
                        onTap: () => _openRequest(r),
                      ),
                      const SizedBox(height: 12),
                    ],
                  const SizedBox(height: 16),

                  // ---------- BAGIAN 2: PURCHASE ORDER ----------
                  _SectionHeader(
                    title: 'Purchase Order',
                    trailing: Tooltip(
                      message: 'Buat PO baru',
                      child: Material(
                        color: kPurchaseAccent,
                        borderRadius:
                            BorderRadius.circular(PurchaseTokens.buttonRadius),
                        child: InkWell(
                          onTap: _openBuatPoManual,
                          borderRadius: BorderRadius.circular(
                              PurchaseTokens.buttonRadius),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 24,
                              semanticLabel: 'Buat PO baru',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _FilterChips(
                    selected: _selectedFilter,
                    onChanged: (i) => setState(() => _selectedFilter = i),
                  ),
                  const SizedBox(height: 12),
                  if (items.isEmpty)
                    _SectionEmpty(
                      text:
                          'Belum ada Purchase Order. Buat PO dari request di atas.',
                      actionLabel: 'Buat PO',
                      onAction: _openBuatPoManual,
                    )
                  else
                    for (final po in items) ...[
                      PoCard(
                        po: po,
                        onTap: () => Navigator.push(
                          context,
                          slideFromRightRoute(DetailPoPage(po: po)),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
          const AppBottomNav(currentIndex: 2),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? badgeCount;
  final Widget? trailing;

  const _SectionHeader({
    required this.title,
    this.badgeCount,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: kPurchaseAccent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: [
              Text(
                title,
                style: ks(17, w: FontWeight.w700, c: KP.navy),
              ),
              if (badgeCount != null && badgeCount! > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: ks(12, w: FontWeight.w700, c: KP.brown),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _SectionEmpty extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionEmpty({
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: PurchaseTokens.card(),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: ks(13, w: FontWeight.w400, c: KP.inkSoft, h: 1.4),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: ks(13, w: FontWeight.w700, c: kPurchaseAccent),
              ),
            ),
          ],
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
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final bool active = i == selected;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: Duration(
                milliseconds: MediaQuery.of(context).disableAnimations ? 0 : 200,
              ),
              curve: PurchaseTokens.ease,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: active ? KP.navy : Colors.white,
                borderRadius: BorderRadius.circular(PurchaseTokens.pillRadius),
                border: Border.all(
                  color: active ? KP.navy : KP.line,
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _filters[i].key,
                style: ks(
                  13,
                  w: FontWeight.w600,
                  c: active ? Colors.white : KP.ink,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

void _openRequestRestock(BuildContext context, RestockRequest request) {
  final store = PoService.instance;
  Navigator.push(
    context,
    slideFromRightRoute(
      BuatPoPage.dariRequest(
        requestCode: request.kode,
        items: [
          for (final it in request.items)
            BuatPoItem(
              ingredientId: it.bahan.id,
              name: it.bahan.nama,
              qty: it.jumlah,
              unit: it.bahan.satuan,
              sudahPo: store.supplierUntuk(request.kode, it.bahan.nama) != null,
              supplier: store.supplierUntuk(request.kode, it.bahan.nama),
            ),
        ],
      ),
    ),
  );
}

/// Halaman daftar lengkap Request Restock yang perlu dibuatkan PO.
class SemuaRequestRestockPage extends StatefulWidget {
  const SemuaRequestRestockPage({super.key});

  @override
  State<SemuaRequestRestockPage> createState() =>
      _SemuaRequestRestockPageState();
}

class _SemuaRequestRestockPageState extends State<SemuaRequestRestockPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: KP.line)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 8),
                child: Row(
                  children: [
                    Semantics(
                      label: 'Kembali',
                      button: true,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(22),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: KP.navy,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Semua request restock',
                        style: ks(18, w: FontWeight.w700, c: KP.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable:
                  Listenable.merge([PoService.instance, KitchenStore.instance]),
              builder: (context, _) {
                final q = _query.trim().toLowerCase();
                final requests = KitchenStore.instance.requests
                    .where((r) =>
                        PoService.instance.statusEfektif(r) ==
                        RestockStatus.diproses)
                    .where((r) => PoService.instance.butuhPo(r))
                    .where((r) => q.isEmpty || r.kode.toLowerCase().contains(q))
                    .toList();

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    16,
                    20,
                    MediaQuery.paddingOf(context).bottom + 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KitchenSearchField(
                        hint: 'Cari kode request restock',
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 16),
                      if (requests.isEmpty)
                        const _SectionEmpty(
                          text: 'Tidak ada request restock yang perlu dibuatkan PO.',
                        )
                      else
                        for (final r in requests) ...[
                          RequestCard(
                            code: r.kode,
                            doneCount: r.items
                                .where((it) =>
                                    PoService.instance
                                        .supplierUntuk(r.kode, it.bahan.nama) !=
                                    null)
                                .length,
                            totalCount: r.items.length,
                            onTap: () => _openRequestRestock(context, r),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

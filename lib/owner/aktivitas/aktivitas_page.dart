import '../../constants/ingredient_options.dart' show kCategories;
import '../../kitchen/kitchen_chrome.dart' show KP, kCardDecoration;
import '../../kitchen/kitchen_widgets.dart'
    show
        FilterButtonWithBadge,
        FilterChipX,
        FilterSectionLabel,
        FilterSheetFrame,
        PurchaseTokens,
        RemovableFilterChip,
        SortOptionTile;
import '../../kasir/kasir_widgets.dart' show showCustomDateRangeDialog;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../partials/bottom_nav.dart';
import '../partials/colors.dart';
import '../../widgets/adaptive_layout.dart';
import '../../purchasing/purchase/purchase_widgets.dart'
    show PurchaseStatusColors, SheetDropdownField, slideFromRightRoute;
import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import '../../models/opname_data.dart';
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../models/transaction_data.dart';
import '../../models/waste_data.dart';
import '../../services/opname_service.dart';
import '../../services/po_service.dart';
import '../../services/receipt_service.dart';
import '../../services/transaction_history_service.dart';
import '../../services/waste_service.dart';
import 'aktivitas_common.dart';
import 'detail_aktivitas.dart';
import 'detail_riwayat_terima.dart';
import 'detail_terima_waste.dart';
import 'riwayat_persetujuan.dart';

const _types = ['Purchase Order', 'Request Restock', 'Stock Opname', 'Transaksi', 'Terima', 'Waste'];
const _bulanNama = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

// ============================ PAGE ============================
class AktivitasPage extends StatefulWidget {
  const AktivitasPage({super.key});

  @override
  State<AktivitasPage> createState() => _AktivitasPageState();
}

class _AktivitasPageState extends State<AktivitasPage> {
  int _t = 1; // Default: Request Restock
  int _terimaChip = 0; // 0 Semua, 1 Diterima Sebagian, 2 Selesai
  AkFilter _filter = const AkFilter();
  DateTimeRange? _range;
  late int _opYear = DateTime.now().year;
  late int _opMonth = DateTime.now().month;
  String? _selectedCode;

  bool get _hasPending => _t <= 2;

  Future<void> _openFilter(List<AkItem> allTabItems) async {
    final r = await showFilterAktivitas(
      context,
      type: _t,
      selected: _filter,
      items: allTabItems,
    );
    if (r != null) setState(() => _filter = r);
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final r = await showCustomDateRangeDialog(
      context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initial: _range,
    );
    if (r != null && mounted) setState(() => _range = r);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<OpnameSession>>(
    stream: OpnameService.instance.watchAll(),
    builder: (context, opSnap) => StreamBuilder<List<WasteItem>>(
      stream: WasteService.instance.watchAll(),
      builder: (context, wasteSnap) => StreamBuilder<List<TransactionData>>(
        stream: TransactionHistoryService.instance.watchAll(),
        builder: (context, trxSnap) => ListenableBuilder(
          listenable: Listenable.merge([KitchenStore.instance, PoService.instance, ReceiptService.instance]),
          builder: (context, _) => _body(
            context,
            opSnap.data ?? const <OpnameSession>[],
            wasteSnap.data ?? const <WasteItem>[],
            trxSnap.data ?? const <TransactionData>[],
          ),
        ),
      ),
    ),
  );

  Widget _body(
      BuildContext context,
      List<OpnameSession> opnames,
      List<WasteItem> wastes,
      List<TransactionData> trxs,
      ) {
    final semua = KitchenStore.instance.requests;
    // Request yang perlu persetujuan owner (paling atas), sisanya jadi riwayat.
    final pendingReq = semua.where((r) => r.status == RestockStatus.menunggu).toList();
    final riwayatReq = semua.where((r) => r.status != RestockStatus.menunggu).toList();

    // PO: draft belum dikirim ke owner, jadi tidak ditampilkan.
    final semuaPo = PoService.instance.orders.where((o) => o.status != PoStatus.draft).toList();
    final pendingPo = semuaPo.where((o) => o.status == PoStatus.menunggu).toList();
    final riwayatPo = semuaPo.where((o) => o.status != PoStatus.menunggu).toList();

    // Terima: PO yang sudah ada penerimaan (sebagian) atau sudah ditutup (selesai), terbaru di atas.
    final rc = ReceiptService.instance;
    DateTime terakhir(PurchaseOrder o) {
      final r = rc.of(o.code);
      return r.isEmpty ? o.createdAt : r.last.createdAt;
    }
    final riwayatTerima = semuaPo
        .where((o) =>
    o.status == PoStatus.diterima ||
        (o.status == PoStatus.diproses && rc.of(o.code).isNotEmpty))
        .toList()
      ..sort((a, b) => terakhir(b).compareTo(terakhir(a)));

    final pendingOp = opnames.where((s) => s.status == OpnameStatus.menunggu).toList();
    final riwayatOp = opnames
        .where((s) =>
    s.status != OpnameStatus.menunggu &&
        !(s.status == OpnameStatus.draft &&
            (s.note == null || s.note!.isEmpty)) &&
        ((s.startDate.year == _opYear && s.startDate.month == _opMonth) ||
            (s.endDate.year == _opYear && s.endDate.month == _opMonth)))
        .toList();

    // Semua item di tab aktif (sebelum filter status/kategori) untuk hitung jumlah di modal filter.
    final baseList = _t == 0
        ? riwayatPo.map(akDariPo).toList()
        : _t == 1
            ? riwayatReq.map(akDariRequest).toList()
            : _t == 2
                ? riwayatOp.map(akDariOpnameSession).toList()
                : _t == 3
                    ? trxs.map(akDariTransaksi).toList()
                    : _t == 4
                        ? riwayatTerima
                            .map((o) => akDariTerima(o, rc.of(o.code)))
                            .toList()
                        : wastes.map(akDariWaste).toList();

    // Filter kategori bahan hanya berlaku di tab Waste (indeks 0 = Semua Kategori).
    final catKey = _filter.cat > 0 ? kCategories[_filter.cat - 1].key : null;

    var list = _t == 5 && catKey != null
        ? baseList
            .where((e) => (e.ref as WasteItem).categoryKey == catKey)
            .toList()
        : List<AkItem>.from(baseList);
    if (_filter.status.isNotEmpty) {
      list = list.where((e) => _filter.status.contains(akLabel(e.status))).toList();
    }
    if (_t != 2 && _range != null) {
      final range = _range!;
      final mulai = DateTime(range.start.year, range.start.month, range.start.day);
      final akhir = DateTime(range.end.year, range.end.month, range.end.day + 1);
      list = list.where((e) {
        final w = _waktuItem(e, receiptOf: _t == 4 ? rc.of : null)?.toLocal();
        return w == null || (!w.isBefore(mulai) && w.isBefore(akhir));
      }).toList();
    }
    if (_t == 4 && _terimaChip > 0) {
      list = list.where((e) => e.status == (_terimaChip == 1 ? AkStatus.sebagian : AkStatus.selesai)).toList();
    }
    if (!_filter.terbaru) {
      list = list.reversed.toList();
    }

    final nowYear = DateTime.now().year;
    final opYears = [for (var y = nowYear; y >= nowYear - 2; y--) '$y'];
    final layout = KasirAdaptive.of(context);

    final filterSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Aktivitas', style: ak(20, FontWeight.w700, KP.brown)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _Drop(
              value: _types[_t],
              items: const [
                'Request Restock',
                'Purchase Order',
                'Stock Opname',
                'Transaksi',
                'Terima',
                'Waste',
              ],
              sheetTitle: 'Pilih Jenis Aktivitas',
              onChanged: (v) => setState(() {
                _t = _types.indexOf(v);
                _filter = const AkFilter();
                _range = null;
                _terimaChip = 0;
                _selectedCode = null;
              }),
            ),
          ),
          const SizedBox(width: 10),
          FilterButtonWithBadge(
            activeCount: _filter.activeCount,
            onTap: () => _openFilter(baseList),
          ),
          if (_t != 2) ...[
            const SizedBox(width: 10),
            _buildDateButton(),
          ],
        ]),
        if (!_filter.kosong || (_t != 2 && _range != null)) ...[
          const SizedBox(height: 10),
          _buildActiveFilterChips(),
        ],
        if (_t == 2) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _Drop(
                value: '$_opYear',
                items: opYears,
                sheetTitle: 'Pilih Tahun',
                onChanged: (v) => setState(() => _opYear = int.parse(v)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Drop(
                value: _bulanNama[_opMonth - 1],
                items: _bulanNama,
                sheetTitle: 'Pilih Bulan',
                onChanged: (v) =>
                    setState(() => _opMonth = _bulanNama.indexOf(v) + 1),
              ),
            ),
          ]),
        ],
        if (_t == 4) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (int i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => setState(() => _terimaChip = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == _terimaChip
                          ? AppColors.barDark
                          : AppColors.filterRowBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      ['Semua', 'Diterima Sebagian', 'Selesai'][i],
                      maxLines: 1,
                      softWrap: false,
                      style: ak(
                        14,
                        FontWeight.w600,
                        i == _terimaChip ? Colors.white : KP.brown,
                      ),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ],
      ],
    );

    final listChildren = <Widget>[
      if (_hasPending &&
          !(_t == 0 && pendingPo.isEmpty) &&
          !(_t == 1 && pendingReq.isEmpty) &&
          !(_t == 2 && pendingOp.isEmpty))
        _Pending(
          type: _t,
          pos: _t == 0 ? pendingPo : null,
          reqs: _t == 1 ? pendingReq : null,
          opnames: _t == 2 ? pendingOp : null,
        ),
      if (_t == 2 || !(_t == 3 && list.isNotEmpty)) ...[
        Text(
          _t == 2 ? 'Riwayat Opname' : (_range == null ? 'Hari Ini' : 'Riwayat'),
          style: ak(17, FontWeight.w700, KP.ink),
        ),
        const SizedBox(height: 10),
      ],
      if (list.isEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
          decoration: kCardDecoration(),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.receipt_long_outlined,
                    size: 24, color: KP.brown),
              ),
              const SizedBox(height: 10),
              Text(
                'Belum ada aktivitas',
                style: ak(14, FontWeight.w600, KP.ink),
              ),
              const SizedBox(height: 2),
              Text(
                'Data aktivitas yang sesuai akan tampil di sini.',
                textAlign: TextAlign.center,
                style: ak(12, FontWeight.w400, KP.inkSoft),
              ),
            ],
          ),
        ),
    ];

    Widget body;
    if (layout.isTablet) {
      final clear = OwnerBottomNav.clearance(context);
      body = AdaptiveStickyListLayout(
        bottomPadding: 24 + clear,
        scrollToTopBottom: 16 + clear,
        header: filterSection,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...listChildren,
            if (list.isNotEmpty)
              AdaptiveCardGrid(
                children: [
                  for (var i = 0; i < list.length; i++)
                    _Card(type: _t, item: list[i]),
                ],
              ),
          ],
        ),
      );
    } else {
      body = ListView(
        padding: EdgeInsets.fromLTRB(
            25, 22, 25, 24 + OwnerBottomNav.clearance(context)),
        children: [
          filterSection,
          const SizedBox(height: 16),
          ...listChildren,
          for (var i = 0; i < list.length; i++) ...[
            // Transaksi dikelompokkan per hari ("Hari Ini", "28 Nov 2026", ...).
            if (_t == 3 &&
                (i == 0 || _hariLabel(list[i]) != _hariLabel(list[i - 1]))) ...[
              if (i > 0) const SizedBox(height: 12),
              Text(_hariLabel(list[i]), style: ak(17, FontWeight.w700, KP.ink)),
              const SizedBox(height: 10),
            ],
            _Card(type: _t, item: list[i]),
            const SizedBox(height: 10),
          ],
        ],
      );
    }

    return OwnerPageScaffold(
      currentIndex: 4,
      backgroundColor: KP.bg,
      body: body,
    );
  }

  Widget _buildDateButton() {
    final active = _range != null;
    return Material(
      color: active ? KP.cream : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: _pickDateRange,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 52,
          height: 52,
          decoration: active
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: KP.orange),
                )
              : kCardDecoration(),
          child: Icon(
            Icons.calendar_month_rounded,
            color: active ? KP.orange : KP.brown,
            size: 24,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];
    if (_t != 2 && _range != null) {
      final r = _range!;
      final sameDay = r.start.year == r.end.year &&
          r.start.month == r.end.month &&
          r.start.day == r.end.day;
      chips.add(RemovableFilterChip(
        label: sameDay
            ? akTanggalPendek(r.start)
            : '${akTanggalPendek(r.start)} - ${akTanggalPendek(r.end)}',
        onRemove: () => setState(() => _range = null),
      ));
    }
    if (_t == 5 && _filter.cat > 0) {
      chips.add(RemovableFilterChip(
        label: kCategories[_filter.cat - 1].label.split(' & ').first,
        onRemove: () => setState(() => _filter = AkFilter(
              status: _filter.status,
              terbaru: _filter.terbaru,
            )),
      ));
    }
    for (final s in _filter.status) {
      chips.add(RemovableFilterChip(
        label: s,
        onRemove: () => setState(() => _filter = AkFilter(
              status: Set<String>.from(_filter.status)..remove(s),
              cat: _filter.cat,
              terbaru: _filter.terbaru,
            )),
      ));
    }
    if (!_filter.terbaru) {
      chips.add(RemovableFilterChip(
        label: 'Terlama',
        onRemove: () => setState(() => _filter = AkFilter(
              status: _filter.status,
              cat: _filter.cat,
              terbaru: true,
            )),
      ));
    }

    return SizedBox(
      height: 34,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => chips[i],
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _filter = const AkFilter();
              _range = null;
            }),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Reset',
              style: ak(12.5, FontWeight.w600, KP.orange),
            ),
          ),
        ],
      ),
    );
  }
}

DateTime? _waktuItem(
  AkItem it, {
  List<dynamic> Function(String poCode)? receiptOf,
}) {
  final r = it.ref;
  if (r is RestockRequest) return r.waktu;
  if (r is PurchaseOrder) {
    if (receiptOf != null) {
      final receipts = receiptOf(r.code);
      if (receipts.isNotEmpty) {
        return (receipts.last as dynamic).createdAt as DateTime;
      }
    }
    return r.createdAt;
  }
  if (r is OpnameSession) return r.submittedAt ?? r.startDate;
  if (r is TransactionData) return r.createdAt;
  if (r is WasteItem) return r.createdAt;
  return null;
}

String _hariLabel(AkItem it) {
  final d = (it.ref as TransactionData).createdAt;
  final n = DateTime.now();
  final hariIni = d.year == n.year && d.month == n.month && d.day == n.day;
  return hariIni ? 'Hari Ini' : akTanggalPendek(d);
}

// ============================ KOMPONEN ============================
class _Drop extends StatelessWidget {
  final String value;
  final List<String> items;
  final String sheetTitle;
  final ValueChanged<String>? onChanged;
  const _Drop({
    required this.value,
    required this.items,
    required this.sheetTitle,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SheetDropdownField<String>(
    value: value,
    items: items,
    labelOf: (i) => i,
    sheetTitle: sheetTitle,
    height: 52,
    borderRadius: 14,
    borderColor: KP.line,
    iconColor: KP.brown,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    textStyle: ak(14.5, FontWeight.w500, KP.ink),
    onChanged: onChanged,
  );
}

void _bukaDetail(BuildContext c, int t, AkItem it) {
  final Widget p;
  switch (t) {
    case 0:
      p = DetailPoPage(status: it.status, po: it.ref as PurchaseOrder?);
      break;
    case 1:
      p = DetailRequestPage(status: it.status, request: it.ref as RestockRequest?);
      break;
    case 2:
      p = DetailOpnamePage(
        sessionId: (it.ref as OpnameSession?)?.id,
        menunggu: it.status == AkStatus.menunggu,
      );
      break;
    case 3:
      p = DetailTransaksiPage(trx: it.ref as TransactionData);
      break;
    case 4:
      p = DetailRiwayatTerimaPage(poCode: (it.ref as PurchaseOrder).code);
      break;
    default:
      p = InformasiWastePage(
        status: it.status,
        waste: it.ref as WasteItem?,
      );
  }
  Navigator.push(c, slideFromRightRoute(p));
}

class _Pending extends StatelessWidget {
  final int type;
  final List<PurchaseOrder>? pos; // diisi untuk tab Purchase Order
  final List<RestockRequest>? reqs; // diisi untuk tab Request Restock
  final List<OpnameSession>? opnames; // diisi untuk tab Stock Opname
  const _Pending({required this.type, this.pos, this.reqs, this.opnames});

  @override
  Widget build(BuildContext context) {
    final realPo = pos;
    final realReq = reqs;
    final realOp = opnames;
    final int? realCount = realPo?.length ?? realReq?.length ?? realOp?.length;
    final list = realPo != null
        ? realPo.take(3).map(akDariPo).toList()
        : realReq != null
        ? realReq.take(3).map(akDariRequest).toList()
        : realOp != null
        ? realOp.take(3).map(akDariOpnameSession).toList()
        : const <AkItem>[];
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.selectedBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: KP.orange.withValues(alpha: 0.25)),
      ),
      child: Column(children: [
        Row(children: [
          const Icon(Icons.pending_actions_rounded,
              size: 18, color: AppColors.deepBrown),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Menunggu Persetujuan',
              style: ak(14.5, FontWeight.w700, AppColors.deepBrown),
            ),
          ),
          if (realCount == null || realCount > 3)
            InkWell(
              onTap: () => Navigator.push(
                  context, slideFromRightRoute(RiwayatPersetujuanPage(type: type))),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.barDark,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Lihat semua (${realCount ?? 5})',
                    style: ak(11.5, FontWeight.w600, Colors.white)),
              ),
            ),
        ]),
        const SizedBox(height: 12),
        for (var i = 0; i < list.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          InkWell(
            onTap: () => _bukaDetail(context, type, list[i]),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: AkApproveRow(
                type: type,
                item: list[i],
                onSetuju: realPo != null
                    ? () async => PoService.instance.putuskan(realPo[i], setuju: true)
                    : realReq != null
                    ? () async => KitchenStore.instance.setujuiRequest(realReq[i])
                    : realOp != null
                    ? () async => OpnameService.instance.approveOpname(realOp[i].id)
                    : null,
                onTolak: realPo != null
                    ? (alasan) async => PoService.instance.putuskan(realPo[i], setuju: false, alasan: alasan)
                    : realReq != null
                    ? (alasan) async => KitchenStore.instance.tolakRequest(realReq[i], alasan)
                    : realOp != null
                    ? (alasan) async => OpnameService.instance.rejectOpname(realOp[i].id, note: alasan)
                    : null,
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final int type;
  final AkItem item;
  final bool selected;
  final VoidCallback? onTap;
  const _Card({
    required this.type,
    required this.item,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final waste = type == 5;
    final hasRightSub = item.r1 != null || item.r2 != null;
    return InkWell(
      onTap: onTap ?? () => _bukaDetail(context, type, item),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: selected
            ? BoxDecoration(
                color: KP.cream,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: KP.orange, width: 1.5),
              )
            : kCardDecoration(),
        child: Column(children: [
          Row(
            crossAxisAlignment: hasRightSub
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
            if (waste) ...[
              if (item.ref is WasteItem &&
                  (item.ref as WasteItem).photoUrl != null &&
                  (item.ref as WasteItem).photoUrl!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    (item.ref as WasteItem).photoUrl!,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: AppColors.iconBox,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.inventory_2_outlined,
                          color: AppColors.warningStatusText),
                    ),
                  ),
                )
              else
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: AppColors.iconBox,
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.inventory_2_outlined,
                      color: AppColors.warningStatusText),
                ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.code,
                    style: ak(waste ? 15 : 16, FontWeight.w700, waste ? KP.ink : AppColors.warmSubtitle)),
                if (item.l1.isNotEmpty)
                  Text(item.l1, style: ak(13.5, FontWeight.w600, KP.ink)),
                if (item.l2.isNotEmpty)
                  Text(item.l2, style: ak(12, FontWeight.w400, AppColors.neutralText)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              AkBadge(item.status),
              if (item.r1 != null) ...[
                const SizedBox(height: 6),
                Text(item.r1!,
                    style: ak(type == 3 ? 14.5 : 11, type == 3 ? FontWeight.w700 : FontWeight.w400,
                        type == 3 ? AppColors.accent : AppColors.neutralText)),
              ],
              if (item.r2 != null)
                Text(item.r2!,
                    style: ak(waste ? 14.5 : 11, waste ? FontWeight.w700 : FontWeight.w400,
                        waste ? AppColors.accent : AppColors.neutralText)),
            ]),
          ]),
          if (item.note != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: item.status == AkStatus.ditolak
                    ? const Color(0xFFFEE2E2)
                    : AppColors.selectedBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.note!,
                style: ak(
                  11.5,
                  FontWeight.w600,
                  item.status == AkStatus.ditolak
                      ? const Color(0xFFC62828)
                      : AppColors.warmSubtitle,
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

// ============================ BARIS DENGAN TOMBOL SETUJU / TOLAK ============================
class AkApproveRow extends StatelessWidget {
  final int type;
  final AkItem item;
  final VoidCallback? onDone;
  final Future<void> Function()? onSetuju;
  final Future<void> Function(String alasan)? onTolak;
  const AkApproveRow(
      {super.key, required this.type, required this.item, this.onDone, this.onSetuju, this.onTolak});

  String get _hi => type == 2 ? '${item.code} (${item.l1.replaceAll(' - ', ' - ')})' : item.code;
  String get _pre => type == 2 ? 'Setujui Hasil ' : 'Setujui ';

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            item.code,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ak(14.5, FontWeight.w700, AppColors.warmSubtitle),
          ),
          const SizedBox(height: 2),
          Text(
            item.l1,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ak(13.5, FontWeight.w600, KP.ink),
          ),
          const SizedBox(height: 2),
          Text(
            item.l2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ak(12, FontWeight.w400, KP.inkSoft),
          ),
        ]),
      ),
      const SizedBox(width: 10),
      _Circle(Icons.check, AppColors.green, () async {
        final ok = await akSetuju(context,
            prefix: _pre, highlight: _hi, done: 'Berhasil disetujui', kirim: onSetuju);
        if (ok) onDone?.call();
      }),
      const SizedBox(width: 8),
      _Circle(Icons.close, AppColors.red, () async {
        final ok = await akTolak(context,
            prefix: type == 2 ? 'Tolak Hasil ' : 'Tolak ',
            highlight: _hi,
            sub: type == 2
                ? 'Hasil yang sudah ditolak akan kembali ke default awal (reset)'
                : 'Yang sudah ditolak tidak dapat diubah kembali',
            done: 'Berhasil ditolak',
            kirim: onTolak);
        if (ok) onDone?.call();
      }),
    ]);
  }
}

class _Circle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _Circle(this.icon, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    customBorder: const CircleBorder(),
    child: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color)),
      child: Icon(icon, size: 20, color: color),
    ),
  );
}

class AkFilter {
  final Set<String> status;
  final int cat;
  final bool terbaru;
  const AkFilter({
    this.status = const {},
    this.cat = 0,
    this.terbaru = true,
  });

  bool get kosong => status.isEmpty && cat == 0 && terbaru;

  int get activeCount =>
      (status.isNotEmpty ? 1 : 0) +
      (cat > 0 ? 1 : 0) +
      (!terbaru ? 1 : 0);
}

// ============================ SHEET FILTER AKTIVITAS ============================
Future<AkFilter?> showFilterAktivitas(
  BuildContext context, {
  required int type,
  required AkFilter selected,
  required List<AkItem> items,
}) {
  return showModalBottomSheet<AkFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _FilterSheet(type: type, selected: selected, items: items),
  );
}

class _FilterSheet extends StatefulWidget {
  final int type;
  final AkFilter selected;
  final List<AkItem> items;
  const _FilterSheet({
    required this.type,
    required this.selected,
    required this.items,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Set<String> _sel = {...widget.selected.status};
  late int _cat = widget.selected.cat;
  late bool _terbaru = widget.selected.terbaru;

  bool get _waste => widget.type == 5;
  List<String> get _opts => switch (widget.type) {
        2 => ['Selesai', 'Ditolak'],
        3 => ['Selesai', 'Diproses', 'Dibatalkan'],
        4 => ['Selesai', 'Diterima Sebagian'],
        5 => ['Rusak', 'Tumpah', 'Expired'],
        _ => ['Selesai', 'Diproses', 'Ditolak'],
      };

  bool _matchCat(AkItem e, int catIndex) {
    if (!_waste || catIndex == 0) return true;
    final key = kCategories[catIndex - 1].key;
    return (e.ref as WasteItem).categoryKey == key;
  }

  int _catCount(int catIndex) => widget.items
      .where((e) =>
          _matchCat(e, catIndex) &&
          (_sel.isEmpty || _sel.contains(akLabel(e.status))))
      .length;

  int _statusCount(String? statusLabel) => widget.items
      .where((e) =>
          _matchCat(e, _cat) &&
          (statusLabel == null || akLabel(e.status) == statusLabel))
      .length;

  int get _matchCount => widget.items
      .where((e) =>
          _matchCat(e, _cat) &&
          (_sel.isEmpty || _sel.contains(akLabel(e.status))))
      .length;

  Color? _dotColor(String label) {
    const sc = PurchaseStatusColors.standard;
    return switch (label) {
      'Selesai' => sc.receivedFg,
      'Diproses' || 'Diterima Sebagian' || 'Tumpah' => sc.waitingFg,
      'Ditolak' || 'Dibatalkan' || 'Expired' => sc.rejectedFg,
      'Rusak' => AppColors.sectionText,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final cats = ['Semua Kategori', ...kCategories.map((c) => c.label)];
    final canReset = _sel.isNotEmpty || _cat != 0 || !_terbaru;

    return FilterSheetFrame(
      title: _waste ? 'Filter Waste' : 'Filter ${_types[widget.type]}',
      subtitle: 'Saring aktivitas berdasarkan status dan urutan',
      canReset: canReset,
      matchCount: _matchCount,
      itemUnitLabel: 'aktivitas',
      onReset: () => setState(() {
        _sel.clear();
        _cat = 0;
        _terbaru = true;
      }),
      onApply: () => Navigator.pop(
        context,
        AkFilter(status: _sel, cat: _cat, terbaru: _terbaru),
      ),
      children: [
        if (_waste) ...[
          const FilterSectionLabel('Kategori Bahan'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < cats.length; i++)
                  FilterChipX(
                    label: i == 0 ? 'Semua' : cats[i].split(' & ').first,
                    count: _catCount(i),
                    selected: _cat == i,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _cat = i);
                    },
                  ),
              ],
            ),
          ),
        ],
        FilterSectionLabel(_waste ? 'Keterangan Waste' : 'Status'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: _statusCount(null),
                selected: _sel.isEmpty,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _sel.clear());
                },
              ),
              for (final o in _opts)
                FilterChipX(
                  label: o,
                  count: _statusCount(o),
                  dotColor: _dotColor(o),
                  selected: _sel.contains(o),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (_waste) {
                        final wasSelected = _sel.contains(o);
                        _sel.clear();
                        if (!wasSelected) _sel.add(o);
                      } else {
                        _sel.contains(o) ? _sel.remove(o) : _sel.add(o);
                      }
                    });
                  },
                ),
            ],
          ),
        ),
        const FilterSectionLabel('Urutkan'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: PurchaseTokens.card(),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SortOptionTile(
                  label: 'Terbaru',
                  selected: _terbaru,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _terbaru = true);
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Terlama',
                  selected: !_terbaru,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _terbaru = false);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AktivitasDetailPreview extends StatelessWidget {
  final String typeName;
  final AkItem item;
  final VoidCallback onOpenDetail;

  const _AktivitasDetailPreview({
    required this.typeName,
    required this.item,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      typeName,
                      style: ak(13, FontWeight.w600, KP.inkSoft),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.code,
                      style: ak(20, FontWeight.w700, KP.ink),
                    ),
                  ],
                ),
              ),
              AkBadge(item.status),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: KP.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: KP.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.l1.isNotEmpty) ...[
                  Text(item.l1, style: ak(15, FontWeight.w600, KP.ink)),
                  const SizedBox(height: 8),
                ],
                if (item.l2.isNotEmpty)
                  Text(item.l2, style: ak(13.5, FontWeight.w400, KP.inkSoft)),
                if (item.note != null && item.note!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(item.note!, style: ak(13, FontWeight.w500, KP.brown)),
                ],
                if (item.r1 != null || item.r2 != null) ...[
                  const Divider(height: 24, color: KP.line),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (item.r1 != null)
                        Text(item.r1!,
                            style: ak(14, FontWeight.w700, KP.ink)),
                      if (item.r2 != null)
                        Text(item.r2!,
                            style: ak(14, FontWeight.w600, KP.brown)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: onOpenDetail,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(
                'Lihat Detail Lengkap',
                style: ak(15, FontWeight.w700, Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: KP.navy,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

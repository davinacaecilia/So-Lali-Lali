import 'package:flutter/material.dart';

import '../partials/bottom_nav.dart';
import '../partials/colors.dart';
import '../partials/header.dart';
import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import '../../models/opname_data.dart';
import '../../models/transaction_data.dart';
import '../../models/waste_data.dart';
import '../../services/opname_service.dart';
import '../../services/transaction_history_service.dart';
import '../../services/waste_service.dart';
import 'aktivitas_common.dart';
import 'detail_aktivitas.dart';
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

// ============================ DATA (DUMMY) ============================
List<AkItem> _data(int t) {
  switch (t) {
    case 0:
      return const [
        AkItem('PO-0016', 'PT Abdi Jaya', '1 item · Rp 90.000', AkStatus.diproses),
        AkItem('PO-0016', 'PT Abdi Jaya', '1 item · Rp 90.000', AkStatus.ditolak),
      ];
    case 1:
      return const [
        AkItem('RR-241129-002', '1 item', '29 Nov 2026, 19:41', AkStatus.selesai,
            note: 'PO diterima pada 31 Nov 2026, 24:00'),
        AkItem('RR-241129-002', '1 item', '29 Nov 2026, 19:41', AkStatus.ditolak),
      ];
    case 2:
      return const [
        AkItem('Opname Mingguan', '16 Nov - 22 Nov', '40/40 Bahan', AkStatus.selesai,
            note: 'Dicatat Oleh: Staff Purchasing'),
      ];
    case 3:
      return const [
        AkItem('TRX-241129-002', '29 Nov 2026, 19:41', '', AkStatus.selesai, r1: 'Rp 90.000', r2: '10 Item'),
        AkItem('TRX-241129-002', '29 Nov 2026, 19:41', '', AkStatus.dibatalkan, r1: 'Rp 90.000', r2: '10 Item'),
        AkItem('TRX-241129-002', '29 Nov 2026, 19:41', '', AkStatus.diproses, r1: 'Rp 90.000', r2: '10 Item'),
      ];
    case 4:
      return const [
        AkItem('PO-0016', 'PT Abdi Jaya', '1 item · Rp 90.000', AkStatus.selesai, r1: 'Diterima', r2: '14 November 2026'),
        AkItem('PO-0016', 'PT Abdi Jaya', '1 item · Rp 90.000', AkStatus.sebagian,
            r1: '1 dari 2 item', r2: 'sudah diterima lengkap'),
      ];
    default:
      return const [
        AkItem('Tepung Terigu', '29 Nov 2026, 19:41', '', AkStatus.tumpah, r2: '16 kg'),
        AkItem('Tepung Terigu', '29 Nov 2026, 19:41', '', AkStatus.rusak, r2: '16 kg'),
        AkItem('Tepung Terigu', '29 Nov 2026, 19:41', '', AkStatus.expired, r2: '16 kg'),
      ];
  }
}

// ============================ PAGE ============================
class AktivitasPage extends StatefulWidget {
  const AktivitasPage({super.key});

  @override
  State<AktivitasPage> createState() => _AktivitasPageState();
}

class _AktivitasPageState extends State<AktivitasPage> {
  int _t = 0;
  int _terimaChip = 0; // 0 Semua, 1 Diterima Sebagian, 2 Selesai
  AkFilter _filter = const AkFilter();
  late int _opYear = DateTime.now().year;
  late int _opMonth = DateTime.now().month;

  bool get _hasPending => _t <= 2;

  Future<void> _openFilter() async {
    final r = await showFilterAktivitas(context, type: _t, selected: _filter);
    if (r != null) setState(() => _filter = r);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<OpnameSession>>(
    stream: OpnameService.instance.watchAll(),
    builder: (context, opSnap) => StreamBuilder<List<WasteItem>>(
      stream: WasteService.instance.watchAll(),
      builder: (context, wasteSnap) => ListenableBuilder(
        listenable: Listenable.merge([KitchenStore.instance, PoService.instance]),
      builder: (context, wasteSnap) => StreamBuilder<List<TransactionData>>(
        stream: TransactionHistoryService.instance.watchAll(),
        builder: (context, trxSnap) => ListenableBuilder(
        listenable: KitchenStore.instance,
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

    final pendingOp = opnames.where((s) => s.status == OpnameStatus.menunggu).toList();
    final riwayatOp = opnames
        .where((s) =>
    s.status != OpnameStatus.menunggu &&
        !(s.status == OpnameStatus.draft &&
            (s.note == null || s.note!.isEmpty)) &&
        s.startDate.year == _opYear &&
        s.startDate.month == _opMonth)
        .toList();

    var list = _t == 0
        ? riwayatPo.map(akDariPo).toList()
        : _t == 1
        ? riwayatReq.map(akDariRequest).toList()
        : _t == 2
        ? riwayatOp.map(akDariOpnameSession).toList()
        : _t == 5
        ? wastes.map(akDariWaste).toList()
        : _data(_t);
    if (_filter.isNotEmpty) list = list.where((e) => _filter.contains(akLabel(e.status))).toList();
            ? riwayatOp.map(akDariOpnameSession).toList()
            : _t == 3
              ? trxs.map(akDariTransaksi).toList()
                  : _t == 5
                ? wastes.map(akDariWaste).toList()
                : _data(_t);
    if (_filter.status.isNotEmpty) {
        list = list.where((e) => _filter.status.contains(akLabel(e.status))).toList();
      }
      final range = _filter.range;
      if (range != null) {
        final mulai = DateTime(range.start.year, range.start.month, range.start.day);
        final akhir = DateTime(range.end.year, range.end.month, range.end.day + 1);
        list = list.where((e) {
          final w = _waktuItem(e);
    return w == null || (!w.isBefore(mulai) && w.isBefore(akhir));
  }).toList();
}
    if (_t == 4 && _terimaChip > 0) {
      list = list.where((e) => e.status == (_terimaChip == 1 ? AkStatus.sebagian : AkStatus.selesai)).toList();
    }

    final nowYear = DateTime.now().year;
    final opYears = [for (var y = nowYear; y >= nowYear - 2; y--) '$y'];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        const DashboardHeader(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(25, 22, 25, 24),
            children: [
              Text('Aktivitas', style: ak(20, FontWeight.w700, AppColors.sectionTitle)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: _Drop(
                    value: _types[_t],
                    items: _types,
                    onChanged: (v) => setState(() {
                      _t = _types.indexOf(v);
                      _filter = const AkFilter();
                      _terimaChip = 0;
                    }),
                  ),
                ),
                if (_t != 2 && _t != 4) ...[
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: _openFilter,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.fieldBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.fieldBorder),
                      ),
                      child: Icon(Icons.tune_rounded,
                          color: _filter.kosong ? AppColors.brown : AppColors.orangeAccent),
                    ),
                  ),
                ],
              ]),
              if (_t == 2) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: _Drop(
                      value: '$_opYear',
                      items: opYears,
                      onChanged: (v) => setState(() => _opYear = int.parse(v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Drop(
                      value: _bulanNama[_opMonth - 1],
                      items: _bulanNama,
                      onChanged: (v) => setState(() => _opMonth = _bulanNama.indexOf(v) + 1),
                    ),
                  ),
                ]),
              ],
              if (_t == 4) ...[
                const SizedBox(height: 12),
                Row(children: [
                  for (int i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _terimaChip = i),
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: i == _terimaChip ? AppColors.barDark : AppColors.filterRowBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(['Semua', 'Diterima Sebagian', 'Selesai'][i],
                                style: ak(14, FontWeight.w600,
                                    i == _terimaChip ? Colors.white : AppColors.sectionTitle)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ]),
              ],
              const SizedBox(height: 16),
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
              if (!(_t == 3 && list.isNotEmpty)) ...[
              Text(_t == 2 ? 'Riwayat Opname' : 'Hari Ini',
                  style: ak(17, FontWeight.w700, AppColors.textDark)),
              const SizedBox(height: 10),
              ],
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: Text('Belum ada aktivitas', style: ak(14, FontWeight.w400, AppColors.mutedText))),
                ),
              for (var i = 0; i < list.length; i++) ...[
                // Transaksi dikelompokkan per hari ("Hari Ini", "28 Nov 2026", ...).
                if (_t == 3 && (i == 0 || _hariLabel(list[i]) != _hariLabel(list[i - 1]))) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Text(_hariLabel(list[i]), style: ak(17, FontWeight.w700, AppColors.textDark)),
                  const SizedBox(height: 10),
                ],
                _Card(type: _t, item: list[i]),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ]),
      bottomNavigationBar: const OwnerBottomNav(currentIndex: 4),
    );
  }
}

DateTime? _waktuItem(AkItem it) {
  final r = it.ref;
  if (r is RestockRequest) return r.waktu;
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
  final ValueChanged<String>? onChanged;
  const _Drop({required this.value, required this.items, this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
    height: 52,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: AppColors.fieldBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.fieldBorder),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.brown),
        style: ak(14.5, FontWeight.w500, AppColors.textDark),
        dropdownColor: Colors.white,
        items: [for (final i in items) DropdownMenuItem(value: i, child: Text(i))],
        onChanged: (v) => onChanged?.call(v ?? value),
      ),
    ),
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
      p = DetailTerimaOwnerPage(sebagian: it.status == AkStatus.sebagian);
      break;
    default:
      p = InformasiWastePage(
        status: it.status,
        waste: it.ref as WasteItem?,
      );
  }
  Navigator.push(c, MaterialPageRoute(builder: (_) => p));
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
        : akPending(type).take(3).toList();
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.selectedBg, borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text('Menunggu Persetujuan', style: ak(14.5, FontWeight.w700, AppColors.deepBrown))),
          if (realCount == null || realCount > 3)
            InkWell(
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => RiwayatPersetujuanPage(type: type))),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(6)),
                child: Text('Lihat semua (${realCount ?? 5}) >', style: ak(11.5, FontWeight.w700, AppColors.deepBrown)),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        for (var i = 0; i < list.length; i++) ...[
          InkWell(
            onTap: () => _bukaDetail(context, type, list[i]),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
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
          const SizedBox(height: 8),
        ],
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final int type;
  final AkItem item;
  const _Card({required this.type, required this.item});

  @override
  Widget build(BuildContext context) {
    final waste = type == 5;
    return InkWell(
      onTap: () => _bukaDetail(context, type, item),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: akCard(),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                    style: ak(waste ? 15 : 16, FontWeight.w700, waste ? AppColors.textDark : AppColors.warmSubtitle)),
                if (item.l1.isNotEmpty)
                  Text(item.l1, style: ak(13.5, FontWeight.w600, AppColors.textDark)),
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
              decoration: BoxDecoration(color: AppColors.selectedBg, borderRadius: BorderRadius.circular(6)),
              child: Text(item.note!, style: ak(11.5, FontWeight.w500, AppColors.warmSubtitle)),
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
          Row(children: [
            Flexible(
              child: Text(item.code,
                  overflow: TextOverflow.ellipsis,
                  style: ak(15, FontWeight.w700, AppColors.warmSubtitle)),
            ),
            const SizedBox(width: 6),
            AkBadge(item.status),
          ]),
          Text(item.l1, style: ak(13.5, FontWeight.w600, AppColors.textDark)),
          Text(item.l2, style: ak(12, FontWeight.w400, AppColors.neutralText)),
        ]),
      ),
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
  final DateTimeRange? range;
  final int cat;
  const AkFilter({this.status = const {}, this.range, this.cat = 0});

  bool get kosong => status.isEmpty && range == null && cat == 0;
}

// ============================ SHEET FILTER AKTIVITAS ============================
Future<AkFilter?> showFilterAktivitas(BuildContext context,
    {required int type, required AkFilter selected}) {
  return showModalBottomSheet<AkFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _FilterSheet(type: type, selected: selected),
  );
}

class _FilterSheet extends StatefulWidget {
  final int type; 
  final AkFilter selected;
  const _FilterSheet({required this.type, required this.selected});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Set<String> _sel = {...widget.selected.status};
  late DateTimeRange? _range = widget.selected.range;
  late int _cat = widget.selected.cat;

  bool get _waste => widget.type == 5;
  List<String> get _opts => _waste
      ? ['Rusak', 'Tumpah', 'Expired']
      : (widget.type == 3 ? ['Selesai', 'Diproses', 'Dibatalkan'] : ['Selesai', 'Diproses', 'Ditolak']);

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _range,
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFFE59E2C),
            onPrimary: Colors.white,
            secondary: Color(0xFFF3D58D),
            onSecondary: AppColors.brownDark,
            surface: Colors.white,
            onSurface: AppColors.brownDark,
          ),
          datePickerTheme: const DatePickerThemeData(rangeSelectionBackgroundColor: Color(0xFFF3D58D)),
        ),
        child: child!,
      ),
    );
    if (r != null) setState(() => _range = r);
  }

  String _d(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    const cats = ['Semua Kategori', 'Bahan Kering', 'Minuman & Biji Kopi', 'Susu & Olahan', 'Protein & Daging', 'Bumbu & Rempah'];
    return Padding(
      padding: EdgeInsets.fromLTRB(25, 10, 25, MediaQuery.of(context).padding.bottom + 20),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Container(
              width: 44, height: 4,
              decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_waste ? 'Filter Waste' : 'Filter Aktivitas', style: ak(20, FontWeight.w700, AppColors.textDark)),
                Text(_waste ? 'Pilih kategori bahan dan jenis waste' : 'Pilih kategori untuk menyaring aktivitas',
                    style: ak(12.5, FontWeight.w400, AppColors.neutralText)),
              ]),
            ),
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: AppColors.buttonBg, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.close_rounded, color: AppColors.brown),
              ),
            ),
          ]),
          if (_waste) ...[
            const SizedBox(height: 14),
            for (int i = 0; i < cats.length; i++)
              InkWell(
                onTap: () => setState(() => _cat = i),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: i == _cat ? AppColors.selectedBg : AppColors.sheetBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: [
                    Icon(i == _cat ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                        size: 20, color: i == _cat ? AppColors.orangeAccent : AppColors.sheetRadioOff),
                    const SizedBox(width: 10),
                    Text(cats[i], style: ak(14, FontWeight.w500, AppColors.textDark)),
                  ]),
                ),
              ),
          ],
          const SizedBox(height: 14),
          Text('Waktu', style: ak(14, FontWeight.w700, AppColors.sectionTitle)),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickRange,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.brown),
              ),
              child: Row(children: [
                Container(
                  width: 20, height: 20,
                  decoration: BoxDecoration(
                      border: Border.all(color: AppColors.brownDark, width: 1.8),
                      borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(_range == null ? 'Pilih Tanggal' : '${_d(_range!.start)} - ${_d(_range!.end)}',
                      style: ak(14, FontWeight.w400, AppColors.brownDark)),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.sectionTitle),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Text(_waste ? 'Keterangan Waste' : 'Status', style: ak(14, FontWeight.w700, AppColors.sectionTitle)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final o in _opts)
              GestureDetector(
                onTap: () => setState(() => _sel.contains(o) ? _sel.remove(o) : _sel.add(o)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: _sel.contains(o) ? AppColors.orangeAccent : AppColors.filterRowBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(o,
                      style: ak(12.5, FontWeight.w600, _sel.contains(o) ? Colors.white : AppColors.sectionTitle)),
                ),
              ),
          ]),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => setState(() {
                    _sel.clear();
                    _range = null;
                    _cat = 0;
                  }),
                  icon: const Icon(Icons.refresh, size: 18, color: AppColors.brownDark),
                  label: Text('Reset', style: ak(15, FontWeight.w700, AppColors.brownDark)),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.buttonBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  // TODO FE: terapkan juga filter tanggal & kategori
                  onPressed: () => Navigator.pop(
    context, AkFilter(status: {..._sel}, range: _range, cat: _cat)),
                  icon: const Icon(Icons.check, size: 18, color: Colors.white),
                  label: Text('Terapkan Filter', style: ak(15, FontWeight.w700, Colors.white)),
                  style: ElevatedButton.styleFrom(
                    elevation: 2,
                    backgroundColor: AppColors.orangeAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, fmtQty;
import '../../models/opname_data.dart';
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../services/po_service.dart';
import '../../models/transaction_data.dart';
import '../../services/opname_service.dart';
import '../../services/transaction_history_service.dart';
import '../partials/colors.dart';
import 'aktivitas_common.dart';
import 'detail_terima_waste.dart';

// ============================ KOMPONEN BERSAMA ============================
class _Head extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget badge;
  const _Head(this.icon, this.title, this.badge);

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: AppColors.iconBox, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: AppColors.warningStatusText, size: 22),
    ),
    const SizedBox(width: 10),
    Expanded(child: Text(title, style: ak(20, FontWeight.w700, AppColors.brownDark))),
    badge,
  ]);
}

class _Strip extends StatelessWidget {
  final String text;
  const _Strip(this.text);

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: AppColors.selectedBg, borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: ak(12, FontWeight.w500, AppColors.warmSubtitle)),
  );
}

class _Reason extends StatelessWidget {
  final String text;
  const _Reason(this.text);

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppColors.exhaustedStatusBg, borderRadius: BorderRadius.circular(8)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.error, size: 18, color: AppColors.red),
        const SizedBox(width: 6),
        Text('Alasan Penolakan', style: ak(13.5, FontWeight.w700, AppColors.red)),
      ]),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: ak(12.5, FontWeight.w400, AppColors.textDark)),
      ),
    ]),
  );
}

Widget _box(String t, {bool bold = false}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
  decoration: BoxDecoration(color: AppColors.lockedFieldBg, borderRadius: BorderRadius.circular(6)),
  child: Text(t, style: ak(12.5, bold ? FontWeight.w700 : FontWeight.w500, AppColors.brownDark)),
);

Widget _scaffold(String title, Widget body, {List<Widget> bottom = const []}) => Scaffold(
  backgroundColor: AppColors.background,
  body: Column(children: [
    AkTopBar(title),
    Expanded(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(25, 20, 25, 16),
        child: body,
      ),
    ),
    if (bottom.isNotEmpty) AkBottom(bottom),
  ]),
);

// ============================ DETAIL PURCHASE ORDER ============================
String _rp(int v) {
  final t = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < t.length; i++) {
    if (i > 0 && (t.length - i) % 3 == 0) b.write('.');
    b.write(t[i]);
  }
  return 'Rp $b';
}

class DetailPoPage extends StatelessWidget {
  final AkStatus status; // dipakai kalau po == null (data contoh)
  final PurchaseOrder? po;
  const DetailPoPage({super.key, required this.status, this.po});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: PoService.instance,
    builder: (context, _) => _body(context),
  );

  Widget _body(BuildContext context) {
    // Ambil versi terbaru (daftar PO diganti tiap snapshot Firestore).
    final p = po == null
        ? null
        : PoService.instance.orders.firstWhere((x) => x.code == po!.code, orElse: () => po!);
    final s = p != null ? akDariPoStatus(p.status) : status;
    final kode = p?.code ?? 'PO-0016';
    final diterima = p != null ? p.status == PoStatus.diterima : s == AkStatus.selesai;
    final dikirim = p != null ? p.status == PoStatus.diproses : s == AkStatus.diproses;
    final items = p != null
        ? [for (final l in p.items) (l.name, '${fmtQty(l.qty)}${l.unit}', _rp(l.price), _rp(l.subtotal))]
        : [for (int i = 0; i < 2; i++) ('Biji Kopi Arabika', '2kg', 'Rp 120.000', 'Rp 240.000')];
    final total = p != null ? _rp(p.total) : 'Rp 240.000';

    return _scaffold(
      'Detail Purchase Order',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Head(Icons.paid_outlined, kode,
            AkBadge(s, label: diterima ? 'Diterima' : null)),
        const SizedBox(height: 12),
        AkKV('Tanggal & Waktu', p != null ? akWaktu(p.createdAt) : '29 Nov 2026, 19:41'),
        AkKV('Diajukan Oleh', p?.requestedBy ?? 'Purchasing 1'),
        if (diterima)
          _Strip('PO diterima tanggal ${p?.receivedAt != null ? akWaktu(p!.receivedAt!) : '29 Nov 2026, 19:42'}'),
        if (s == AkStatus.ditolak) _Reason(p?.rejectReason ?? '-'),
        if (s == AkStatus.menunggu)
          const Padding(
              padding: EdgeInsets.only(top: 12),
              child: AkInfo('Permintaan Purchase Order sedang direview oleh Owner')),
        if (dikirim)
          const Padding(
              padding: EdgeInsets.only(top: 12),
              child: AkInfo('Permintaan Purchase Order sudah dikonfirmasi oleh Owner dan dalam proses pengiriman')),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: akCard(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p?.supplier ?? 'PT Abdi Jaya', style: ak(15, FontWeight.w700, AppColors.warmSubtitle)),
            const SizedBox(height: 10),
            for (final it in items) ...[
              Text(it.$1, style: ak(12.5, FontWeight.w600, AppColors.warmLabel)),
              const SizedBox(height: 6),
              Row(children: [
                _box(it.$2),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('x', style: ak(12.5, FontWeight.w500, AppColors.neutralText))),
                _box(it.$3),
                const Spacer(),
                Text(it.$4, style: ak(14, FontWeight.w700, AppColors.textDark)),
              ]),
              const SizedBox(height: 12),
            ],
            const Divider(height: 1, color: AppColors.navDivider),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text('Total PO', style: ak(13, FontWeight.w500, AppColors.neutralText))),
              Text(total, style: ak(15, FontWeight.w700, AppColors.textDark)),
            ]),
          ]),
        ),
      ]),
      bottom: [
        if (diterima)
          AkButton('Lihat Detail Terima', () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const DetailTerimaOwnerPage(sebagian: false)))),
        if (s == AkStatus.menunggu) ...[
          AkButton('Setujui Purchase Order', () async {
            final ok = await akSetuju(context,
                prefix: 'Setujui ',
                highlight: kode,
                done: 'PO berhasil disetujui',
                kirim: p == null ? null : () async => PoService.instance.putuskan(p, setuju: true));
            if (ok && context.mounted) Navigator.pop(context);
          }),
          AkButton('Tolak Purchase Order', () async {
            final ok = await akTolak(context,
                prefix: 'Tolak ',
                highlight: kode,
                sub: 'PO yang sudah ditolak tidak dapat diubah kembali',
                done: 'PO berhasil ditolak',
                kirim: p == null
                    ? null
                    : (alasan) async => PoService.instance.putuskan(p, setuju: false, alasan: alasan));
            if (ok && context.mounted) Navigator.pop(context);
          }, danger: true),
        ],
      ],
    );
  }
}

// ============================ DETAIL REQUEST RESTOCK ============================
class DetailRequestPage extends StatelessWidget {
  final AkStatus status; // dipakai kalau request == null (data contoh)
  final RestockRequest? request;
  const DetailRequestPage({super.key, this.status = AkStatus.menunggu, this.request});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: KitchenStore.instance,
    builder: (context, _) => _body(context),
  );

  Widget _body(BuildContext context) {
    // Ambil versi terbaru (daftar request diganti tiap snapshot Firestore).
    final r = request == null
        ? null
        : KitchenStore.instance.requests.firstWhere((x) => x.kode == request!.kode,
        orElse: () => request!);
    final s = r != null ? akDariRestock(r.status) : status;
    final kode = r?.kode ?? 'RR-241129-002';
    final store = KitchenStore.instance;

    final items = r != null
        ? [for (final it in r.items) (it.bahan.nama, '${fmtQty(it.jumlah)} ${it.bahan.satuan}')]
        : [for (int i = 0; i < 3; i++) ('Biji Kopi Arabika', '18 g')];

    return _scaffold(
      'Detail Request',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Head(Icons.assignment_outlined, kode, AkBadge(s)),
        const SizedBox(height: 12),
        AkKV('Tanggal & Waktu', r != null ? akWaktu(r.waktu) : '29 Nov 2026, 19:41'),
        AkKV('Diajukan Oleh', r?.diajukanOleh ?? 'Kitchen Staff 1'),
        if (s == AkStatus.selesai)
          _Strip(r?.poDibuat != null
              ? 'PO selesai tanggal ${akWaktu(r!.poDibuat!)}'
              : 'PO selesai tanggal 29 Nov 2026, 19:42'),
        if (s == AkStatus.ditolak) _Reason(r?.alasanTolak ?? 'Masih Banyak Stok'),
        const SizedBox(height: 18),
        akTitle('Daftar Produk'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: AppColors.filterRowBg, borderRadius: BorderRadius.circular(6)),
          child: Row(children: [
            Expanded(child: Text('Dibutuhkan Sebelum', style: ak(12.5, FontWeight.w500, AppColors.warmLabel))),
            Text(r != null ? akTanggal(r.dibutuhkanSebelum) : '27 November 2026',
                style: ak(12.5, FontWeight.w700, AppColors.textDark)),
          ]),
        ),
        const SizedBox(height: 12),
        for (final it in items)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.fieldBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.brown),
            ),
            child: Row(children: [
              Expanded(
                  child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(it.$1, style: ak(14, FontWeight.w400, AppColors.textDark)))),
              Container(
                constraints: const BoxConstraints(minWidth: 70),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.lockedFieldBg,
                  border: Border(left: BorderSide(color: AppColors.brown)),
                  borderRadius: BorderRadius.horizontal(right: Radius.circular(7)),
                ),
                child: Text(it.$2, style: ak(14, FontWeight.w600, AppColors.textDark)),
              ),
            ]),
          ),
      ]),
      bottom: [
        if (s == AkStatus.selesai || s == AkStatus.diproses)
          AkButton('Lihat Detail Purchase Order', () {
            final po = PoService.instance.orders
                .where((o) => o.requestCode == kode && o.status != PoStatus.ditolak)
                .firstOrNull;
            if (po == null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('PO untuk request ini belum ditemukan')));
              return;
            }
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => DetailPoPage(status: akDariPoStatus(po.status), po: po)));
          }),
        if (s == AkStatus.menunggu) ...[
          AkButton('Setujui Request Restock', () async {
            final ok = await akSetuju(context,
                prefix: 'Setujui ',
                highlight: kode,
                done: 'Request berhasil disetujui',
                kirim: r == null ? null : () async => store.setujuiRequest(r));
            if (ok && context.mounted) Navigator.pop(context);
          }),
          AkButton('Tolak Request Restock', () async {
            final ok = await akTolak(context,
                prefix: 'Tolak ',
                highlight: kode,
                sub: 'Request yang sudah ditolak tidak dapat diubah kembali',
                done: 'Request berhasil ditolak',
                kirim: r == null ? null : (alasan) async => store.tolakRequest(r, alasan));
            if (ok && context.mounted) Navigator.pop(context);
          }, danger: true),
        ],
      ],
    );
  }
}

// ============================ DETAIL HASIL OPNAME ============================
class DetailOpnamePage extends StatefulWidget {
  final String? sessionId;
  final bool menunggu;
  const DetailOpnamePage({super.key, this.sessionId, this.menunggu = true});

  @override
  State<DetailOpnamePage> createState() => _DetailOpnamePageState();
}

class _DetailOpnamePageState extends State<DetailOpnamePage> {
  bool _kurang = true;

  Widget _stat(String l, String v, Color bg, Color fg) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l, style: ak(13, FontWeight.w600, fg)),
        Text(v, style: ak(28, FontWeight.w700, fg)),
      ]),
    ),
  );

  Widget _seg(String t, bool on, VoidCallback f) => Expanded(
    child: GestureDetector(
      onTap: f,
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: on ? AppColors.barDark : Colors.transparent, borderRadius: BorderRadius.circular(6)),
        child: Text(t, style: ak(13.5, FontWeight.w600, on ? Colors.white : AppColors.barDark)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final id = widget.sessionId;
    if (id == null) {
      return _scaffold(
        'Detail Hasil Opname',
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(
            child: Text(
              'Sesi opname tidak ditemukan.',
              style: ak(14, FontWeight.w400, AppColors.mutedText),
            ),
          ),
        ),
        bottom: const [],
      );
    }

    return StreamBuilder<OpnameSession?>(
      stream: OpnameService.instance.watchOne(id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Column(children: const [
              AkTopBar('Detail Hasil Opname'),
              Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              ),
            ]),
          );
        }

        final session = snapshot.data;
        if (session == null) {
          return _scaffold(
            'Detail Hasil Opname',
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Sesi opname tidak ditemukan.',
                  style: ak(14, FontWeight.w400, AppColors.mutedText),
                ),
              ),
            ),
            bottom: const [],
          );
        }

        final nama = '${session.title} (${session.dateRangeLabel})';
        final kurang =
        session.items.where((e) => e.isCounted && e.diff < 0).toList();
        final berlebih =
        session.items.where((e) => e.isCounted && e.diff > 0).toList();
        final list = _kurang ? kurang : berlebih;
        final isMenunggu = session.status == OpnameStatus.menunggu;

        return _scaffold(
          'Detail Hasil Opname',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: akCard(color: AppColors.cardBg),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: AppColors.iconBox,
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.assignment_outlined,
                      color: AppColors.warningStatusText),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session.title,
                            style: ak(15, FontWeight.w700, AppColors.textDark)),
                        Text(session.dateRangeLabel,
                            style:
                            ak(12, FontWeight.w400, AppColors.neutralText)),
                        Text(
                            '${session.countedCount}/${session.totalCount} Bahan · ${session.createdByName}',
                            style: ak(12, FontWeight.w600, AppColors.accent)),
                      ]),
                ),
              ]),
            ),
            if (session.status == OpnameStatus.ditolak &&
                session.note != null &&
                session.note!.isNotEmpty)
              _Reason(session.note!),
            const SizedBox(height: 14),
            Row(children: [
              _stat('Sesuai', '${session.sesuaiCount}', AppColors.safeTagBg,
                  AppColors.green),
              const SizedBox(width: 12),
              _stat('Selisih', '${session.selisihCount}',
                  AppColors.exhaustedStatusBg, AppColors.red),
            ]),
            const SizedBox(height: 20),
            Text('Detail Selisih',
                style: ak(16, FontWeight.w700, AppColors.sectionText)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                _seg('Kurang (${kurang.length})', _kurang,
                        () => setState(() => _kurang = true)),
                _seg('Berlebih (${berlebih.length})', !_kurang,
                        () => setState(() => _kurang = false)),
              ]),
            ),
            const SizedBox(height: 6),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    _kurang
                        ? 'Tidak ada bahan yang kurang'
                        : 'Tidak ada bahan yang berlebih',
                    style: ak(13, FontWeight.w400, AppColors.mutedText),
                  ),
                ),
              ),
            for (final item in list)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: const BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: AppColors.navDivider))),
                child: Row(children: [
                  Expanded(
                      child: Text(item.name,
                          style: ak(13.5, FontWeight.w500, AppColors.textDark))),
                  Text(
                    item.formatQty(item.diff, withSign: true),
                    style: ak(
                        13.5,
                        FontWeight.w700,
                        item.diff < 0 ? AppColors.red : AppColors.green),
                  ),
                ]),
              ),
          ]),
          bottom: isMenunggu
              ? [
            AkButton('Setujui Hasil Opname', () async {
              final ok = await akSetuju(
                context,
                prefix: 'Setujui Hasil ',
                highlight: nama,
                done: 'Hasil opname disetujui & stok diperbarui',
                kirim: () =>
                    OpnameService.instance.approveOpname(session.id),
              );
              if (ok && context.mounted) Navigator.pop(context);
            }),
            AkButton('Tolak Hasil Opname', () async {
              final ok = await akTolak(
                context,
                prefix: 'Tolak Hasil ',
                highlight: nama,
                sub:
                'Stok bahan tidak akan diubah dan hasil opname ditandai ditolak',
                done: 'Hasil opname ditolak',
                kirim: (alasan) => OpnameService.instance
                    .rejectOpname(session.id, note: alasan),
              );
              if (ok && context.mounted) Navigator.pop(context);
            }, danger: true),
          ]
              : const [],
        );
      },
    );
  }
}

// ============================ DETAIL TRANSAKSI ============================
class DetailTransaksiPage extends StatelessWidget {
  final TransactionData trx;
  const DetailTransaksiPage({super.key, required this.trx});

  @override
  Widget build(BuildContext context) => StreamBuilder<TransactionData?>(
    stream: TransactionHistoryService.instance.watchOne(trx.id),
    initialData: trx,
    builder: (context, snap) => _body(context, snap.data ?? trx),
  );

  Widget _body(BuildContext context, TransactionData t) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        const AkTopBar('Detail Transaksi'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(25, 20, 25, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Head(Icons.assignment_outlined, t.code, AkBadge(akDariTrxStatus(t.status))),
              const SizedBox(height: 12),
              AkKV('Tanggal & Waktu', akWaktu(t.createdAt)),
              AkKV('Kasir', t.cashierName),
              AkKV('Metode Pembayaran', t.paymentMethod),
              const SizedBox(height: 20),
              akTitle('Detail Pesanan'),
              for (final it in t.items)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.navDivider))),
                  child: Row(children: [
                    Expanded(child: Text(it.name, style: ak(13.5, FontWeight.w600, AppColors.warmLabel))),
                    Text('${it.qty} x ${akRupiah(it.price, space: false)}',
                        style: ak(12.5, FontWeight.w400, AppColors.neutralText)),
                    SizedBox(
                      width: 92,
                      child: Text(akRupiah(it.subtotal),
                          textAlign: TextAlign.right, style: ak(13.5, FontWeight.w700, AppColors.textDark)),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.selectedBg,
            border: Border(top: BorderSide(color: AppColors.orangeAccent, width: 2)),
          ),
          padding: EdgeInsets.fromLTRB(25, 22, 25, MediaQuery.of(context).padding.bottom + 22),
          child: Row(children: [
            Expanded(child: Text('Total (${t.itemCount} Item)', style: ak(17, FontWeight.w700, AppColors.warmSubtitle))),
            Text(akRupiah(t.total), style: ak(27, FontWeight.w800, AppColors.sectionTitle)),
          ]),
        ),
      ]),
    );
  }
}
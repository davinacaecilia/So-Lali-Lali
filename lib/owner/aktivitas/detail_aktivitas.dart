import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks, KColors;
import '../../kitchen/kitchen_widgets.dart' show KPill, HorizontalCheckpointStep, HorizontalCheckpointStepper, RejectReasonSection;
import 'package:flutter/material.dart';

import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus, RestockStatusX, fmtQty;
import '../../models/opname_data.dart';
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../services/po_service.dart';
import '../../services/receipt_service.dart' show ReceiptService;
import '../../kitchen/review_hasil_opname.dart' show HasilOpnameView;
import '../../models/transaction_data.dart';
import '../../services/opname_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../../services/transaction_history_service.dart';
import '../partials/colors.dart';
import 'aktivitas_common.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute, StatusPill, PurchaseTokens, OrderStepper, DeliveryTrack;
import 'detail_riwayat_terima.dart';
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
    Expanded(child: Text(title, style: ak(20, FontWeight.w700, KP.brown))),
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
        child: Text(text, style: ak(12.5, FontWeight.w400, KP.ink)),
      ),
    ]),
  );
}

Widget _box(String t, {bool bold = false}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
  decoration: BoxDecoration(color: AppColors.lockedFieldBg, borderRadius: BorderRadius.circular(6)),
  child: Text(t, style: ak(12.5, bold ? FontWeight.w700 : FontWeight.w500, KP.brown)),
);

Widget _scaffold(String title, Widget body, {List<Widget> bottom = const []}) => Scaffold(
  backgroundColor: KP.bg,
  body: Column(children: [
    AkTopBar(title),
    Expanded(
      child: AdaptiveCenteredPane(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(25, 20, 25, 16),
          child: body,
        ),
      ),
    ),
    if (bottom.isNotEmpty) AdaptiveCenteredPane(child: AkBottom(bottom)),
  ]),
);

Widget _pcard(Widget child, {EdgeInsets pad = const EdgeInsets.all(16)}) => Container(
  width: double.infinity,
  padding: pad,
  decoration: PurchaseTokens.card(),
  child: child,
);

Widget _pmeta(String k, String v) => Row(children: [
  Text(k, style: ks(13, w: FontWeight.w400, c: KP.inkSoft)),
  const SizedBox(width: 12),
  Expanded(
      child: Text(v.isEmpty ? '-' : v,
          textAlign: TextAlign.right, style: ks(13, w: FontWeight.w600, c: KP.ink))),
]);

const _blnPendek = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String? _shortDT(DateTime? d) => d == null
    ? null
    : '${d.day} ${_blnPendek[d.month - 1]}\n'
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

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

    final ps = p?.status ??
        switch (s) {
          AkStatus.diproses => PoStatus.diproses,
          AkStatus.selesai => PoStatus.diterima,
          AkStatus.ditolak => PoStatus.ditolak,
          _ => PoStatus.menunggu,
        };
    final desc = switch (ps) {
      PoStatus.draft => 'PO masih berupa draft.',
      PoStatus.menunggu => 'Menunggu persetujuan Owner.',
      PoStatus.diproses => 'Owner sudah menyetujui. Pesanan sedang dikirim.',
      PoStatus.diterima => 'Barang sudah diterima dan stok diperbarui.',
      PoStatus.ditolak => 'PO ini ditolak oleh Owner.',
    };
    final supplier = p?.supplier ?? 'PT Abdi Jaya';

    return _scaffold(
      'Detail Purchase Order',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _pcard(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(kode, style: ks(20, w: FontWeight.w700, c: KP.ink))),
            const SizedBox(width: 8),
            StatusPill(status: ps, short: true),
          ]),
          const SizedBox(height: 8),
          Text(desc, style: ks(13, w: FontWeight.w400, c: KP.inkSoft, h: 1.4)),
          if (ps == PoStatus.menunggu || ps == PoStatus.diproses || ps == PoStatus.diterima) ...[
            const SizedBox(height: 12),
            DeliveryTrack(status: ps),
          ],
          const SizedBox(height: 16),
          OrderStepper(
            status: ps,
            submittedTime: _shortDT(p?.createdAt),
            reviewedTime: _shortDT(p?.decidedAt),
            receivedTime: _shortDT(p?.receivedAt),
          ),
        ])),
        if (s == AkStatus.ditolak) _Reason(p?.rejectReason ?? '-'),
        const SizedBox(height: 12),
        _pcard(Column(children: [
          _pmeta('Tanggal & waktu', p != null ? akWaktu(p.createdAt) : '29 Nov 2026, 19:41'),
          const Divider(height: 20, color: KP.line),
          _pmeta('Diajukan oleh', p?.requestedBy ?? 'Purchasing 1'),
          if (supplier.trim().isNotEmpty) ...[
            const Divider(height: 20, color: KP.line),
            _pmeta('Supplier', supplier),
          ],
        ])),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: PurchaseTokens.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text('Barang dipesan', style: ks(16, w: FontWeight.w700, c: KP.navy)),
            ),
            const Divider(height: 1, color: KP.line),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text('Belum ada item pada PO ini.', style: ks(13, c: KP.inkSoft)),
                  ),
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: KP.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(items[i].$1, style: ks(14, w: FontWeight.w600, c: KP.ink)),
                          const SizedBox(height: 2),
                          Text('${items[i].$2} × ${items[i].$3}',
                              style: ks(13, w: FontWeight.w400, c: KP.inkSoft)),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Text(items[i].$4, textAlign: TextAlign.right, style: ks(14, w: FontWeight.w700, c: KP.ink)),
                    ]),
                  ),
                ],
              ]),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(color: KP.cream, border: Border(top: BorderSide(color: KP.line))),
              child: Row(children: [
                Expanded(child: Text('Total PO', style: ks(14, w: FontWeight.w600, c: KP.brown))),
                Text(total, style: ks(16, w: FontWeight.w700, c: KP.navy)),
              ]),
            ),
          ]),
        ),
      ]),
      bottom: [
        if (diterima)
          AkButton('Lihat Detail Terima', () => Navigator.push(context,
              slideFromRightRoute(DetailRiwayatTerimaPage(poCode: kode)))),
        // PO sudah disetujui tapi belum lengkap: kalau sudah ada penerimaan
        // (sebagian), tombol langsung membuka riwayat terimanya.
        if (dikirim)
          ListenableBuilder(
            listenable: ReceiptService.instance,
            builder: (context, _) {
              final adaTerima = ReceiptService.instance.of(kode).isNotEmpty;
              return adaTerima
                  ? AkButton('Lihat Riwayat Terima', () => Navigator.push(context,
                  slideFromRightRoute(DetailRiwayatTerimaPage(poCode: kode))))
                  : const AkButton('Belum ada riwayat terima', null);
            },
          ),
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

Widget _reqInfo(String label, String value) => Row(children: [
  Text(label, style: ks(12.5, w: FontWeight.w600, c: KColors.rust)),
  const SizedBox(width: 12),
  Expanded(
    child: Text(value,
        textAlign: TextAlign.right, style: ks(12.5, w: FontWeight.w500, c: KColors.inkSoft)),
  ),
]);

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

    final rs = r?.status ??
        switch (s) {
          AkStatus.diproses => RestockStatus.diproses,
          AkStatus.selesai => RestockStatus.selesai,
          AkStatus.ditolak => RestockStatus.ditolak,
          _ => RestockStatus.menunggu,
        };
    final tAjukan = _shortDT(r?.waktu);
    final tVerif = _shortDT(r?.tglVerifikasi);
    final tPo = _shortDT(r?.poDibuat ?? r?.tglPurchasing);
    final steps = switch (rs) {
      RestockStatus.menunggu => [
        HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
        const HorizontalCheckpointStep(label: 'Review Owner', active: true),
        const HorizontalCheckpointStep(label: 'Proses PO'),
      ],
      RestockStatus.diproses => [
        HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
        HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
        HorizontalCheckpointStep(label: 'Proses PO', time: tPo, active: true),
      ],
      RestockStatus.selesai => [
        HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
        HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
        HorizontalCheckpointStep(label: 'PO Dibuat', time: tPo, done: true),
      ],
      RestockStatus.ditolak => [
        HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
        HorizontalCheckpointStep(label: 'Ditolak Owner', time: tVerif, rejected: true),
      ],
    };
    final items = r != null
        ? [for (final it in r.items) (it.bahan.nama, it.teks)]
        : [for (int i = 0; i < 3; i++) ('Biji Kopi Arabika', '18 g')];
    final dibutuhkan = r != null ? akTanggal(r.dibutuhkanSebelum) : '27 November 2026';

    return _scaffold(
      'Detail Request',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: KColors.iconBg, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.assignment_outlined, color: KColors.brown, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(kode, style: ks(20, w: FontWeight.w800, c: KColors.brown))),
              KPill.status(rs.label, size: 12),
            ]),
            const Divider(height: 24, color: KP.line),
            _reqInfo('Tanggal & Waktu', r != null ? akWaktu(r.waktu) : '29 Nov 2026, 19:41'),
            const SizedBox(height: 6),
            _reqInfo('Diajukan Oleh', r?.diajukanOleh ?? 'Kitchen Staff 1'),
            const SizedBox(height: 18),
            HorizontalCheckpointStepper(steps: steps),
          ]),
        ),
        if (rs == RestockStatus.ditolak) ...[
          const SizedBox(height: 12),
          RejectReasonSection(reason: r?.alasanTolak ?? 'Masih Banyak Stok'),
        ],
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Text('Daftar Produk', style: ks(18, w: FontWeight.w700, c: KP.navy))),
          Text('${items.length} item', style: ks(13, w: FontWeight.w600, c: KP.inkSoft)),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: KP.cream,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: KP.line),
          ),
          child: Row(children: [
            Text('Dibutuhkan Sebelum', style: ks(12.5, w: FontWeight.w600, c: KP.brown)),
            const Spacer(),
            Text(dibutuhkan, style: ks(13.5, w: FontWeight.w700, c: KP.ink)),
          ]),
        ),
        const SizedBox(height: 12),
        for (final it in items) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: kCardDecoration(),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: KP.cream, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.inventory_2_outlined, color: KP.brown, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(it.$1, style: ks(14.5, w: FontWeight.w700, c: KP.ink))),
              const SizedBox(width: 12),
              Text(it.$2, style: ks(14, w: FontWeight.w700, c: KP.brown)),
            ]),
          ),
          const SizedBox(height: 10),
        ],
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
                slideFromRightRoute(DetailPoPage(status: akDariPoStatus(po.status), po: po)));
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
            backgroundColor: KP.bg,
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
        final isMenunggu = session.status == OpnameStatus.menunggu;

        return Scaffold(
          backgroundColor: KP.bg,
          body: Column(
            children: [
              const AkTopBar('Detail Hasil Opname'),
              Expanded(
                child: AdaptiveCenteredPane(
                  child: HasilOpnameView(
                    session: session,
                    banner: isMenunggu,
                    showSubmittedInfo: true,
                  ),
                ),
              ),
              if (isMenunggu)
                AdaptiveCenteredPane(
                  child: AkBottom([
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
                  ]),
                ),
            ],
          ),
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
    return _scaffold(
      'Detail Transaksi',
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _pcard(Row(children: [
          Expanded(child: Text(t.code, style: ks(20, w: FontWeight.w700, c: KP.ink))),
          const SizedBox(width: 8),
          AkBadge(akDariTrxStatus(t.status)),
        ])),
        const SizedBox(height: 12),
        _pcard(Column(children: [
          _pmeta('Tanggal & waktu', akWaktu(t.createdAt)),
          const Divider(height: 20, color: KP.line),
          _pmeta('Kasir', t.cashierName),
          const Divider(height: 20, color: KP.line),
          _pmeta('Metode pembayaran', t.paymentMethod),
        ])),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: PurchaseTokens.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text('Detail pesanan', style: ks(16, w: FontWeight.w700, c: KP.navy)),
            ),
            const Divider(height: 1, color: KP.line),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [
                for (int i = 0; i < t.items.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: KP.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.items[i].name, style: ks(14, w: FontWeight.w600, c: KP.ink)),
                          const SizedBox(height: 2),
                          Text('${t.items[i].qty} × ${akRupiah(t.items[i].price)}',
                              style: ks(13, w: FontWeight.w400, c: KP.inkSoft)),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Text(akRupiah(t.items[i].subtotal),
                          textAlign: TextAlign.right, style: ks(14, w: FontWeight.w700, c: KP.ink)),
                    ]),
                  ),
                ],
              ]),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(color: KP.cream, border: Border(top: BorderSide(color: KP.line))),
              child: Row(children: [
                Expanded(child: Text('Total (${t.itemCount} Item)', style: ks(14, w: FontWeight.w600, c: KP.brown))),
                Text(akRupiah(t.total), style: ks(16, w: FontWeight.w700, c: KP.navy)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
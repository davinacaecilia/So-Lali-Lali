import 'package:flutter/material.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar, kCardDecoration;
import '../../kitchen/kitchen_model.dart'
    show KitchenStore, RestockItem, RestockRequest, formatTanggalPanjang;
import '../../kitchen/kitchen_widgets.dart'
    show
        HorizontalCheckpointStep,
        HorizontalCheckpointStepper,
        KPill,
        RejectReasonSection;
import '../../models/purchase_order.dart' show poWaktu;
import '../../services/po_service.dart' show PoService;
import '../../widgets/adaptive_layout.dart';
import '../partials/status_badge.dart';
import '../purchase/buat_po.dart';
import '../purchase/detail_po.dart' show DetailPoPage;
import '../purchase/purchase_widgets.dart' show PurchaseTokens, kPurchaseAccent;

enum RequestStage {
  menungguOwner,
  diprosesPurchasing,
  poMenungguVerifikasi,
  poSelesai,
  requestDitolak,
  poDitolak,
}

enum _PoTag { belumPo, sudahPo }

class _Product {
  final String name;
  final String qty;
  final _PoTag? tag;
  const _Product(this.name, this.qty, {this.tag});
}

class DetailRequestPage extends StatelessWidget {
  final String code;
  final String date;
  final String requestedBy;
  final AppStatus status;
  final RequestStage? stage;
  final String? rejectReason;

  const DetailRequestPage({
    super.key,
    this.code = '',
    this.date = '',
    this.requestedBy = '',
    this.status = AppStatus.selesai,
    this.stage,
    this.rejectReason,
  });

  RestockRequest? get _req =>
      KitchenStore.instance.requests.where((r) => r.kode == code).firstOrNull;

  RequestStage get _stage {
    if (stage != null) return stage!;
    switch (status) {
      case AppStatus.menunggu:
        return RequestStage.menungguOwner;
      case AppStatus.diproses:
        return RequestStage.diprosesPurchasing;
      case AppStatus.selesai:
      case AppStatus.disetujui:
        return RequestStage.poSelesai;
      case AppStatus.ditolak:
        return RequestStage.requestDitolak;
    }
  }

  String get _statusLabel {
    switch (_stage) {
      case RequestStage.menungguOwner:
        return 'Menunggu';
      case RequestStage.diprosesPurchasing:
      case RequestStage.poMenungguVerifikasi:
        return 'Diproses';
      case RequestStage.poSelesai:
        return 'Selesai';
      case RequestStage.requestDitolak:
      case RequestStage.poDitolak:
        return 'Ditolak';
    }
  }

  bool get _isRejected =>
      _stage == RequestStage.requestDitolak || _stage == RequestStage.poDitolak;

  static const _bln = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String? _shortTime(DateTime? d) => d == null
      ? null
      : '${d.day} ${_bln[d.month - 1]}\n'
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  List<HorizontalCheckpointStep> get _steps {
    final r = _req;
    final tAjukan = _shortTime(r?.waktu);
    final tVerif = _shortTime(r?.tglVerifikasi);
    final tPo = _shortTime(r?.poDibuat ?? r?.tglPurchasing);

    switch (_stage) {
      case RequestStage.menungguOwner:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          const HorizontalCheckpointStep(label: 'Review Owner', active: true),
          const HorizontalCheckpointStep(label: 'Proses PO'),
        ];
      case RequestStage.diprosesPurchasing:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
          HorizontalCheckpointStep(label: 'Proses PO', time: tPo, active: true),
        ];
      case RequestStage.poMenungguVerifikasi:
      case RequestStage.poSelesai:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
          HorizontalCheckpointStep(label: 'PO Dibuat', time: tPo, done: true),
        ];
      case RequestStage.requestDitolak:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(
            label: 'Ditolak Owner',
            time: tVerif,
            rejected: true,
          ),
        ];
      case RequestStage.poDitolak:
        return [
          HorizontalCheckpointStep(label: 'Diajukan', time: tAjukan, done: true),
          HorizontalCheckpointStep(label: 'Disetujui', time: tVerif, done: true),
          HorizontalCheckpointStep(
            label: 'PO Ditolak',
            time: tPo,
            rejected: true,
          ),
        ];
    }
  }

  List<_Product> get _products => [
        for (final it in _req?.items ?? const <RestockItem>[])
          _Product(
            it.bahan.nama,
            it.teks,
            tag: _stage == RequestStage.diprosesPurchasing
                ? (PoService.instance.supplierUntuk(code, it.bahan.nama) != null
                    ? _PoTag.sudahPo
                    : _PoTag.belumPo)
                : null,
          ),
      ];

  String? get _buttonLabel {
    switch (_stage) {
      case RequestStage.poSelesai:
        return 'Lihat Detail Purchase Order';
      case RequestStage.diprosesPurchasing:
        return 'Buat Purchase Order';
      default:
        return null;
    }
  }

  void _onButtonTap(BuildContext context) {
    if (_stage == RequestStage.poSelesai) {
      final po = PoService.instance.orders
          .where((o) => o.requestCode == code)
          .firstOrNull;
      if (po == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PO untuk request ini belum ditemukan')),
        );
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailPoPage(po: po)),
      );
    }
    if (_stage == RequestStage.diprosesPurchasing) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BuatPoPage.dariRequest(
            requestCode: code,
            items: [
              for (final it in _req?.items ?? const <RestockItem>[])
                BuatPoItem(
                  ingredientId: it.bahan.id,
                  name: it.bahan.nama,
                  qty: it.jumlah,
                  unit: it.bahan.satuan,
                  sudahPo:
                      PoService.instance.supplierUntuk(code, it.bahan.nama) !=
                          null,
                  supplier:
                      PoService.instance.supplierUntuk(code, it.bahan.nama),
                ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayDate =
        date.isNotEmpty ? date : (_req == null ? '-' : poWaktu(_req!.waktu));
    final displayRequester =
        requestedBy.isNotEmpty ? requestedBy : (_req?.diajukanOleh ?? '-');
    final buttonLabel = _buttonLabel;

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Detail Request'),
          Expanded(
            child: AdaptiveCenteredPane(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: PurchaseTokens.card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: KP.cream,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.assignment_outlined,
                                color: KP.brown,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                code.isEmpty ? 'Request' : code,
                                style: ks(20, w: FontWeight.w800, c: KP.brown),
                              ),
                            ),
                            const SizedBox(width: 8),
                            KPill.status(_statusLabel, size: 12),
                          ],
                        ),
                        const Divider(height: 24, color: KP.line),
                        _MetaRow(label: 'Tanggal & Waktu', value: displayDate),
                        const SizedBox(height: 6),
                        _MetaRow(label: 'Diajukan Oleh', value: displayRequester),
                        const SizedBox(height: 18),
                        HorizontalCheckpointStepper(steps: _steps),
                      ],
                    ),
                  ),
                  if (_isRejected) ...[
                    const SizedBox(height: 12),
                    RejectReasonSection(
                      reason: rejectReason ?? _req?.alasanTolak ?? '-',
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Daftar Produk',
                          style: ks(18, w: FontWeight.w700, c: KP.navy),
                        ),
                      ),
                      Text(
                        '${_products.length} item',
                        style: ks(13, w: FontWeight.w600, c: KP.inkSoft),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: KP.cream,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: KP.line),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'Dibutuhkan Sebelum',
                          style: ks(12.5, w: FontWeight.w600, c: KP.brown),
                        ),
                        const Spacer(),
                        Text(
                          _req == null
                              ? '-'
                              : formatTanggalPanjang(_req!.dibutuhkanSebelum),
                          style: ks(13.5, w: FontWeight.w700, c: KP.ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final p in _products) ...[
                    _ProductCard(product: p),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            ),
          ),
          if (buttonLabel != null)
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: KP.line)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).padding.bottom + 14,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => _onButtonTap(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPurchaseAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(PurchaseTokens.buttonRadius),
                    ),
                  ),
                  child: Text(
                    buttonLabel,
                    style: ks(15, w: FontWeight.w700, c: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: ks(12.5, w: FontWeight.w600, c: KP.brown)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: ks(12.5, w: FontWeight.w500, c: KP.inkSoft),
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  final _Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final isSudah = product.tag == _PoTag.sudahPo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: kCardDecoration(),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: KP.cream,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: KP.brown,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: product.tag != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: ks(14.5, w: FontWeight.w700, c: KP.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product.qty,
                        style: ks(12.5, w: FontWeight.w600, c: KP.inkSoft),
                      ),
                    ],
                  )
                : Text(
                    product.name,
                    style: ks(14.5, w: FontWeight.w700, c: KP.ink),
                  ),
          ),
          if (product.tag != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSudah
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFF4E5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isSudah ? 'Sudah PO' : 'Belum PO',
                style: ks(
                  11.5,
                  w: FontWeight.w700,
                  c: isSudah ? const Color(0xFF2E7D32) : KP.orange,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(width: 12),
            Text(
              product.qty,
              style: ks(14, w: FontWeight.w700, c: KP.brown),
            ),
          ],
        ],
      ),
    );
  }
}

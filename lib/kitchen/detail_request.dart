import 'package:flutter/material.dart';

import '../kasir/kasir_model.dart'; // formatWaktu
import '../kasir/kasir_theme.dart';
import '../purchasing/purchase/purchase_widgets.dart'
    show PurchaseStatusColors, PurchaseTokens, kPurchaseAccent;
import 'kitchen_chrome.dart' show KP, KitchenTopBar;
import 'kitchen_model.dart';

class DetailRequestPage extends StatelessWidget {
  final RestockRequest request;
  const DetailRequestPage({super.key, required this.request});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: KitchenStore.instance,
    builder: (context, _) => _body(context),
  );

  String _jam(DateTime? d) => d == null
      ? ''
      : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  String _deskripsi(RestockRequest r) => switch (r.status) {
    RestockStatus.menunggu => 'Owner sedang mereview request ini.',
    RestockStatus.diproses =>
      'Owner sudah menyetujui. Request sedang diproses Purchasing.',
    RestockStatus.selesai => 'PO sudah dibuat oleh Purchasing.',
    RestockStatus.ditolak =>
      'Request ditolak: ${r.alasanTolak ?? 'Ditolak oleh Owner'}',
  };

  Widget _body(BuildContext context) {
    final r = request;
    final c = PurchaseStatusColors.standard;
    final (bg, fg) = switch (r.status) {
      RestockStatus.menunggu => (c.waitingBg, c.waitingFg),
      RestockStatus.diproses => (c.shippingBg, c.shippingFg),
      RestockStatus.selesai => (c.receivedBg, c.receivedFg),
      RestockStatus.ditolak => (c.rejectedBg, c.rejectedFg),
    };
    final banner = switch (r.status) {
      RestockStatus.menunggu => (
        Icons.access_time_rounded,
        'Menunggu persetujuan Owner.',
      ),
      RestockStatus.diproses => (
        Icons.local_shipping_outlined,
        'Sedang diproses Purchasing.',
      ),
      RestockStatus.selesai => (
        Icons.check_circle_outline_rounded,
        'PO berhasil dibuat.',
      ),
      RestockStatus.ditolak => (null, ''),
    };

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Detail Request'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------- HERO STATUS CARD ----------
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: PurchaseTokens.card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.kode,
                                style: ks(20, w: FontWeight.w700, c: KP.ink),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _Pill(label: r.status.label, bg: bg, fg: fg),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _deskripsi(r),
                          style: ks(13, w: FontWeight.w400, c: KP.inkSoft, h: 1.4),
                        ),
                        if (banner.$1 != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(banner.$1, size: 20, color: fg),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    banner.$2,
                                    style: ks(13, w: FontWeight.w600, c: fg),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        _RequestStepper(
                          status: r.status,
                          diajukan: _jam(r.waktu),
                          verifikasi: _jam(r.tglVerifikasi),
                          poDibuat: _jam(r.poDibuat ?? r.tglPurchasing),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ---------- INFO META ----------
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: PurchaseTokens.card(),
                    child: Column(
                      children: [
                        _MetaRow(label: 'Tanggal & waktu', value: formatWaktu(r.waktu)),
                        const Divider(height: 20, color: KP.line),
                        _MetaRow(label: 'Diajukan oleh', value: r.diajukanOleh),
                        const Divider(height: 20, color: KP.line),
                        _MetaRow(
                          label: 'Dibutuhkan sebelum',
                          value: formatTanggalPanjang(r.dibutuhkanSebelum),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ---------- DAFTAR PRODUK ----------
                  Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: PurchaseTokens.card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                          child: Text('Daftar produk',
                              style: ks(16, w: FontWeight.w700, c: KP.navy)),
                        ),
                        const Divider(height: 1, color: KP.line),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: [
                              for (int i = 0; i < r.items.length; i++) ...[
                                if (i > 0) const Divider(height: 1, color: KP.line),
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(r.items[i].bahan.nama,
                                            style: ks(14,
                                                w: FontWeight.w600, c: KP.ink)),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(r.items[i].teks,
                                          style: ks(14,
                                              w: FontWeight.w700, c: KP.ink)),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Pill({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(PurchaseTokens.pillRadius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: ks(11, w: FontWeight.w700, c: fg)),
      ],
    ),
  );
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(label, style: ks(13, w: FontWeight.w400, c: KP.inkSoft)),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          value.isEmpty ? '-' : value,
          textAlign: TextAlign.right,
          style: ks(13, w: FontWeight.w600, c: KP.ink),
        ),
      ),
    ],
  );
}

/// Stepper 3 langkah: Diajukan -> Disetujui Owner -> PO Dibuat.
class _RequestStepper extends StatelessWidget {
  final RestockStatus status;
  final String diajukan, verifikasi, poDibuat;
  const _RequestStepper({
    required this.status,
    required this.diajukan,
    required this.verifikasi,
    required this.poDibuat,
  });

  int get _active => switch (status) {
    RestockStatus.menunggu || RestockStatus.ditolak => 1,
    RestockStatus.diproses => 2,
    RestockStatus.selesai => 3,
  };

  @override
  Widget build(BuildContext context) {
    final c = PurchaseStatusColors.standard;
    final active = _active;
    final ditolak = status == RestockStatus.ditolak;
    final ringColor = switch (status) {
      RestockStatus.ditolak => c.rejectedFg,
      RestockStatus.menunggu => c.waitingFg,
      RestockStatus.diproses => c.shippingFg,
      RestockStatus.selesai => kPurchaseAccent,
    };
    final steps = [
      ('Diajukan', diajukan),
      (
        'Disetujui Owner',
        status == RestockStatus.menunggu ? '' : verifikasi,
      ),
      ('PO Dibuat', status == RestockStatus.selesai ? poDibuat : ''),
    ];

    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: KP.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: active > i - 1 ? 1.0 : 0.0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.receivedFg,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              _Node(
                done: i < active,
                active: i == active,
                rejected: i == active && ditolak,
                doneColor: c.receivedFg,
                activeColor: ringColor,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < steps.length; i++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      steps[i].$1,
                      textAlign: TextAlign.center,
                      style: ks(
                        11,
                        w: i <= active ? FontWeight.w700 : FontWeight.w500,
                        c: i <= active ? KP.ink : KP.inkSoft,
                      ),
                    ),
                    if (steps[i].$2.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(steps[i].$2,
                          textAlign: TextAlign.center,
                          style: ks(10, c: KP.inkSoft)),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Node extends StatelessWidget {
  final bool done, active, rejected;
  final Color doneColor, activeColor;
  const _Node({
    required this.done,
    required this.active,
    required this.rejected,
    required this.doneColor,
    required this.activeColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: 26,
    height: 26,
    decoration: BoxDecoration(
      color: done ? doneColor : (rejected ? activeColor : Colors.white),
      shape: BoxShape.circle,
      border: Border.all(
        color: done ? doneColor : (active ? activeColor : KP.line),
        width: active ? 2.5 : 1.5,
      ),
    ),
    child: done
        ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
        : rejected
            ? const Icon(Icons.close_rounded, size: 15, color: Colors.white)
            : active
                ? Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: activeColor, shape: BoxShape.circle),
                    ),
                  )
                : null,
  );
}

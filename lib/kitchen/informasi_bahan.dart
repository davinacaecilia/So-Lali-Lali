import 'package:flutter/material.dart';
import 'kitchen_widgets.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../constants/ingredient_options.dart' show formatQty;
import '../models/ingredient.dart' show Ingredient, Batch;
import '../services/ingredient_service.dart' show IngredientService;
import '../widgets/adaptive_layout.dart';
import '../widgets/opname_photo.dart' show showOpnamePhotoPreview;
import 'kitchen_inventory.dart';
import 'kitchen_model.dart' show StokStatus, StokStatusX, formatTanggalPanjang;
import 'request_restock.dart';

class InformasiBahanPage extends StatefulWidget {
  final Ingredient bahan;
  final bool embedded;
  const InformasiBahanPage({
    super.key,
    required this.bahan,
    this.embedded = false,
  });

  @override
  State<InformasiBahanPage> createState() => _InformasiBahanPageState();
}

class _InformasiBahanPageState extends State<InformasiBahanPage> {
  // Batch urut kedaluwarsa terdekat (FEFO), batch kosong disembunyikan.
  late Stream<List<Batch>> _batchStream =
      IngredientService.instance.watchBatches(widget.bahan.id);

  @override
  void didUpdateWidget(covariant InformasiBahanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bahan.id != widget.bahan.id) {
      _batchStream = IngredientService.instance.watchBatches(widget.bahan.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = KitchenInventory.instance;
    return ListenableBuilder(
      listenable: inv,
      builder: (context, _) {
        final bahan = inv.bahanById(widget.bahan.id) ?? widget.bahan;
        return StreamBuilder<List<Batch>>(
          stream: _batchStream,
          builder: (context, snap) =>
              _halaman(context, bahan, snap.data ?? const [], snap),
        );
      },
    );
  }

  Widget _halaman(
    BuildContext context,
    Ingredient bahan,
    List<Batch> batches,
    AsyncSnapshot<List<Batch>> snap,
  ) {
    final content = ListView(
      padding: const EdgeInsets.fromLTRB(25, 19, 25, 30),
      children: [
                Stack(
                  children: [
                    GestureDetector(
                      onTap: (bahan.photoUrl != null && bahan.photoUrl!.isNotEmpty)
                          ? () => showOpnamePhotoPreview(
                                context,
                                photoUrl: bahan.photoUrl,
                                title: bahan.name,
                              )
                          : null,
                      child: KImage(
                        bahan.photoUrl ?? '',
                        height: 168,
                        radius: 8,
                        width: double.infinity,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _StatusLabel(status: stokStatusOf(bahan)),
                    ),
                    if (bahan.photoUrl != null && bahan.photoUrl!.isNotEmpty)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.zoom_out_map_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(bahan.name, style: ks(24, w: FontWeight.w800, h: 1.2)),
                Text(bahan.category.label, style: ks(12, c: KColors.inkSoft)),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 6,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _infoRow(
                        'Stok Minimal',
                        formatQty(bahan.minStock, bahan.unit),
                        border: true,
                      ),
                      _infoRow(
                        'Batas Kadaluwarsa',
                        '${bahan.shelfLifeValue} ${bahan.shelfLifeUnit}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Persediaan',
                        style: ks(20, w: FontWeight.w700, c: KColors.navy),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        slideRoute(
                          builder: (_) => RequestRestockPage(bahanAwal: toBahanStok(bahan)),
                        ),
                      ),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: KP.orange,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(height: 1, color: KP.line),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: KColors.creamField,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total ${formatQty(bahan.totalStock, bahan.unit)} dalam ${batches.length} batch',
                        style: ks(15, w: FontWeight.w600),
                      ),
                      Text(
                        'Diurutkan dari tanggal kadaluwarsa terdekat',
                        style: ks(12, c: KColors.rust),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (snap.hasError)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Gagal memuat persediaan',
                        style: ks(14, c: KColors.muted),
                      ),
                    ),
                  )
                else if (!snap.hasData)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (batches.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Belum ada persediaan',
                        style: ks(14, c: KColors.muted),
                      ),
                    ),
                  ),
                for (final b in batches) _BatchCard(bahan: bahan, batch: b),
              ],
            );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Informasi Bahan'),
          Expanded(
            child: AdaptiveCenteredPane(maxWidth: 820, child: content),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool border = false}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: border
            ? const Border(bottom: BorderSide(color: KColors.divider))
            : null,
      ),
      child: Row(
        children: [
          Text(label, style: ks(14, c: KColors.rust)),
          const Spacer(),
          Text(value, style: ks(14, w: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  final StokStatus status;
  const _StatusLabel({required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (status) {
      StokStatus.aman => (
        const Color(0xFFC9F2D3),
        const Color(0xFF14663A),
        Icons.check_circle,
      ),
      StokStatus.menipis => (
        const Color(0xFFFFEFB5),
        const Color(0xFF8A5A00),
        Icons.warning_rounded,
      ),
      StokStatus.habis => (KColors.redBg, KColors.red, Icons.cancel),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            'Stok ${status.label}',
            style: ks(12, w: FontWeight.w700, c: fg),
          ),
        ],
      ),
    );
  }
}

class _BatchCard extends StatelessWidget {
  final Ingredient bahan;
  final Batch batch;
  const _BatchCard({required this.bahan, required this.batch});

  @override
  Widget build(BuildContext context) {
    final menipis = batch.quantity <= bahan.minStock;
    final expired = batch.isExpired || batch.isExpiringSoon;
    final adaPeringatan = menipis || expired;

    final sisa = batch.daysLeft;
    final teksKadaluwarsa = sisa < 0
        ? 'Sudah kadaluwarsa'
        : (sisa <= 1
              ? 'Kadaluwarsa dalam 24 jam'
              : 'Kadaluwarsa dalam $sisa hari');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      // Garis tepi di atas isi supaya ujung bawah tidak tertutup warna.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: adaPeringatan ? KColors.brown : KP.orange,
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              children: [
                // Wrap: label turun ke baris baru kalau tidak muat.
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(batch.label, style: ks(16, w: FontWeight.w700)),
                      if (menipis) _warnPill('Stok Menipis'),
                      if (expired) _warnPill('Akan Kadaluwarsa'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _row('Stok', formatQty(batch.quantity, bahan.unit)),
                const SizedBox(height: 6),
                _row('Baik Sebelum', formatTanggalPanjang(batch.expiryDate)),
              ],
            ),
          ),
          if (adaPeringatan)
            Container(
              width: double.infinity,
              color: KColors.peach,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (menipis)
                    _alert(
                      'Stok Mencapai Batas Minimal',
                      'Segera ajukan restock bahan.',
                    ),
                  if (menipis && expired) const SizedBox(height: 10),
                  if (expired)
                    _alert(teksKadaluwarsa, 'Gunakan batch ini lebih dulu.'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Row(
    children: [
      Text(label, style: ks(14, c: KColors.inkSoft)),
      const Spacer(),
      Text(value, style: ks(14, w: FontWeight.w700)),
    ],
  );

  Widget _warnPill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: KColors.peach,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          size: 12,
          color: KColors.rustDark,
        ),
        const SizedBox(width: 3),
        Text(
          text,
          style: ks(12, w: FontWeight.w700, c: KColors.rustDark),
        ),
      ],
    ),
  );

  Widget _alert(String judul, String isi) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 1),
        child: Icon(Icons.error, size: 18, color: KColors.rustDark),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              judul,
              style: ks(13, w: FontWeight.w700, c: KColors.rustDark),
            ),
            Text(isi, style: ks(13, c: KColors.rustDark)),
          ],
        ),
      ),
    ],
  );
}

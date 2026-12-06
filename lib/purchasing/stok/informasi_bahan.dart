import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show cloudinaryResize;
import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../kitchen/kitchen_inventory.dart'
    show KitchenInventory, ikonKategoriBahan;
import '../../models/ingredient.dart' show Batch, Ingredient;
import '../../services/ingredient_service.dart' show IngredientService;
import '../purchase/buat_po.dart' show BuatPoPage;
import '../purchase/purchase_page.dart' show PurchasePage;
import '../purchase/purchase_widgets.dart' show PressScale, PurchaseTokens;
import 'filter_bahan.dart' show StokStatus;
import 'stock_detail_widgets.dart';

/// Cache sesi lokal untuk daftar batch terakhir per ingredientId agar langsung
/// tampil saat halaman dibuka sambil memperbarui di latar belakang.
final Map<String, List<Batch>> _batchSessionCache = {};

class InformasiBahanPage extends StatefulWidget {
  final Ingredient bahan;

  const InformasiBahanPage({super.key, required this.bahan});

  @override
  State<InformasiBahanPage> createState() => _InformasiBahanPageState();
}

class _InformasiBahanPageState extends State<InformasiBahanPage> {
  int _streamEpoch = 0;
  late Stream<List<Batch>> _batchStream;

  @override
  void initState() {
    super.initState();
    KitchenInventory.instance.start();
    _batchStream = IngredientService.instance.watchBatches(widget.bahan.id);
  }

  Future<void> _onRefresh() async {
    setState(() {
      _streamEpoch++;
      _batchStream = IngredientService.instance.watchBatches(widget.bahan.id);
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) HapticFeedback.lightImpact();
  }

  void _openPurchase() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PurchasePage()),
    );
  }

  void _openBuatPo() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BuatPoPage.manual()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    const theme = StockDetailTheme.standard;

    return Theme(
      data: baseTheme.copyWith(extensions: const [theme]),
      child: Scaffold(
        backgroundColor: theme.background,
        body: Column(
          children: [
            _SimpleAppBar(onBack: () => Navigator.pop(context)),
            Expanded(
              child: ListenableBuilder(
                listenable: KitchenInventory.instance,
                builder: (context, _) {
                  final bahan =
                      KitchenInventory.instance.bahanById(widget.bahan.id) ??
                          widget.bahan;

                  return StreamBuilder<List<Batch>>(
                    key: ValueKey(_streamEpoch),
                    stream: _batchStream,
                    builder: (context, snap) {
                      if (snap.hasData) {
                        _batchSessionCache[bahan.id] = snap.data!;
                      }

                      final cached = _batchSessionCache[bahan.id];
                      final live = snap.data ?? cached;
                      final isLoading =
                          snap.connectionState == ConnectionState.waiting &&
                              live == null;

                      final allBatches = (live ?? const <Batch>[])
                          .where((b) => b.quantity > 0)
                          .toList()
                        ..sort(
                          (a, b) => a.expiryDate.compareTo(b.expiryDate),
                        );

                      // Total stok: pakai jumlah batch bila tersedia, fallback ke totalStock.
                      final totalStock = allBatches.isNotEmpty
                          ? allBatches.fold<int>(
                              0,
                              (sum, b) => sum + b.quantity,
                            )
                          : bahan.totalStock;
                      final status =
                          computeStockStatus(totalStock, bahan.minStock);

                      // Batch non-expired pertama sesuai urutan FEFO.
                      final firstNonExpiredId = allBatches
                          .where((b) => computeDaysLeft(b.expiryDate) >= 0)
                          .firstOrNull
                          ?.id;

                      return RefreshIndicator(
                        color: theme.accent,
                        backgroundColor: Colors.white,
                        onRefresh: _onRefresh,
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                20,
                                16,
                                20,
                                MediaQuery.paddingOf(context).bottom + 24,
                              ),
                              sliver: SliverList(
                                delegate: SliverChildListDelegate([
                                  _BahanHeader(bahan: bahan),
                                  const SizedBox(height: 16),
                                  StockSummaryCard(
                                    ingredient: bahan,
                                    totalBaseQty: totalStock,
                                  ),
                                  if (status == StokStatus.menipis ||
                                      status == StokStatus.habis) ...[
                                    const SizedBox(height: 12),
                                    LowStockBanner(
                                      status: status,
                                      onCreatePo: _openBuatPo,
                                    ),
                                  ],
                                  const SizedBox(height: 24),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Text(
                                              'Persediaan',
                                              style: ks(
                                                16,
                                                w: FontWeight.w700,
                                                c: theme.ink,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${allBatches.length} batch',
                                              style: ks(
                                                13,
                                                w: FontWeight.w500,
                                                c: theme.inkSoft,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Semantics(
                                        label: 'Tambah batch lewat Purchase',
                                        button: true,
                                        child: OutlinedButton.icon(
                                          onPressed: _openPurchase,
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(0, 44),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            backgroundColor: Colors.white,
                                            side: BorderSide(color: theme.navy),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                          icon: Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                            color: theme.navy,
                                          ),
                                          label: Text(
                                            'Tambah batch',
                                            style: ks(
                                              12.5,
                                              w: FontWeight.w700,
                                              c: theme.navy,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (isLoading)
                                    const StockDetailSkeleton()
                                  else if (snap.hasError && live == null)
                                    _ErrorBatchesCard(
                                      onRetry: _onRefresh,
                                    )
                                  else if (allBatches.isEmpty)
                                    _EmptyBatchesCard(
                                      onAddBatch: _openPurchase,
                                    )
                                  else
                                    for (final b in allBatches) ...[
                                      BatchCard(
                                        batch: b,
                                        ingredient: bahan,
                                        useFirst: b.id == firstNonExpiredId,
                                        onTap: () => showBatchDetailSheet(
                                          context: context,
                                          batch: b,
                                          ingredient: bahan,
                                          useFirst: b.id == firstNonExpiredId,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                ]),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimpleAppBar extends StatelessWidget {
  final VoidCallback onBack;

  const _SimpleAppBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(bottom: BorderSide(color: theme.border)),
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
                  onTap: onBack,
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      color: theme.navy,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Informasi bahan',
                  style: ks(18, w: FontWeight.w700, c: theme.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BahanHeader extends StatelessWidget {
  final Ingredient bahan;

  const _BahanHeader({required this.bahan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    final hasPhoto = bahan.photoUrl != null && bahan.photoUrl!.isNotEmpty;
    final heroTag = 'bahan-photo-${bahan.id}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          label: hasPhoto
              ? 'Perbesar foto ${bahan.name}'
              : 'Ikon kategori ${bahan.category.label}',
          button: hasPhoto,
          child: GestureDetector(
            onTap: hasPhoto
                ? () {
                    Navigator.push(
                      context,
                      PageRouteBuilder<void>(
                        opaque: false,
                        barrierColor: Colors.black87,
                        transitionDuration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        pageBuilder: (_, __, ___) => _HeroPhotoViewer(
                          heroTag: heroTag,
                          photoUrl: bahan.photoUrl!,
                          title: bahan.name,
                        ),
                      ),
                    );
                  }
                : null,
            child: Hero(
              tag: heroTag,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: theme.surfaceTint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasPhoto
                    ? Image.network(
                        cloudinaryResize(bahan.photoUrl!, width: 240),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          ikonKategoriBahan(bahan.categoryKey),
                          size: 30,
                          color: KP.brown,
                        ),
                      )
                    : Icon(
                        ikonKategoriBahan(bahan.categoryKey),
                        size: 30,
                        color: KP.brown,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bahan.name,
                style: ks(22, w: FontWeight.w700, c: theme.ink, h: 1.2),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.surfaceTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.border),
                ),
                child: Text(
                  bahan.category.label,
                  style: ks(12, w: FontWeight.w600, c: theme.inkSoft),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroPhotoViewer extends StatelessWidget {
  final String heroTag;
  final String photoUrl;
  final String title;

  const _HeroPhotoViewer({
    required this.heroTag,
    required this.photoUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Hero(
                  tag: heroTag,
                  child: Image.network(
                    photoUrl,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(16, w: FontWeight.w700, c: Colors.white),
                    ),
                  ),
                  Semantics(
                    label: 'Tutup foto',
                    button: true,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBatchesCard extends StatelessWidget {
  final VoidCallback onAddBatch;

  const _EmptyBatchesCard({required this.onAddBatch});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Column(
        children: [
          Icon(Icons.inventory_2_outlined, size: 36, color: theme.inkSoft),
          const SizedBox(height: 10),
          Text(
            'Belum ada persediaan. Tambah batch saat barang masuk.',
            textAlign: TextAlign.center,
            style: ks(13.5, c: theme.inkSoft),
          ),
          const SizedBox(height: 14),
          PressScale(
            onTap: onAddBatch,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: theme.accent,
                borderRadius:
                    BorderRadius.circular(PurchaseTokens.buttonRadius),
              ),
              alignment: Alignment.center,
              child: Text(
                'Tambah batch',
                style: ks(13.5, w: FontWeight.w700, c: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBatchesCard extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorBatchesCard({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 22, color: theme.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Gagal memuat daftar batch',
              style: ks(13, c: theme.inkSoft),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            child: Text(
              'Coba lagi',
              style: ks(13, w: FontWeight.w700, c: theme.navy),
            ),
          ),
        ],
      ),
    );
  }
}

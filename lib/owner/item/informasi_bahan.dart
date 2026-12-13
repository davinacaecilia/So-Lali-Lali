import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kasir/kasir_theme.dart';
import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar;
import '../../models/ingredient.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../../purchasing/stok/informasi_bahan.dart' show StockBahanHeader;
import '../../purchasing/stok/stock_detail_widgets.dart'
    show
        BatchCard,
        LowStockBanner,
        StockDetailSkeleton,
        StockDetailTheme,
        StockSummaryCard,
        computeDaysLeft,
        computeStockStatus,
        shouldShowLowStockBanner,
        showBatchDetailSheet;
import '../../services/ingredient_service.dart';
import '../../widgets/adaptive_layout.dart';
import 'edit_bahan.dart';

class InformasiBahanPage extends StatefulWidget {
  final String ingredientId;
  final bool embedded;

  const InformasiBahanPage({
    super.key,
    required this.ingredientId,
    this.embedded = false,
  });

  @override
  State<InformasiBahanPage> createState() => _InformasiBahanPageState();
}

class _InformasiBahanPageState extends State<InformasiBahanPage> {
  int _streamEpoch = 0;
  late Stream<Ingredient?> _ingredientStream =
      IngredientService.instance.watchOne(widget.ingredientId);
  late Stream<List<Batch>> _batchStream =
      IngredientService.instance.watchBatches(widget.ingredientId);

  @override
  void didUpdateWidget(covariant InformasiBahanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ingredientId != widget.ingredientId) {
      _streamEpoch++;
      _ingredientStream =
          IngredientService.instance.watchOne(widget.ingredientId);
      _batchStream =
          IngredientService.instance.watchBatches(widget.ingredientId);
    }
  }

  Future<void> _onRefresh() async {
    setState(() {
      _streamEpoch++;
      _ingredientStream =
          IngredientService.instance.watchOne(widget.ingredientId);
      _batchStream =
          IngredientService.instance.watchBatches(widget.ingredientId);
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) HapticFeedback.lightImpact();
  }

  Future<void> _edit(Ingredient ing) async {
    final result = await Navigator.push<EditBahanResult>(
      context,
      slideFromRightRoute<EditBahanResult>(
        EditInformasiBahanPage(ingredient: ing),
      ),
    );
    if (!widget.embedded && result?.deleted == true && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    const theme = StockDetailTheme.standard;

    final streamBody = StreamBuilder<Ingredient?>(
      key: ValueKey('ing_$_streamEpoch'),
      stream: _ingredientStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              'Gagal memuat data bahan.',
              style: ks(15, c: theme.inkSoft),
            ),
          );
        }
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: KP.orange),
          );
        }
        final ing = snap.data;
        if (ing == null || !ing.isActive) {
          return Center(
            child: Text(
              'Bahan tidak ditemukan.',
              style: ks(15, c: theme.inkSoft),
            ),
          );
        }

        return StreamBuilder<List<Batch>>(
          key: ValueKey('batch_$_streamEpoch'),
          stream: _batchStream,
          builder: (context, batchSnap) {
            final isLoading =
                batchSnap.connectionState == ConnectionState.waiting &&
                    !batchSnap.hasData;
            final allBatches = (batchSnap.data ?? const <Batch>[])
                .where((b) => b.quantity > 0)
                .toList()
              ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

            final totalStock = allBatches.isNotEmpty
                ? allBatches.fold<int>(0, (sum, b) => sum + b.quantity)
                : ing.totalStock;
            final status = computeStockStatus(totalStock, ing.minStock);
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
                        StockBahanHeader(
                          bahan: ing,
                          trailing: OutlinedButton.icon(
                            onPressed: () => _edit(ing),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              backgroundColor: Colors.white,
                              side: BorderSide(color: theme.navy),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: theme.navy,
                            ),
                            label: Text(
                              'Edit',
                              style: ks(
                                12.5,
                                w: FontWeight.w700,
                                c: theme.navy,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        StockSummaryCard(
                          ingredient: ing,
                          totalBaseQty: totalStock,
                        ),
                        if (shouldShowLowStockBanner(ing, totalStock)) ...[
                          const SizedBox(height: 12),
                          LowStockBanner(
                            status: status,
                            isBelowMin: totalStock < ing.minStock,
                          ),
                        ],
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Text(
                              'Persediaan',
                              style: ks(16, w: FontWeight.w700, c: theme.ink),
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
                        const SizedBox(height: 12),
                        if (isLoading)
                          const StockDetailSkeleton()
                        else if (batchSnap.hasError && !batchSnap.hasData)
                          _OwnerInfoCard(
                            icon: Icons.error_outline_rounded,
                            iconColor: theme.danger,
                            message: 'Gagal memuat persediaan',
                            actionLabel: 'Coba lagi',
                            onAction: _onRefresh,
                          )
                        else if (allBatches.isEmpty)
                          _OwnerInfoCard(
                            icon: Icons.inventory_2_outlined,
                            iconColor: theme.inkSoft,
                            message:
                                'Belum ada persediaan. Batch bertambah saat barang masuk.',
                          )
                        else
                          for (final b in allBatches) ...[
                            BatchCard(
                              batch: b,
                              ingredient: ing,
                              useFirst: b.id == firstNonExpiredId,
                              onTap: () => showBatchDetailSheet(
                                context: context,
                                batch: b,
                                ingredient: ing,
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
    );

    return Theme(
      data: baseTheme.copyWith(extensions: const [theme]),
      child: widget.embedded
          ? streamBody
          : Scaffold(
              backgroundColor: KP.bg,
              body: Column(
                children: [
                  const KitchenTopBar(title: 'Informasi Bahan'),
                  Expanded(
                    child: AdaptiveCenteredPane(maxWidth: 820, child: streamBody),
                  ),
                ],
              ),
            ),
    );
  }
}

class _OwnerInfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _OwnerInfoCard({
    required this.icon,
    required this.iconColor,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<StockDetailTheme>() ??
        StockDetailTheme.standard;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: ks(13, c: theme.inkSoft),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel!,
                style: ks(13, w: FontWeight.w700, c: theme.navy),
              ),
            ),
        ],
      ),
    );
  }
}

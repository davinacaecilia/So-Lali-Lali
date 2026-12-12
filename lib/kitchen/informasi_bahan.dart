import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../kasir/kasir_theme.dart';
import '../models/ingredient.dart' show Batch, Ingredient;
import '../purchasing/stok/informasi_bahan.dart' show StockBahanHeader;
import '../purchasing/stok/stock_detail_widgets.dart'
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
import '../services/ingredient_service.dart' show IngredientService;
import '../widgets/adaptive_layout.dart';
import 'kitchen_chrome.dart' show KP, KitchenTopBar;
import 'kitchen_inventory.dart';
import 'kitchen_widgets.dart' show slideRoute;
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
  int _streamEpoch = 0;
  late Stream<List<Batch>> _batchStream =
      IngredientService.instance.watchBatches(widget.bahan.id);

  @override
  void didUpdateWidget(covariant InformasiBahanPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bahan.id != widget.bahan.id) {
      _streamEpoch++;
      _batchStream = IngredientService.instance.watchBatches(widget.bahan.id);
    }
  }

  Future<void> _onRefresh() async {
    setState(() {
      _streamEpoch++;
      _batchStream = IngredientService.instance.watchBatches(widget.bahan.id);
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) HapticFeedback.lightImpact();
  }

  void _openRestock(Ingredient bahan) {
    Navigator.push(
      context,
      slideRoute(
        builder: (_) => RequestRestockPage(bahanAwal: toBahanStok(bahan)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    const theme = StockDetailTheme.standard;
    final inv = KitchenInventory.instance;

    final body = ListenableBuilder(
      listenable: inv,
      builder: (context, _) {
        final bahan = inv.bahanById(widget.bahan.id) ?? widget.bahan;

        return StreamBuilder<List<Batch>>(
          key: ValueKey(_streamEpoch),
          stream: _batchStream,
          builder: (context, snap) {
            final isLoading =
                snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData;
            final allBatches = (snap.data ?? const <Batch>[])
                .where((b) => b.quantity > 0)
                .toList()
              ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

            final totalStock = allBatches.isNotEmpty
                ? allBatches.fold<int>(0, (sum, b) => sum + b.quantity)
                : bahan.totalStock;
            final status = computeStockStatus(totalStock, bahan.minStock);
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
                        StockBahanHeader(bahan: bahan),
                        const SizedBox(height: 16),
                        StockSummaryCard(
                          ingredient: bahan,
                          totalBaseQty: totalStock,
                        ),
                        if (shouldShowLowStockBanner(bahan, totalStock)) ...[
                          const SizedBox(height: 12),
                          LowStockBanner(
                            status: status,
                            isBelowMin: totalStock < bahan.minStock,
                            actionLabel: 'Ajukan Restock',
                            onCreatePo: () => _openRestock(bahan),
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
                            OutlinedButton.icon(
                              onPressed: () => _openRestock(bahan),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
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
                                Icons.add_rounded,
                                size: 18,
                                color: theme.navy,
                              ),
                              label: Text(
                                'Restock',
                                style: ks(
                                  12.5,
                                  w: FontWeight.w700,
                                  c: theme.navy,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (isLoading)
                          const StockDetailSkeleton()
                        else if (snap.hasError && !snap.hasData)
                          _KitchenInfoCard(
                            icon: Icons.error_outline_rounded,
                            iconColor: theme.danger,
                            message: 'Gagal memuat persediaan',
                            actionLabel: 'Coba lagi',
                            onAction: _onRefresh,
                          )
                        else if (allBatches.isEmpty)
                          _KitchenInfoCard(
                            icon: Icons.inventory_2_outlined,
                            iconColor: theme.inkSoft,
                            message:
                                'Belum ada persediaan. Ajukan restock saat stok menipis.',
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
    );

    return Theme(
      data: baseTheme.copyWith(extensions: const [theme]),
      child: widget.embedded
          ? body
          : Scaffold(
              backgroundColor: KP.bg,
              body: Column(
                children: [
                  const KitchenTopBar(title: 'Informasi Bahan'),
                  Expanded(
                    child: AdaptiveCenteredPane(maxWidth: 820, child: body),
                  ),
                ],
              ),
            ),
    );
  }
}

class _KitchenInfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _KitchenInfoCard({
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

import 'package:flutter/material.dart';

import '../../constants/ingredient_options.dart'
    show categoryByKey, cloudinaryResize, formatQty;
import '../../kasir/kasir_widgets.dart' show KImage;
import '../../kitchen/kitchen_chrome.dart'
    show KP, KT, KitchenFilterButton, KitchenSearchField, kCardDecoration;
import '../../kitchen/kitchen_inventory.dart';
import '../../kitchen/kitchen_widgets.dart' show BahanIcon;
import '../../models/ingredient.dart' show Ingredient;
import '../../widgets/adaptive_layout.dart';
import '../../widgets/opname_photo.dart' show showOpnamePhotoPreview;
import '../partials/colors.dart';
import '../partials/navbar.dart';
import '../purchase/purchase_widgets.dart' show kPurchaseAccent;
import 'filter_bahan.dart';
import 'informasi_bahan.dart';
import 'riwayat_restock.dart';

/// Halaman Stok - Staff Purchasing
class StokPage extends StatefulWidget {
  final StokStatus? initialStatus;

  const StokPage({super.key, this.initialStatus});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  String _query = '';
  String? _selectedId;
  late StokFilter _filter = widget.initialStatus != null
      ? StokFilter(status: widget.initialStatus!)
      : StokFilter.session;

  @override
  void initState() {
    super.initState();
    if (widget.initialStatus != null) {
      StokFilter.session = _filter;
    }
    KitchenInventory.instance.start();
  }

  void _setFilter(StokFilter next) {
    setState(() {
      _filter = next;
      StokFilter.session = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final inv = KitchenInventory.instance;
    final layout = KasirAdaptive.of(context);

    return PurchasingPageScaffold(
      currentIndex: 1,
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: inv,
        builder: (context, _) {
          final list = _filter.apply(inv.bahan, query: _query);
          final filterBar = Column(
            children: [
              _SearchRow(
                activeCount: _filter.activeCount,
                onChanged: (v) => setState(() => _query = v),
                onFilterTap: () async {
                  final res = await showFilterBahan(
                    context,
                    initial: _filter,
                    bahan: inv.bahan,
                  );
                  if (res != null && mounted) {
                    _setFilter(res);
                  }
                },
              ),
              if (!_filter.isDefault) ...[
                const SizedBox(height: 10),
                _ActiveFilterBar(
                  filter: _filter,
                  onUpdate: _setFilter,
                ),
              ],
              const SizedBox(height: 12),
              const _HistoryBanner(),
            ],
          );

          if (layout.isTablet) {
            final clear = AppBottomNav.clearance(context);
            return AdaptiveStickyListLayout(
              bottomPadding: 24 + clear,
              scrollToTopBottom: 16 + clear,
              onRefresh: () async {
                inv.muatUlang();
                await Future<void>.delayed(const Duration(milliseconds: 350));
              },
              header: filterBar,
              body: inv.loading && inv.bahan.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(
                          child: CircularProgressIndicator(color: KP.orange)),
                    )
                  : list.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: 'Belum ada bahan yang sesuai',
                          subtitle:
                              'Daftar stok bahan yang sesuai akan tampil di sini.',
                        )
                      : AdaptiveCardGrid(
                          children: [
                            for (final bahan in list)
                              _StokRow(
                                bahan: bahan,
                                status: StokFilter.statusOf(bahan),
                                tablet: true,
                              ),
                          ],
                        ),
            );
          }

          return appRefreshIndicator(
            onRefresh: () async {
              inv.muatUlang();
              await Future<void>.delayed(const Duration(milliseconds: 350));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                  top: 20, bottom: 16 + AppBottomNav.clearance(context)),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: filterBar,
                ),
                const SizedBox(height: 16),
                if (inv.loading && inv.bahan.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: CircularProgressIndicator(color: KP.orange),
                  )
                else if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: AppEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Belum ada bahan yang sesuai',
                      subtitle:
                          'Daftar stok bahan yang sesuai akan tampil di sini.',
                    ),
                  )
                else
                  for (final bahan in list)
                    _StokRow(
                      bahan: bahan,
                      status: StokFilter.statusOf(bahan),
                    ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }
}

// ============================ BANNER RIWAYAT ============================
class _HistoryBanner extends StatelessWidget {
  const _HistoryBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KP.yellow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RiwayatRestockPage()),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: KP.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Lihat Riwayat Request Restock',
                  style: ks(KT.secondary, w: FontWeight.w700, c: KP.brown),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: KP.brown,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================ ITEM STOK ============================
class _StokRow extends StatelessWidget {
  final Ingredient bahan;
  final StokStatus status;
  final bool tablet;
  final bool selected;
  final VoidCallback? onTap;

  const _StokRow({
    required this.bahan,
    required this.status,
    this.tablet = false,
  })  : selected = false,
        onTap = null;

  @override
  Widget build(BuildContext context) {
    final Color qtyColor;
    switch (status) {
      case StokStatus.menipis:
        qtyColor = AppColors.menipisChipText;
        break;
      case StokStatus.habis:
        qtyColor = AppColors.habisChipText;
        break;
      default:
        qtyColor = AppColors.brownDark;
    }

    final url = bahan.photoUrl;
    final hasPhoto = url != null && url.isNotEmpty;

    return Padding(
      padding: tablet
          ? const EdgeInsets.only(bottom: 12)
          : const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Material(
        color: selected ? KP.cream : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap ??
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InformasiBahanPage(bahan: bahan),
                  ),
                );
              },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: selected
                ? BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KP.orange, width: 1.5),
                  )
                : kCardDecoration(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: hasPhoto
                      ? () => showOpnamePhotoPreview(
                            context,
                            photoUrl: url,
                            title: bahan.name,
                          )
                      : null,
                  child: hasPhoto
                      ? KImage(
                          cloudinaryResize(url, width: 160),
                          width: 56,
                          height: 56,
                          radius: 14,
                        )
                      : SizedBox(
                          width: 56,
                          height: 56,
                          child: BahanIcon(
                            ikonKategoriBahan(bahan.categoryKey),
                            size: 28,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brownDark,
                          height: 1.3,
                        ),
                      ),
                      Text(
                        bahan.category.label,
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.subText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StokChip(status: status),
                    const SizedBox(height: 4),
                    Text(
                      formatQty(bahan.totalStock, bahan.unit),
                      style: TextStyle(
                        fontFamily: kFont,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: qtyColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StokChip extends StatelessWidget {
  final StokStatus status;

  const _StokChip({required this.status});

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final IconData icon;
    late final Color bg;
    late final Color fg;

    switch (status) {
      case StokStatus.menipis:
        label = 'Menipis';
        icon = Icons.warning_amber_rounded;
        bg = AppColors.menipisChipBg;
        fg = AppColors.menipisChipText;
        break;
      case StokStatus.habis:
        label = 'Habis';
        icon = Icons.cancel_outlined;
        bg = AppColors.habisChipBg;
        fg = AppColors.habisChipText;
        break;
      case StokStatus.aman:
      case StokStatus.semua:
        label = 'Aman';
        icon = Icons.check_circle_outline_rounded;
        bg = AppColors.amanChipBg;
        fg = AppColors.amanChipText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: kFont,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================ SEARCH + FILTER ============================
class _SearchRow extends StatelessWidget {
  final int activeCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;

  const _SearchRow({
    required this.activeCount,
    required this.onChanged,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: KitchenSearchField(
            hint: 'Cari nama bahan',
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 10),
        Stack(
          clipBehavior: Clip.none,
          children: [
            KitchenFilterButton(onTap: onFilterTap),
            if (activeCount > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: kPurchaseAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$activeCount',
                    style: ks(10, w: FontWeight.w700, c: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ActiveFilterBar extends StatelessWidget {
  final StokFilter filter;
  final ValueChanged<StokFilter> onUpdate;

  const _ActiveFilterBar({required this.filter, required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];

    for (final key in filter.categoryKeys) {
      chips.add(_RemovableChip(
        label: categoryByKey(key).label,
        onRemove: () => onUpdate(filter.toggleCategory(key)),
      ));
    }

    if (filter.status != StokStatus.semua) {
      final statusLabel = switch (filter.status) {
        StokStatus.aman => 'Aman',
        StokStatus.menipis => 'Menipis',
        StokStatus.habis => 'Habis',
        StokStatus.semua => 'Semua',
      };
      chips.add(_RemovableChip(
        label: 'Status: $statusLabel',
        onRemove: () => onUpdate(filter.copyWith(status: StokStatus.semua)),
      ));
    }

    if (filter.sort != StokSort.nama) {
      final sortLabel = switch (filter.sort) {
        StokSort.stokTersedikit => 'Stok paling sedikit',
        StokSort.cepatKedaluwarsa => 'Segera kedaluwarsa',
        StokSort.nama => 'Nama A-Z',
      };
      chips.add(_RemovableChip(
        label: sortLabel,
        onRemove: () => onUpdate(filter.copyWith(sort: StokSort.nama)),
      ));
    }

    chips.add(
      TextButton(
        onPressed: () => onUpdate(const StokFilter()),
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        child: Text(
          'Hapus semua',
          style: ks(12, w: FontWeight.w700, c: KP.navy),
        ),
      ),
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: chips,
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _RemovableChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kPurchaseAccent, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: ks(12, w: FontWeight.w600, c: kPurchaseAccent),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 16,
              color: kPurchaseAccent,
            ),
          ),
        ],
      ),
    );
  }
}

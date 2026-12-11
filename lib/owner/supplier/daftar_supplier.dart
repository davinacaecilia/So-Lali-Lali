import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../../kitchen/kitchen_widgets.dart'
    show FilterButtonWithBadge, RemovableFilterChip;
import '../../kasir/kasir_theme.dart' show ks;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/supplier_options.dart';
import '../../models/supplier_data.dart';
import 'tambah_supplier.dart';
import '../../services/supplier_service.dart';
import '../partials/bottom_nav.dart';
import '../partials/header.dart';
import '../partials/colors.dart';
import 'detail_supplier.dart';
import 'filter_supplier.dart';

class DaftarSupplierPage extends StatefulWidget {
  const DaftarSupplierPage({super.key});

  @override
  State<DaftarSupplierPage> createState() => _DaftarSupplierPageState();
}

class _DaftarSupplierPageState extends State<DaftarSupplierPage> {
  List<SupplierData> _suppliers = [];
  bool _loading = true;
  String? _error;
  StreamSubscription<List<SupplierData>>? _sub;
  String _query = '';
  FilterSupplier _filter = const FilterSupplier();

  @override
  void initState() {
    super.initState();
    _sub = SupplierService.instance.watchAll().listen(
          (list) {
        if (!mounted) return;
        setState(() {
          _suppliers = list;
          _loading = false;
          _error = null;
        });
      },
      onError: (e) {
        debugPrint('supplier watchAll error: $e');
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Gagal memuat data supplier.';
        });
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _tambahSupplier() async {
    await Navigator.push(
      context,
      slideFromRightRoute(const TambahSupplierPage()),
    );
    // Daftar diperbarui otomatis oleh stream Firestore.
  }

  void _bukaDetail(SupplierData s) {
    Navigator.push(
      context,
      slideFromRightRoute(DetailSupplierPage(supplierId: s.id)),
    );
  }

  List<SupplierData> get _visible {
    final q = _query.trim().toLowerCase();
    final filtered = _suppliers.where((s) {
      if (q.isNotEmpty &&
          !s.name.toLowerCase().contains(q) &&
          !s.pic.toLowerCase().contains(q)) {
        return false;
      }
      if (_filter.status == SupplierStatusFilter.aktif && !s.isActive) {
        return false;
      }
      if (_filter.status == SupplierStatusFilter.nonaktif && s.isActive) {
        return false;
      }
      return true;
    }).toList();

    switch (_filter.sort) {
      case SupplierSort.namaAz:
        filtered.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case SupplierSort.namaZa:
        filtered.sort(
            (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
      case SupplierSort.terbanyak:
        filtered.sort((a, b) {
          final byCat = b.categoryKeys.length.compareTo(a.categoryKeys.length);
          if (byCat != 0) return byCat;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      case SupplierSort.terbaru:
        filtered.sort((a, b) {
          final ca = a.createdAt;
          final cb = b.createdAt;
          if (ca != null && cb != null) return cb.compareTo(ca);
          if (cb != null) return 1;
          if (ca != null) return -1;
          return b.code.compareTo(a.code);
        });
    }
    return filtered;
  }

  Future<void> _openFilter() async {
    final activeCount = _suppliers.where((s) => s.isActive).length;
    final res = await showFilterSupplierSheet(
      context,
      current: _filter,
      totalCount: _suppliers.length,
      activeCount: activeCount,
      inactiveCount: _suppliers.length - activeCount,
    );
    if (res != null && mounted) {
      setState(() => _filter = res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;

    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: kFont),
      ),
      child: Scaffold(
        extendBody: true,
        backgroundColor: KP.bg,
        body: Column(
          children: [
            const DashboardHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(25, 22, 25, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SearchField(
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilterButtonWithBadge(
                        activeCount: _filter.activeCount,
                        onTap: _openFilter,
                      ),
                    ],
                  ),
                  if (!_filter.isDefault) ...[
                    const SizedBox(height: 10),
                    _buildActiveFilterChips(),
                  ],
                ],
              ),
            ),
            Expanded(child: _buildBody(list)),
          ],
        ),
        floatingActionButton: SizedBox(
          width: 54,
          height: 54,
          child: FloatingActionButton(
            onPressed: _tambahSupplier,
            backgroundColor: KP.orange,
            elevation: 3,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.add, color: AppColors.white, size: 26),
          ),
        ),
        bottomNavigationBar: const OwnerBottomNav(currentIndex: 2),
      ),
    );
  }

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];
    if (_filter.status != SupplierStatusFilter.semua) {
      chips.add(RemovableFilterChip(
        label: _filter.status == SupplierStatusFilter.aktif
            ? 'Aktif'
            : 'Nonaktif',
        onRemove: () => setState(
            () => _filter = _filter.copyWith(status: SupplierStatusFilter.semua)),
      ));
    }
    if (_filter.sort != SupplierSort.namaAz) {
      final sortLabel = switch (_filter.sort) {
        SupplierSort.namaZa => 'Nama Z-A',
        SupplierSort.terbanyak => 'Kategori terbanyak',
        SupplierSort.terbaru => 'Terbaru',
        SupplierSort.namaAz => '',
      };
      chips.add(RemovableFilterChip(
        label: sortLabel,
        onRemove: () => setState(
            () => _filter = _filter.copyWith(sort: SupplierSort.namaAz)),
      ));
    }

    return SizedBox(
      height: 34,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => chips[i],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _filter = const FilterSupplier()),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Reset',
              style: ks(12.5, w: FontWeight.w600, c: KP.orange),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<SupplierData> list) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: KP.orange),
      );
    }
    if (_error != null) {
      return Center(
        child: Text(_error!,
            style: ks(15, c: AppColors.mutedText)),
      );
    }
    if (_suppliers.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Belum ada supplier.\nTekan tombol + untuk menambahkan.',
            textAlign: TextAlign.center,
            style: ks(15, c: AppColors.mutedText, h: 1.5),
          ),
        ),
      );
    }
    if (list.isEmpty) {
      return Center(
        child: Text('Supplier tidak ditemukan',
            style: ks(15, c: AppColors.mutedText)),
      );
    }

    return ListView.separated(
      // ruang bawah agar item terakhir tidak tertutup tombol +
      padding: EdgeInsets.only(bottom: 90 + OwnerBottomNav.clearance(context)),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox.shrink(),
      itemBuilder: (_, i) => _SupplierTile(
        supplier: list[i],
        onTap: () => _bukaDetail(list[i]),
      ),
    );
  }
}

// ===== Header =====
// ===== Search =====
class _SearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _SearchField({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      decoration: kCardDecoration(),
      child: TextField(
        onChanged: onChanged,
        style: ks(KT.body, c: KP.ink),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: 'Cari nama supplier',
          hintStyle: ks(KT.secondary, c: KP.inkSoft),
          prefixIcon: const Icon(Icons.search, color: KP.navy, size: 24),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }
}

// ===== Item Supplier =====
class _SupplierTile extends StatelessWidget {
  final SupplierData supplier;
  final VoidCallback onTap;
  const _SupplierTile({required this.supplier, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = supplier.isActive;
    final catCount = supplier.categoryKeys.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(25, 0, 25, 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: kCardDecoration(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.iconBox,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  supplierInitials(supplier.name),
                  style: ks(16, w: FontWeight.w700, c: AppColors.warningStatusText),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplier.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(15.5, w: FontWeight.w700, c: KP.ink, h: 1.25),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${supplier.pic} · ${supplier.phone}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(12.5, c: KP.inkSoft, h: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.safeTagBg
                          : AppColors.exhaustedStatusBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          active ? Icons.check : Icons.close,
                          size: 11,
                          color: active ? AppColors.green : AppColors.red,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          active ? 'Aktif' : 'Nonaktif',
                          style: ks(
                            11.5,
                            w: FontWeight.w600,
                            c: active ? AppColors.green : AppColors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (catCount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '$catCount kategori',
                      style: ks(11.5, c: KP.inkSoft),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
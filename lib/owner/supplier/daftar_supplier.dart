import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, KitchenFilterButton, kCardDecoration;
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

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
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

  @override
  Widget build(BuildContext context) {
    final list = _suppliers
        .where((s) => s.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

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
              padding: const EdgeInsets.fromLTRB(25, 22, 25, 16),
              child:
              _SearchField(onChanged: (v) => setState(() => _query = v)),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.fromLTRB(25, 0, 25, 12),
        padding: const EdgeInsets.all(12),
        decoration: kCardDecoration(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.iconBox,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(supplierInitials(supplier.name),
                  style: ks(19, w: FontWeight.w600, c: AppColors.warningStatusText)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(supplier.name,
                      style: ks(18, w: FontWeight.w600, c: KP.ink)),
                  const SizedBox(height: 2),
                  Text('PIC: ${supplier.pic} · ${supplier.phone}',
                      style: ks(15, c: AppColors.neutralText)),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: supplier.isActive
                          ? AppColors.safeTagBg
                          : AppColors.exhaustedStatusBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(supplier.isActive ? Icons.check : Icons.close,
                            size: 12,
                            color: supplier.isActive
                                ? AppColors.green
                                : AppColors.red),
                        const SizedBox(width: 3),
                        Text(supplier.isActive ? 'Aktif' : 'Nonaktif',
                            style: ks(12.5, w: FontWeight.w600, c: supplier.isActive
                                ? AppColors.green
                                : AppColors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Icon(Icons.chevron_right, color: AppColors.neutralText),
            ),
          ],
        ),
      ),
    );
  }
}
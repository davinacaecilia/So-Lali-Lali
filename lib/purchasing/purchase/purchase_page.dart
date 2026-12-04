import 'package:flutter/material.dart';

import '../partials/colors.dart';
import '../partials/header.dart';
import '../partials/navbar.dart';
import '../../kitchen/kitchen_model.dart' show KitchenStore, RestockRequest, RestockStatus;
import 'buat_po.dart';
import 'detail_po.dart';
import '../../models/purchase_order.dart';
import '../../services/po_service.dart';

// Filter chip: null = Semua
const List<MapEntry<String, PoStatus?>> _filters = [
  MapEntry('Semua', null),
  MapEntry('Draft', PoStatus.draft),
  MapEntry('Menunggu', PoStatus.menunggu),
  MapEntry('Diproses', PoStatus.diproses),
];

// ============================ PAGE ============================
class PurchasePage extends StatefulWidget {
  const PurchasePage({super.key});

  @override
  State<PurchasePage> createState() => _PurchasePageState();
}

class _PurchasePageState extends State<PurchasePage> {
  int _selectedFilter = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([PoService.instance, KitchenStore.instance]),
    builder: (context, _) => _body(context),
  );

  Widget _body(BuildContext context) {
    final PoStatus? filter = _filters[_selectedFilter].value;
    final q = _query.toLowerCase();
    final List<PurchaseOrder> items = PoService.instance.orders
        .where((e) => filter == null || e.status == filter)
        .where((e) => e.code.toLowerCase().contains(q))
        .toList();
    // Request yang sudah di-ACC owner dan masih perlu dibuatkan PO (paling atas).
    final requests = filter == null
        ? KitchenStore.instance.requests
    // disetujui Owner & masih ada item tanpa PO aktif (PO ditolak = item kembali "belum PO")
        .where((r) => PoService.instance.statusEfektif(r) == RestockStatus.diproses)
        .where((r) => PoService.instance.butuhPo(r))
        .where((r) => r.kode.toLowerCase().contains(q))
        .toList()
        : <RestockRequest>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(25, 24, 25, 100),
                  child: Column(
                    children: [
                      _SearchField(
                        hint: 'Cari nomor PO',
                        onChanged: (v) => setState(() => _query = v),
                      ),
                      const SizedBox(height: 12),
                      _FilterChips(
                        selected: _selectedFilter,
                        onChanged: (i) => setState(() => _selectedFilter = i),
                      ),
                      const SizedBox(height: 14),
                      if (requests.isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Request Menunggu PO (${requests.length})',
                            style: const TextStyle(
                              fontFamily: kFont,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brownDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final r in requests) ...[
                          _RequestCard(request: r),
                          const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 6),
                      ],
                      if (items.isEmpty && requests.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Text('Belum ada Purchase Order',
                              style: TextStyle(fontFamily: kFont, fontSize: 13, color: AppColors.subText)),
                        ),
                      for (final po in items) ...[
                        _PoCard(po: po),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
                // Tombol tambah PO
                Positioned(
                  right: 24,
                  bottom: 22,
                  child: _AddButton(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BuatPoPage.manual()),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const AppBottomNav(currentIndex: 2),
        ],
      ),
    );
  }
}

// ============================ KARTU REQUEST ============================
class _RequestCard extends StatelessWidget {
  final RestockRequest request;

  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final store = PoService.instance;
    final sudah = request.items
        .where((it) => store.supplierUntuk(request.kode, it.bahan.nama) != null)
        .length;
    return Material(
      color: AppColors.cardWarnBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BuatPoPage.dariRequest(
              requestCode: request.kode,
              items: [
                for (final it in request.items)
                  BuatPoItem(
                    ingredientId: it.bahan.id,
                    name: it.bahan.nama,
                    qty: it.jumlah,
                    unit: it.bahan.satuan,
                    sudahPo: store.supplierUntuk(request.kode, it.bahan.nama) != null,
                    supplier: store.supplierUntuk(request.kode, it.bahan.nama),
                  ),
              ],
            ),
          ),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 15, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.cardWarnBorder, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(request.kode,
                        style: const TextStyle(
                            fontFamily: kFont, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.brown)),
                    Text('${request.items.length} item · $sudah sudah dibuatkan PO',
                        style: const TextStyle(fontFamily: kFont, fontSize: 12, color: AppColors.subText)),
                  ],
                ),
              ),
              const Text('Buat PO',
                  style: TextStyle(
                      fontFamily: kFont, fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.orange)),
              const Icon(Icons.chevron_right, color: AppColors.orange),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================ SEARCH ============================
class _SearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String>? onChanged;

  const _SearchField({required this.hint, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.cardWarnBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardWarnBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.iconBrown, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: const TextStyle(
                fontFamily: kFont,
                fontSize: 14,
                color: AppColors.brownDark,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(
                  fontFamily: kFont,
                  fontSize: 14,
                  color: AppColors.subText.withOpacity(0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================ FILTER CHIPS ============================
class _FilterChips extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _FilterChips({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final bool active = i == selected;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.filterItemBg,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Text(
                _filters[i].key,
                style: TextStyle(
                  fontFamily: kFont,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : AppColors.brown,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================ KARTU PO ============================
class _PoCard extends StatelessWidget {
  final PurchaseOrder po;

  const _PoCard({required this.po});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailPoPage(po: po),
            ),
          );
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 15, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.cardBorder, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        po.code,
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brown,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                  PoBadge(status: po.status),
                ],
              ),
              Text(
                po.supplier,
                style: const TextStyle(
                  fontFamily: kFont,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brownDark,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                po.summary,
                style: const TextStyle(
                  fontFamily: kFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.subText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================ TOMBOL TAMBAH ============================
class _AddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.orange,
      borderRadius: BorderRadius.circular(8),
      elevation: 3,
      shadowColor: Colors.black38,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: const SizedBox(
          width: 54,
          height: 54,
          child: Icon(Icons.add, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
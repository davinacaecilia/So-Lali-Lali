import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/purchase_order.dart'
    show PoDraft, PoLine, PoStatus, PoSupplier, PurchaseOrder;
import '../../services/po_service.dart' show PoService;
import '../../models/ingredient.dart' show Ingredient;
import '../../services/ingredient_service.dart' show IngredientService;
import '../../widgets/adaptive_layout.dart';
import 'detail_po.dart' show DetailPoPage;
import 'pilih_bahan.dart';
import 'po_draft_state.dart';
import 'po_flow_widgets.dart';
import 'purchase_page.dart' show PurchasePage;
import 'purchase_widgets.dart' show PressScale, PurchaseTokens, kPurchaseAccent;

enum BuatPoMode { dariRequest, manual }

/// Item yang dikirim dari Detail Request (mode dariRequest).
class BuatPoItem {
  final String ingredientId;
  final String name;
  final double qty;
  final String unit;
  final bool sudahPo;
  final String? supplier; // terisi jika sudahPo

  const BuatPoItem({
    this.ingredientId = '',
    required this.name,
    required this.qty,
    required this.unit,
    this.sudahPo = false,
    this.supplier,
  });
}

class BuatPoPage extends StatefulWidget {
  final BuatPoMode mode;
  final String? requestCode;
  final List<BuatPoItem> items;

  /// Dari Detail Request.
  const BuatPoPage.dariRequest({
    super.key,
    required this.requestCode,
    this.items = const [],
  }) : mode = BuatPoMode.dariRequest;

  /// Dari tombol "+" di daftar PO.
  const BuatPoPage.manual({super.key})
      : mode = BuatPoMode.manual,
        requestCode = null,
        items = const [];

  @override
  State<BuatPoPage> createState() => _BuatPoPageState();
}

class _BuatPoPageState extends State<BuatPoPage> {
  final PageController _pageCtrl = PageController();
  final Map<String, GlobalKey> _cardKeys = {};

  late PoDraftState _state;
  List<PoSupplier> _supplierList = [];
  Map<String, Map<String, int>> _hargaBySupplier = {};
  /// ingredientId -> id supplier utama bahan tersebut.
  Map<String, String> _mainSupplierIds = {};
  StreamSubscription<List<Ingredient>>? _ingSub;
  bool _loadingSuppliers = true;
  int _uidSeq = 0;

  bool get _fromRequest => widget.mode == BuatPoMode.dariRequest;

  @override
  void initState() {
    super.initState();
    _state = PoDraftState(
      isFromRequest: _fromRequest,
      requestCode: widget.requestCode,
      items: [
        for (final e in widget.items)
          PoDraftItem(
            uid: 'item_${_uidSeq++}',
            ingredientId: e.ingredientId,
            name: e.name,
            unit: e.unit,
            qty: e.qty,
            sudahPo: e.sudahPo,
            supplier: e.supplier,
            checked: !e.sudahPo,
          ),
      ],
    );
    _dengarSupplierUtama();
    _muatSupplier();
  }

  @override
  void dispose() {
    _ingSub?.cancel();
    _pageCtrl.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(String uid) =>
      _cardKeys.putIfAbsent(uid, () => GlobalKey());

  List<String> _suppliersUntuk(String ingredientId) => [
    for (final s in _supplierList)
      if (ingredientId.isEmpty ||
          (_hargaBySupplier[s.name]?.containsKey(ingredientId) ?? false))
        s.name,
  ];

  int? _lookupHarga(String? supplierName, String ingredientId) {
    if (supplierName == null || ingredientId.isEmpty) return null;
    final map = _hargaBySupplier[supplierName];
    return map?[ingredientId];
  }

  /// Mencari supplier terakhir yang pernah dipakai untuk bahan ini dari riwayat PO.
  String? _lastSupplierFor(String ingredientId) {
    if (ingredientId.isEmpty) return null;
    final allowed = _suppliersUntuk(ingredientId).toSet();
    final sorted = [...PoService.instance.orders]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final po in sorted) {
      for (final line in po.items) {
        if (line.ingredientId == ingredientId &&
            allowed.contains(po.supplier)) {
          return po.supplier;
        }
      }
    }
    return null;
  }

  /// Pantau data bahan terus-menerus (bukan sekali ambil) supaya label
  /// "Utama" tetap muncul walau data bahan datang belakangan atau berubah.
  void _dengarSupplierUtama() {
    _ingSub = IngredientService.instance.watchAll().listen((ings) {
      if (!mounted) return;
      setState(() {
        _mainSupplierIds = {
          for (final i in ings)
            if (i.mainSupplierId != null && i.mainSupplierId!.isNotEmpty)
              i.id: i.mainSupplierId!,
        };
        // Item yang belum punya supplier ikut mendapat supplier utamanya.
        _state = _state.copyWith(items: [
          for (final item in _state.items)
            if (!item.sudahPo &&
                (item.supplier == null || item.supplier!.isEmpty) &&
                _mainSupplierFor(item.ingredientId) != null)
              item.copyWith(supplier: _mainSupplierFor(item.ingredientId))
            else
              item,
        ]);
      });
    }, onError: (e) => debugPrint('Gagal memuat supplier utama: $e'));
  }

  /// Supplier utama bahan (bila masih aktif dan memang menyuplai bahan ini).
  String? _mainSupplierFor(String ingredientId) {
    final id = _mainSupplierIds[ingredientId];
    if (id == null || id.isEmpty) return null;
    final allowed = _suppliersUntuk(ingredientId).toSet();
    for (final s in _supplierList) {
      if (s.id == id && allowed.contains(s.name)) return s.name;
    }
    return null;
  }

  /// Supplier awal: supplier utama bahan; kalau tidak ada, supplier yang
  /// terakhir dipakai; kalau tidak ada juga, kosong ("Pilih supplier").
  String? _defaultSupplierFor(String ingredientId) =>
      _mainSupplierFor(ingredientId) ?? _lastSupplierFor(ingredientId);

  Future<void> _muatSupplier() async {
    try {
      final list = await PoService.instance.loadSuppliers();
      final hargaMap = <String, Map<String, int>>{};
      await Future.wait([
        for (final s in list)
          PoService.instance
              .loadHarga(s.id)
              .then((h) => hargaMap[s.name] = h),
      ]);
      if (!mounted) return;
      _supplierList = list;
      _hargaBySupplier = hargaMap;
      _loadingSuppliers = false;

      // Isi otomatis: supplier utama, atau supplier terakhir, plus harganya.
      final updated = <PoDraftItem>[];
      for (final item in _state.items) {
        if (item.sudahPo) {
          updated.add(item);
          continue;
        }
        var sup = item.supplier;
        if (sup == null || sup.isEmpty) {
          sup = _defaultSupplierFor(item.ingredientId);
        }
        final lastPrice = _lookupHarga(sup, item.ingredientId);
        updated.add(
          item.copyWith(
            supplier: sup,
            lastPrice: lastPrice,
            price: item.price > 0 ? item.price : (lastPrice ?? 0),
          ),
        );
      }
      setState(() {
        _state = _state.copyWith(items: updated);
      });
    } catch (e) {
      debugPrint('Gagal memuat supplier: $e');
      if (mounted) {
        setState(() => _loadingSuppliers = false);
      }
    }
  }

  void _updateItem(String uid, PoDraftItem Function(PoDraftItem) transform) {
    setState(() {
      _state = _state.copyWith(
        items: [
          for (final item in _state.items)
            if (item.uid == uid) transform(item) else item,
        ],
      );
    });
  }

  void _toggleAll() {
    final selectable = _state.selectableItems;
    if (selectable.isEmpty) return;
    final allChecked = selectable.every((e) => e.checked);
    HapticFeedback.selectionClick();
    setState(() {
      _state = _state.copyWith(
        showValidationErrors: false,
        items: [
          for (final item in _state.items)
            item.sudahPo ? item : item.copyWith(checked: !allChecked),
        ],
      );
    });
  }

  void _applySameSupplierToAll(String supplierName) {
    HapticFeedback.selectionClick();
    setState(() {
      _state = _state.copyWith(
        showValidationErrors: false,
        items: [
          for (final item in _state.items)
            if (item.sudahPo || (_fromRequest && !item.checked))
              item
            else if (_suppliersUntuk(item.ingredientId).contains(supplierName))
              _applySupplier(item, supplierName)
            else
              item,
        ],
      );
    });
  }

  PoDraftItem _applySupplier(PoDraftItem item, String supplierName) {
    final lastPrice = _lookupHarga(supplierName, item.ingredientId);
    return item.copyWith(
      supplier: supplierName,
      lastPrice: lastPrice,
      clearLastPrice: lastPrice == null,
      price: lastPrice ?? 0,
    );
  }

  Future<void> _pickSupplier(PoDraftItem item) async {
    final all = _suppliersUntuk(item.ingredientId);
    final picked = await showSupplierPickerSheet(
      context: context,
      itemName: item.name,
      allSuppliers: all,
      selectedSupplier: item.supplier,
      lastUsedSupplier: _lastSupplierFor(item.ingredientId),
      mainSupplier: _mainSupplierFor(item.ingredientId),
    );
    if (picked == null || !mounted) return;
    _updateItem(item.uid, (curr) => _applySupplier(curr, picked));
  }

  Future<void> _tambahBahan() async {
    final pickedList = await showPilihBanyakBahan(
      context,
      alreadyAdded: _state.items.map((e) => e.name).toSet(),
    );
    if (pickedList == null || pickedList.isEmpty || !mounted) return;
    setState(() {
      _state = _state.copyWith(
        showValidationErrors: false,
        items: [
          ..._state.items,
          for (final picked in pickedList)
                () {
              final lastSup = _defaultSupplierFor(picked.id);
              final lastPrice = _lookupHarga(lastSup, picked.id);
              return PoDraftItem(
                uid: 'item_${_uidSeq++}',
                ingredientId: picked.id,
                name: picked.name,
                unit: picked.unit,
                qty: 1,
                supplier: lastSup,
                lastPrice: lastPrice,
                price: lastPrice ?? 0,
              );
            }(),
        ],
      );
    });
  }

  void _goToStep(int target) {
    FocusScope.of(context).unfocus();
    setState(() => _state = _state.copyWith(step: target));
    final dur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    if (_pageCtrl.hasClients) {
      if (dur == Duration.zero) {
        _pageCtrl.jumpToPage(target);
      } else {
        _pageCtrl.animateToPage(
          target,
          duration: dur,
          curve: PurchaseTokens.ease,
        );
      }
    }
  }

  void _onStep1DisabledTap() {
    final missing = _state.firstMissingSupplier;
    if (missing == null) return;
    setState(() => _state = _state.copyWith(showValidationErrors: true));
    final key = _cardKeys[missing.uid];
    final ctx = key?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: PurchaseTokens.ease,
        alignment: 0.2,
      );
    }
  }

  List<PoDraftGroup> _buildGroups() {
    final grouped = _state.groupedItems;
    return [
      for (final entry in grouped.entries)
        PoDraftGroup(
          supplierId: _supplierList
              .where((s) => s.name == entry.key)
              .firstOrNull
              ?.id ??
              '',
          supplier: entry.key,
          items: entry.value,
        ),
    ];
  }

  Future<void> _confirmAndSubmit() async {
    if (_state.submitting || !_state.isStep2Valid) return;
    FocusScope.of(context).unfocus();
    final groups = _buildGroups();
    final confirmed = await showConfirmSubmitSheet(
      context: context,
      groups: groups,
      grandTotal: _state.grandTotal,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _state = _state.copyWith(submitting: true));
    final existingCodes = PoService.instance.orders.map((e) => e.code).toSet();

    try {
      await PoService.instance.ajukan(
        [
          for (final g in groups)
            PoDraft(
              supplierId: g.supplierId,
              supplierName: g.supplier,
              items: [
                for (final i in g.items)
                  PoLine(
                    i.name,
                    i.unit,
                    i.qty,
                    i.price,
                    ingredientId: i.ingredientId,
                  ),
              ],
            ),
        ],
        requestCode: widget.requestCode,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _state = _state.copyWith(submitting: false));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengajukan PO: $e')),
      );
      return;
    }

    if (!mounted) return;
    PurchaseOrder? createdSinglePo;
    if (groups.length == 1) {
      createdSinglePo = PoService.instance.orders
          .where((o) =>
      !existingCodes.contains(o.code) &&
          o.status == PoStatus.menunggu &&
          o.supplier == groups.first.supplier)
          .firstOrNull;
    }

    setState(() {
      _state = _state.copyWith(
        submitting: false,
        submittedCount: groups.length,
        submittedPo: createdSinglePo,
      );
    });
    _goToStep(2);
  }

  void _handleBack() {
    if (_state.step == 1) {
      _goToStep(0);
    } else if (_state.step == 2) {
      _backToPurchase();
    } else {
      Navigator.pop(context);
    }
  }

  void _backToPurchase() {
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _viewSubmittedPo() {
    final single = _state.submittedPo;
    if (single != null) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => DetailPoPage(po: single)),
            (r) => r.isFirst,
      );
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const PurchasePage()),
          (r) => r.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = Theme.of(context);
    return Theme(
      data: baseTheme.copyWith(extensions: const [PoFlowTheme.standard]),
      child: PopScope(
        canPop: _state.step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleBack();
        },
        child: Scaffold(
          backgroundColor: KP.bg,
          body: Column(
            children: [
              if (_state.step < 2)
                StepperHeader(
                  activeStep: _state.step,
                  onBack: _handleBack,
                ),
              Expanded(
                child: AdaptiveCenteredPane(
                  child: PageView(
                    controller: _pageCtrl,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildStep1(),
                      _buildStep2(),
                      SuccessView(
                        poCount: _state.submittedCount,
                        onViewPo: _viewSubmittedPo,
                        onBackToPurchase: _backToPurchase,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    final theme = PoFlowTheme.standard;
    final selectable = _state.selectableItems;
    final selected = _state.selectedItems;
    final allChecked =
        selectable.isNotEmpty && selectable.every((e) => e.checked);
    final firstSupplier = selected
        .map((e) => e.supplier)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .firstOrNull;
    final showSameSupplierBtn =
        selected.length >= 2 && firstSupplier != null;
    final missingItem =
    _state.showValidationErrors ? _state.firstMissingSupplier : null;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_fromRequest && widget.requestCode != null) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: KP.inkSoft,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Dari request ${widget.requestCode}',
                        style: ks(13, w: FontWeight.w500, c: KP.inkSoft),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    Text(
                      'Pilih item',
                      style: ks(16, w: FontWeight.w700, c: KP.ink),
                    ),
                    const Spacer(),
                    if (_fromRequest && selectable.isNotEmpty) ...[
                      Text(
                        '${selected.length} dari ${selectable.length} dipilih',
                        style: ks(12.5, w: FontWeight.w500, c: KP.inkSoft),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: _toggleAll,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: const Size(44, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          allChecked ? 'Batal semua' : 'Pilih semua',
                          style: ks(12.5, w: FontWeight.w700, c: theme.navy),
                        ),
                      ),
                    ],
                  ],
                ),
                if (showSameSupplierBtn) ...[
                  const SizedBox(height: 2),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _applySameSupplierToAll(firstSupplier),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: const Size(44, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        Icons.copy_all_rounded,
                        size: 16,
                        color: theme.navy,
                      ),
                      label: Text(
                        'Pakai supplier yang sama untuk semua',
                        style: ks(12.5, w: FontWeight.w700, c: theme.navy),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                if (_loadingSuppliers && _state.items.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: kPurchaseAccent,
                      backgroundColor: KP.line,
                    ),
                  ),
                if (_state.items.isEmpty)
                  _EmptyState(onAdd: _fromRequest ? null : _tambahBahan)
                else
                  for (final item in _state.items) ...[
                    ItemSupplierCard(
                      key: _keyFor(item.uid),
                      item: item,
                      showCheckbox: _fromRequest,
                      editableQty: !_fromRequest,
                      hasError: _state.showValidationErrors,
                      mainSupplier: _mainSupplierFor(item.ingredientId),
                      onChecked: (v) => _updateItem(
                        item.uid,
                            (curr) => curr.copyWith(checked: v),
                      ),
                      onPickSupplier: () => _pickSupplier(item),
                      onQtyChanged: (q) => _updateItem(
                        item.uid,
                            (curr) => curr.copyWith(qty: q),
                      ),
                      onDelete: _fromRequest
                          ? null
                          : () => setState(() {
                        _state = _state.copyWith(
                          items: _state.items
                              .where((e) => e.uid != item.uid)
                              .toList(),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                if (!_fromRequest && _state.items.isNotEmpty)
                  _AddBahanButton(onTap: _tambahBahan),
              ],
            ),
          ),
        ),
        OrderSummaryBar(
          perSupplier: _state.countPerSupplier,
          selectedCount: selected.length,
          missingSupplierItemName: missingItem?.name,
          enabled: _state.isStep1Valid,
          onContinue: () {
            HapticFeedback.selectionClick();
            _goToStep(1);
          },
          onDisabledTap: _onStep1DisabledTap,
        ),
      ],
    );
  }

  Widget _buildStep2() {
    final theme = PoFlowTheme.standard;
    final groups = _buildGroups();
    final valid = _state.isStep2Valid;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Periksa jumlah dan harga sebelum diajukan ke Owner',
                  style: ks(13, w: FontWeight.w500, c: KP.inkSoft),
                ),
                const SizedBox(height: 14),
                for (int i = 0; i < groups.length; i++) ...[
                  PoReviewCard(
                    group: groups[i],
                    index: i,
                    totalCount: groups.length,
                    onQtyChanged: (uid, qty) => _updateItem(
                      uid,
                          (curr) => curr.copyWith(qty: qty),
                    ),
                    onPriceChanged: (uid, price) => _updateItem(
                      uid,
                          (curr) => curr.copyWith(price: price),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            border: Border(top: BorderSide(color: theme.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total (${groups.length} PO)',
                          style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                        ),
                        const SizedBox(height: 2),
                        AnimatedNumericText(
                          text: formatPoRupiah(_state.grandTotal),
                          style: ks(19, w: FontWeight.w700, c: KP.ink),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  PressScale(
                    onTap: valid && !_state.submitting
                        ? _confirmAndSubmit
                        : null,
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      decoration: BoxDecoration(
                        color: valid ? theme.accent : const Color(0xFFE5DFD3),
                        borderRadius:
                        BorderRadius.circular(PurchaseTokens.buttonRadius),
                      ),
                      alignment: Alignment.center,
                      child: _state.submitting
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                          : Text(
                        'Ajukan ${groups.length} PO',
                        style: ks(
                          15,
                          w: FontWeight.w700,
                          c: valid ? Colors.white : KP.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback? onAdd;

  const _EmptyState({this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(PurchaseTokens.cardRadius),
        border: Border.all(color: KP.line),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            size: 40,
            color: KP.inkSoft,
          ),
          const SizedBox(height: 10),
          Text(
            onAdd == null
                ? 'Semua item request sudah dibuatkan PO'
                : 'Belum ada bahan dipilih',
            textAlign: TextAlign.center,
            style: ks(14, w: FontWeight.w700, c: KP.ink),
          ),
          if (onAdd != null) ...[
            const SizedBox(height: 6),
            Text(
              'Tambah bahan yang ingin dipesan ke supplier.',
              textAlign: TextAlign.center,
              style: ks(12.5, c: KP.inkSoft),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onAdd,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                side: const BorderSide(color: KP.navy),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18, color: KP.navy),
              label: Text(
                'Pilih bahan',
                style: ks(13.5, w: FontWeight.w700, c: KP.navy),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddBahanButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddBahanButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: Colors.white,
        side: const BorderSide(color: KP.navy),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PurchaseTokens.buttonRadius),
        ),
      ),
      icon: const Icon(Icons.add_rounded, size: 20, color: KP.navy),
      label: Text(
        'Tambah bahan',
        style: ks(14, w: FontWeight.w700, c: KP.navy),
      ),
    );
  }
}
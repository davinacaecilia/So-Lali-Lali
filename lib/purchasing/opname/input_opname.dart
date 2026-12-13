import 'package:flutter/material.dart';

import '../../widgets/app_toast.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../constants/ingredient_options.dart';
import '../../kitchen/kitchen_chrome.dart' show KP, KitchenSearchField;
import '../../kitchen/kitchen_widgets.dart'
    show
        FilterButtonWithBadge,
        OpnameCountStatus,
        OpnameIngredientThumb,
        OpnameItemFilter,
        RejectReasonSection,
        showOpnameFilterSheet;
import '../../models/opname_data.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/opname_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import '../purchase/purchase_widgets.dart'
    show PurchaseSheetHeader, PurchaseTokens;
import '../terima/terima_common.dart';
import 'hasil_opname.dart';

// ============================ INPUT STOCK OPNAME ============================
class InputOpnamePage extends StatefulWidget {
  final String sessionId;
  const InputOpnamePage({super.key, required this.sessionId});

  @override
  State<InputOpnamePage> createState() => _InputOpnamePageState();
}

class _InputOpnamePageState extends State<InputOpnamePage> {
  String _selectedCatKey = 'all';
  String _q = '';
  OpnameItemFilter _filter = const OpnameItemFilter();

  Future<void> _open(OpnameLineItem it) async {
    await showDetailStockSheet(
      context,
      sessionId: widget.sessionId,
      item: it,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TerimaTopBar(title: 'Input Stock Opname'),
          Expanded(
            child: AdaptiveCenteredPane(
              child: StreamBuilder<OpnameSession?>(
              stream: OpnameService.instance.watchOne(widget.sessionId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                final session = snapshot.data;
                if (session == null) {
                  return Center(
                    child: Text(
                      'Sesi opname tidak ditemukan.',
                      style: ts(13, FontWeight.w500, AppColors.subText),
                    ),
                  );
                }

                final items = session.items;
                final total = items.length;
                final done = session.countedCount;

                // Kategori unik yang ada di sesi ini
                final catKeys = <String>[
                  'all',
                  ...{for (final e in items) e.categoryKey},
                ];
                if (!catKeys.contains(_selectedCatKey)) {
                  _selectedCatKey = 'all';
                }

                final qLower = _q.trim().toLowerCase();
                final list = items
                    .where((e) {
                      if (_selectedCatKey != 'all' &&
                          e.categoryKey != _selectedCatKey) {
                        return false;
                      }
                      if (_filter.categories.isNotEmpty &&
                          !_filter.categories.contains(e.categoryKey)) {
                        return false;
                      }
                      if (_filter.status == OpnameCountStatus.belumDihitung &&
                          e.isCounted) {
                        return false;
                      }
                      if (_filter.status == OpnameCountStatus.sudahDihitung &&
                          !e.isCounted) {
                        return false;
                      }
                      return qLower.isEmpty ||
                          e.name.toLowerCase().contains(qLower) ||
                          e.code.toLowerCase().contains(qLower);
                    })
                    .toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(25, 14, 25, 0),
                      child: Column(children: [
                        Row(children: [
                          Expanded(
                            child: Text(
                              'Progress Opname',
                              style: ts(11, FontWeight.w500, AppColors.brownDark),
                            ),
                          ),
                          Text(
                            '$done/$total Bahan',
                            style: ts(11, FontWeight.w600, AppColors.brown),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : done / total,
                            minHeight: 6,
                            backgroundColor: AppColors.filterItemSelectedBg,
                            valueColor:
                                const AlwaysStoppedAnimation(AppColors.orange),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (session.note != null &&
                            session.note!.isNotEmpty) ...[
                          RejectReasonSection(reason: session.note!),
                          const SizedBox(height: 12),
                        ],
                        OutlinedButton.icon(
                          onPressed: items.isEmpty
                              ? null
                              : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ScanBahanPage(
                                        sessionId: widget.sessionId,
                                        items: items,
                                      ),
                                    ),
                                  ),
                          icon: const Icon(
                            Icons.qr_code_scanner,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          label: Text(
                            'Scan / Cari Kode Bahan',
                            style: ts(13, FontWeight.w600, AppColors.primary),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 46),
                            side: const BorderSide(color: KP.navy),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: KitchenSearchField(
                                hint: 'Cari nama atau kode bahan',
                                onChanged: (v) => setState(() => _q = v),
                              ),
                            ),
                            const SizedBox(width: 9),
                            FilterButtonWithBadge(
                              activeCount: _filter.activeCount,
                              onTap: () async {
                                final uniqueCats = {
                                  for (final e in items) e.categoryKey
                                }.toList();
                                final res = await showOpnameFilterSheet(
                                  context,
                                  initial: _filter,
                                  categoryKeys: uniqueCats,
                                  labelOf: (k) => categoryByKey(k).label,
                                  countOf: (catKey, st) => items.where((e) {
                                    if (catKey != null &&
                                        e.categoryKey != catKey) {
                                      return false;
                                    }
                                    if (st == OpnameCountStatus.belumDihitung &&
                                        e.isCounted) {
                                      return false;
                                    }
                                    if (st == OpnameCountStatus.sudahDihitung &&
                                        !e.isCounted) {
                                      return false;
                                    }
                                    return true;
                                  }).length,
                                );
                                if (res != null) {
                                  setState(() => _filter = res);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 34,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: catKeys.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final key = catKeys[i];
                              final label = key == 'all'
                                  ? 'Semua'
                                  : categoryByKey(key).label;
                              final active = key == _selectedCatKey;
                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedCatKey = key),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: active ? KP.navy : KP.cream,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    label,
                                    style: ts(
                                      12,
                                      FontWeight.w700,
                                      active ? Colors.white : KP.brown,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ]),
                    ),
                    Expanded(
                      child: list.isEmpty
                          ? Center(
                              child: Text(
                                'Tidak ada bahan yang cocok',
                                style:
                                    ts(12, FontWeight.w400, AppColors.subText),
                              ),
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.fromLTRB(25, 12, 25, 12),
                              itemCount: list.length,
                              separatorBuilder: (_, __) => const Divider(
                                height: 1,
                                color: AppColors.divider,
                              ),
                              itemBuilder: (_, i) {
                                final it = list[i];
                                return InkWell(
                                  onTap: () => _open(it),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    child: Row(children: [
                                      OpnameIngredientThumb(
                                        ingredientId: it.ingredientId,
                                        categoryKey: it.categoryKey,
                                        size: 44,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(children: [
                                              Flexible(
                                                child: Text(
                                                  it.name,
                                                  style: ts(
                                                    15,
                                                    FontWeight.w700,
                                                    AppColors.brownDark,
                                                  ),
                                                ),
                                              ),
                                              if (it.isCounted)
                                                const Padding(
                                                  padding:
                                                      EdgeInsets.only(left: 4),
                                                  child: Icon(
                                                    Icons.check_circle,
                                                    size: 16,
                                                    color:
                                                        AppColors.disetujuiText,
                                                  ),
                                                ),
                                            ]),
                                            Text(
                                              '${it.code} · ${it.category.label}',
                                              style: ts(12, FontWeight.w400,
                                                  AppColors.subText),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            it.isCounted
                                                ? 'Fisik: ${it.formatQty(it.physicalStock!)}'
                                                : 'Stok Sistem',
                                            style: ts(
                                              11.5,
                                              FontWeight.w500,
                                              it.isCounted
                                                  ? AppColors.disetujuiText
                                                  : AppColors.subText,
                                            ),
                                          ),
                                          Text(
                                            it.formatQty(it.systemStock),
                                            style: ts(14, FontWeight.w700,
                                                AppColors.brownDark),
                                          ),
                                        ],
                                      ),
                                    ]),
                                  ),
                                );
                              },
                            ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        25,
                        8,
                        25,
                        MediaQuery.of(context).padding.bottom + 16,
                      ),
                      child: TButton(
                        (total > 0 && done == total)
                            ? 'Review Hasil Opname'
                            : 'Isi Semua Bahan ($done/$total)',
                        arrow: total > 0 && done == total,
                        onTap: (total == 0 || done < total)
                            ? null
                            : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => HasilOpnamePage(
                                      sessionId: widget.sessionId,
                                      review: true,
                                    ),
                                  ),
                                ),
                      ),
                    ),
                  ],
                );
              },
            ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================ SCAN / CARI KODE BAHAN ============================
class ScanBahanPage extends StatefulWidget {
  final String sessionId;
  final List<OpnameLineItem> items;
  const ScanBahanPage({
    super.key,
    required this.sessionId,
    required this.items,
  });

  @override
  State<ScanBahanPage> createState() => _ScanBahanPageState();
}

class _ScanBahanPageState extends State<ScanBahanPage> {
  final TextEditingController _codeCtrl = TextEditingController();
  final MobileScannerController _scannerCtrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  OpnameLineItem? _selected;
  String? _notFoundCode;
  String? _lastScannedRaw;
  bool _flash = false;

  @override
  void dispose() {
    _scannerCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    final q = val.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _selected = null;
        _notFoundCode = null;
      });
      return;
    }
    final match = widget.items.where(
      (e) =>
          e.code.toLowerCase() == q ||
          e.ingredientId.toLowerCase() == q ||
          e.code.toLowerCase().contains(q) ||
          e.name.toLowerCase().contains(q),
    );
    if (match.isNotEmpty) {
      setState(() {
        _selected = match.first;
        _notFoundCode = null;
      });
    } else {
      setState(() {
        _selected = null;
        _notFoundCode = val.trim();
      });
    }
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      if (raw == _lastScannedRaw) return;
      _lastScannedRaw = raw;
      _codeCtrl.text = raw;
      final q = raw.toLowerCase();
      final match = widget.items.where(
        (e) =>
            e.code.toLowerCase() == q ||
            e.ingredientId.toLowerCase() == q ||
            e.name.toLowerCase() == q ||
            e.code.toLowerCase().contains(q) ||
            e.name.toLowerCase().contains(q),
      );
      if (match.isNotEmpty) {
        HapticFeedback.mediumImpact();
        setState(() {
          _selected = match.first;
          _notFoundCode = null;
        });
      } else {
        HapticFeedback.lightImpact();
        setState(() {
          _selected = null;
          _notFoundCode = raw;
        });
      }
      return;
    }
  }

  Future<void> _toggleFlash() async {
    try {
      await _scannerCtrl.toggleTorch();
      if (mounted) setState(() => _flash = !_flash);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF2F4A7A);
    return Scaffold(
      backgroundColor: navy,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              bottom: 20,
              left: 20,
              right: 20,
            ),
            color: const Color(0xFF3A5A9B),
            child: Stack(alignment: Alignment.center, children: [
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              Text('Scan QR / Kode Bahan',
                  style: ts(16, FontWeight.w600, Colors.white)),
            ]),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            MobileScanner(
                              controller: _scannerCtrl,
                              onDetect: _onDetect,
                              errorBuilder: (context, error) {
                                final denied = error.errorCode ==
                                    MobileScannerErrorCode.permissionDenied;
                                return Container(
                                  color: const Color(0xFF24375C),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    denied
                                        ? 'Izin kamera ditolak.\nAktifkan izin kamera di Pengaturan HP > Aplikasi.'
                                        : 'Kamera tidak tersedia.\nGunakan kolom kode di bawah.',
                                    textAlign: TextAlign.center,
                                    style:
                                        ts(12, FontWeight.w500, Colors.white70),
                                  ),
                                );
                              },
                            ),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppColors.orange,
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Center(
                                child: Container(
                                  height: 2,
                                  width: 170,
                                  color: AppColors.orange,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: GestureDetector(
                                onTap: _toggleFlash,
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: _flash
                                        ? AppColors.orange
                                        : Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _flash ? Icons.flash_on : Icons.flash_off,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: TextField(
                        controller: _codeCtrl,
                        onChanged: _onSearchChanged,
                        textAlignVertical: TextAlignVertical.center,
                        style: ts(14, FontWeight.w500, AppColors.brownDark),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          prefixIcon: const Icon(Icons.qr_code_rounded,
                              size: 20, color: AppColors.iconBrown),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          hintText: 'Ketik kode bahan (mis. KRG-001)',
                          hintStyle: ts(13.5, FontWeight.w400, AppColors.subText),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(25, 22, 25, 0),
            decoration: const BoxDecoration(
              color: KP.bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bahan terdeteksi',
                      style: ts(12.5, FontWeight.w600, AppColors.brown),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selected?.name ?? 'Belum ada',
                      style: ts(20, FontWeight.w800, KP.navy),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selected != null
                          ? '${_selected!.code} · Stok sistem: ${_selected!.formatQty(_selected!.systemStock)} · ${_selected!.category.label}'
                          : (_notFoundCode != null
                              ? 'Kode "$_notFoundCode" tidak cocok dengan bahan opname'
                              : 'Arahkan kamera ke QR/barcode atau ketik kode bahan'),
                      style: ts(
                        13,
                        FontWeight.w500,
                        _selected == null && _notFoundCode != null
                            ? AppColors.red
                            : AppColors.subText,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TButton(
                      'Berikutnya',
                      arrow: true,
                      onTap: _selected == null
                          ? null
                          : () async {
                              final item = _selected!;
                              await _scannerCtrl.stop();
                              if (!context.mounted) return;
                              await showDetailStockSheet(
                                context,
                                sessionId: widget.sessionId,
                                item: item,
                              );
                              if (context.mounted) Navigator.pop(context);
                            },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================ SHEET DETAIL STOCK ============================
Future<void> showDetailStockSheet(
  BuildContext context, {
  required String sessionId,
  required OpnameLineItem item,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _StockSheet(sessionId: sessionId, item: item),
  );
}

class _StockSheet extends StatefulWidget {
  final String sessionId;
  final OpnameLineItem item;
  const _StockSheet({required this.sessionId, required this.item});

  @override
  State<_StockSheet> createState() => _StockSheetState();
}

class _StockSheetState extends State<_StockSheet> {
  late final TextEditingController _c = TextEditingController(
    text: widget.item.displayPhysical == null
        ? ''
        : widget.item.displayPhysical! ==
                widget.item.displayPhysical!.roundToDouble()
            ? widget.item.displayPhysical!.round().toString()
            : widget.item.displayPhysical!
                .toStringAsFixed(2)
                .replaceFirst(RegExp(r'\.?0+$'), ''),
  );
  bool _saving = false;

  double? get _displayVal =>
      double.tryParse(_c.text.trim().replaceAll(',', '.'));

  int? get _baseVal {
    final v = _displayVal;
    if (v == null || v < 0) return null;
    return (v * widget.item.unit.factor).round();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final base = _baseVal;
    if (base == null || _saving) return;
    setState(() => _saving = true);
    try {
      await OpnameService.instance.savePhysicalCount(
        sessionId: widget.sessionId,
        ingredientId: widget.item.ingredientId,
        physicalStock: base,
      );
      if (mounted) Navigator.pop(context);
    } on ServiceException catch (e) {
      if (!mounted) return;
      showErrorToast(ScaffoldMessenger.of(context), e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final base = _baseVal;
    final d = (base ?? it.systemStock) - it.systemStock;
    final Color bg = d < 0
        ? AppColors.ditolakBg
        : (d > 0 ? AppColors.disetujuiBg : AppColors.cardWarnBg);
    final Color fg = d < 0
        ? AppColors.ditolakText
        : (d > 0 ? AppColors.disetujuiText : AppColors.subText);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            20,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const PurchaseSheetHeader(
          title: 'Detail stok',
          subtitle: 'Masukkan jumlah fisik hasil penghitungan',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: PurchaseTokens.card(color: KP.cream),
                child: Row(
                  children: [
                    OpnameIngredientThumb(
                      ingredientId: it.ingredientId,
                      categoryKey: it.categoryKey,
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(15, FontWeight.w700, AppColors.brownDark),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${it.code} · ${it.category.label}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(12, FontWeight.w400, AppColors.subText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Stok Sistem',
                    style: ts(11, FontWeight.w500, AppColors.brownDark)),
                Text(
                  it.formatQty(it.systemStock),
                  style: ts(22, FontWeight.w700, AppColors.brownDark),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text('Jumlah Fisik',
                        style: ts(11, FontWeight.w500, AppColors.brownDark)),
                  ),
                  Text('*Wajib', style: ts(9, FontWeight.w500, AppColors.red)),
                ]),
                const SizedBox(height: 4),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _c,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                        style: ts(14, FontWeight.w600, AppColors.brownDark),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    Text(it.unit.label,
                        style: ts(11, FontWeight.w400, AppColors.subText)),
                  ]),
                ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Expanded(
              child: Text('Selisih', style: ts(12, FontWeight.w600, fg)),
            ),
            Text(
              it.formatQty(d, withSign: true),
              style: ts(13, FontWeight.w700, fg),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        TButton(
          _saving ? 'Menyimpan...' : 'Simpan',
          onTap: base == null || _saving ? null : _simpan,
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Kembali',
              style: ts(13, FontWeight.w500, AppColors.brownDark)),
        ),
            ],
          ),
        ),
      ]),
    );
  }
}

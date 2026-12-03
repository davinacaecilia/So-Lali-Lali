import 'package:flutter/material.dart';

import '../../constants/ingredient_options.dart';
import '../../models/opname_data.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/opname_service.dart';
import '../partials/colors.dart';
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
                    .where((e) =>
                        (_selectedCatKey == 'all' ||
                            e.categoryKey == _selectedCatKey) &&
                        (qLower.isEmpty ||
                            e.name.toLowerCase().contains(qLower) ||
                            e.code.toLowerCase().contains(qLower)))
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
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.ditolakBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(children: [
                              const Icon(Icons.error_outline,
                                  color: AppColors.ditolakText, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Ditolak Owner: ${session.note}',
                                  style: ts(11, FontWeight.w600,
                                      AppColors.ditolakText),
                                ),
                              ),
                            ]),
                          ),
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
                            minimumSize: const Size(double.infinity, 42),
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.cardWarnBg,
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: AppColors.cardWarnBorder),
                          ),
                          child: Row(children: [
                            const Icon(Icons.search,
                                size: 20, color: AppColors.iconBrown),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                onChanged: (v) => setState(() => _q = v),
                                style:
                                    ts(13, FontWeight.w400, AppColors.brownDark),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: 'Cari nama atau kode bahan',
                                  hintStyle: ts(
                                    13,
                                    FontWeight.w400,
                                    AppColors.subText.withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 30,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: catKeys.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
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
                                    color: active
                                        ? AppColors.primary
                                        : AppColors.filterItemBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    label,
                                    style: ts(
                                      12,
                                      FontWeight.w600,
                                      active ? Colors.white : AppColors.brown,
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
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.iconTile,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.inventory_2,
                                          size: 22,
                                          color: AppColors.iconBrown,
                                        ),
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
                                                    13,
                                                    FontWeight.w600,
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
                                              style: ts(10, FontWeight.w400,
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
                                              9,
                                              FontWeight.w400,
                                              it.isCounted
                                                  ? AppColors.disetujuiText
                                                  : AppColors.subText,
                                            ),
                                          ),
                                          Text(
                                            it.formatQty(it.systemStock),
                                            style: ts(12, FontWeight.w600,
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
  late OpnameLineItem _selected = widget.items.firstWhere(
    (e) => !e.isCounted,
    orElse: () => widget.items.first,
  );

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    final q = val.trim().toLowerCase();
    if (q.isEmpty) return;
    final match = widget.items.where(
      (e) =>
          e.code.toLowerCase().contains(q) ||
          e.name.toLowerCase().contains(q),
    );
    if (match.isNotEmpty) {
      setState(() => _selected = match.first);
    }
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
                    Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.orange, width: 3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Container(
                          height: 2,
                          width: 170,
                          color: AppColors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: TextField(
                        controller: _codeCtrl,
                        onChanged: _onSearchChanged,
                        style: ts(13, FontWeight.w500, AppColors.brownDark),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          icon: const Icon(Icons.qr_code,
                              size: 18, color: AppColors.iconBrown),
                          hintText: 'Ketik kode bahan (mis. KRG-001)',
                          hintStyle: ts(12, FontWeight.w400, AppColors.subText),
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
            padding: EdgeInsets.fromLTRB(
              25,
              16,
              25,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            decoration: const BoxDecoration(
              color: AppColors.cardWarnBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Bahan terdeteksi',
                  style: ts(10, FontWeight.w400, AppColors.subText)),
              Text(_selected.name,
                  style: ts(16, FontWeight.w600, AppColors.brownDark)),
              Text(
                '${_selected.code} · Stok sistem: ${_selected.formatQty(_selected.systemStock)} · ${_selected.category.label}',
                style: ts(11, FontWeight.w400, AppColors.subText),
              ),
              const SizedBox(height: 14),
              TButton(
                'Berikutnya',
                arrow: true,
                onTap: () async {
                  await showDetailStockSheet(
                    context,
                    sessionId: widget.sessionId,
                    item: _selected,
                  );
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ]),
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
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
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
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            20,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.sheetHandle,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Text('Detail Stock',
                style: ts(14, FontWeight.w600, AppColors.brownDark)),
          ),
          InkWell(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: AppColors.filterItemBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 16, color: AppColors.brown),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.cardWarnBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            TItemTile(name: it.name, sub: '${it.code} · ${it.category.label}'),
          ]),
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
      ]),
    );
  }
}

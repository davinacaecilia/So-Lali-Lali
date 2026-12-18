import 'package:flutter/material.dart';

import '../../kasir/kasir_widgets.dart' show showCustomDateDialog;
import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/ingredient.dart' show Ingredient;
import '../../models/purchase_order.dart' show poWaktu;
import '../../services/ingredient_service.dart' show IngredientService;
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_toast.dart';
import '../partials/colors.dart';
import '../purchase/purchase_widgets.dart'
    show
    PressScale,
    PurchaseSheetHeader,
    PurchaseStatusColors,
    PurchaseTokens,
    kPurchaseAccent,
    slideFromRightRoute;
import 'detail_nota.dart';
import 'konfirmasi_terima.dart';
import 'terima_common.dart';

// ============================ DETAIL TERIMA ============================
class DetailTerimaPage extends StatefulWidget {
  final TerimaPo po;
  final bool embedded;
  const DetailTerimaPage({super.key, required this.po, this.embedded = false});

  @override
  State<DetailTerimaPage> createState() => _DetailTerimaPageState();
}

class _DetailTerimaPageState extends State<DetailTerimaPage> {
  List<TerimaItem> get _items => widget.po.items;
  int get _checked => _items.where((e) => e.checked).length;
  int get _sesi => _items.where((e) => e.received != null).length;

  TerimaStatus get _status => _checked == 0
      ? TerimaStatus.menunggu
      : (_checked == _items.length ? TerimaStatus.selesai : TerimaStatus.sebagian);

  Future<void> _tapItem(TerimaItem it) async {
    if (it.complete && it.received == null) return; // sudah lengkap di penerimaan sebelumnya
    if (it.received != null) {
      showItemDetailSheet(context, it);
      return;
    }
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => InputItemPage(item: it)));
    if (ok == true) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              children: [
                _summaryCard(),
                if (widget.po.status != TerimaStatus.menunggu) ...[
                  const SizedBox(height: 12),
                  _detailRow(),
                ],
                const SizedBox(height: 20),
                sectionTitle('Daftar Item'),
                const SizedBox(height: 12),
                for (final it in _items) ...[
                  _ItemRow(item: it, onTap: () => _tapItem(it)),
                  const SizedBox(height: 12),
                ],
                const TWarnBox(
                    'Item yang belum dicek dianggap belum diterima, sehingga penerimaan dicatat sebagai sebagian.'),
              ],
            ),
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: KP.line)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            (widget.embedded ? 0 : MediaQuery.of(context).padding.bottom) + 14,
          ),
          child: TButton(
            'Konfirmasi Penerimaan',
            arrow: true,
            onTap: _sesi == 0
                ? null
                : () => Navigator.push(
              context,
              slideFromRightRoute(
                KonfirmasiTerimaPage(po: widget.po),
              ),
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TerimaTopBar(title: 'Terima ${widget.po.code}'),
          Expanded(
            child: AdaptiveCenteredPane(maxWidth: 820, child: content),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    final p = _items.isEmpty ? 0.0 : _checked / _items.length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                widget.po.supplier,
                style: ks(16, w: FontWeight.w700, c: KP.ink),
              ),
            ),
            const SizedBox(width: 8),
            TBadge.status(_status),
          ]),
          const SizedBox(height: 4),
          Text(
            'Dipesan ${poWaktu(widget.po.po.createdAt)} · ${widget.po.summary}',
            style: ks(13, c: KP.inkSoft),
          ),
          const SizedBox(height: 12),
          Text(
            '$_checked dari ${_items.length} item sudah dicek',
            style: ks(13, w: FontWeight.w600, c: KP.ink),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: p,
              minHeight: 4,
              backgroundColor: KP.cream,
              valueColor: const AlwaysStoppedAnimation(kPurchaseAccent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow() => PressScale(
    onTap: () => Navigator.push(
      context,
      slideFromRightRoute(DetailNotaPage(poCode: widget.po.code)),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: PurchaseTokens.card(color: KP.cream),
      child: Row(children: [
        const Icon(Icons.receipt_long_rounded, size: 18, color: KP.brown),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Lihat Riwayat Penerimaan',
            style: ks(13, w: FontWeight.w700, c: KP.brown),
          ),
        ),
        const Icon(Icons.chevron_right_rounded, size: 20, color: KP.brown),
      ]),
    ),
  );
}

class _ItemRow extends StatelessWidget {
  final TerimaItem item;
  final VoidCallback onTap;
  const _ItemRow({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const c = PurchaseStatusColors.standard;
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDeco(),
        child: Row(children: [
          Expanded(
            child: TItemTile(
              name: item.name,
              sub: item.already > 0
                  ? 'Dipesan ${item.orderedText} · sudah ${fmtQ(item.already)}'
                  : 'Dipesan ${item.orderedText}',
            ),
          ),
          const SizedBox(width: 8),
          item.received != null
              ? TBadge('Diterima ${fmtQ(item.received!)} ${item.unit}',
              c.receivedBg, c.receivedFg)
              : item.complete
              ? TBadge('Sudah Lengkap', c.receivedBg, c.receivedFg)
              : TBadge('Belum Dicek', c.rejectedBg, c.rejectedFg),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, size: 20, color: KP.inkSoft),
        ]),
      ),
    );
  }
}

// ============================ SHEET DETAIL ITEM ============================
void showItemDetailSheet(BuildContext context, TerimaItem it) {
  showModalBottomSheet(
    context: context,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PurchaseSheetHeader(title: 'Detail item'),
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
                      Expanded(
                        child: TItemTile(
                            name: it.name, sub: 'Dipesan ${it.orderedText}'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _kv('Jumlah Diterima', '${fmtQ(it.received ?? 0)} ${it.unit}',
                    bold: true),
                _kv('Tanggal Kadaluwarsa',
                    it.expiry == null ? '-' : fmtDate(it.expiry!),
                    bold: true),
                _kv('Catatan', it.note.isEmpty ? '-' : it.note),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _kv(String k, String v, {bool bold = false}) => Container(
  padding: const EdgeInsets.symmetric(vertical: 10),
  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.divider))),
  child: Row(children: [
    Expanded(child: Text(k, style: ts(13, FontWeight.w400, AppColors.brown))),
    Text(v, style: ts(13, bold ? FontWeight.w600 : FontWeight.w400, AppColors.brownDark)),
  ]),
);

// ============================ INPUT ITEM ============================
class InputItemPage extends StatefulWidget {
  final TerimaItem item;
  const InputItemPage({super.key, required this.item});

  @override
  State<InputItemPage> createState() => _InputItemPageState();
}

class _InputItemPageState extends State<InputItemPage> {
  late final TextEditingController _qty = TextEditingController(text: fmtQ(widget.item.remaining));
  final _note = TextEditingController();

  /// Tanggal kadaluwarsa yang dipilih. Awalnya dihitung dari batas
  /// kadaluwarsa bahan (mis. 2 minggu), bisa diubah manual.
  DateTime _date = DateTime.now();
  int _shelfValue = 0;
  String _shelfUnit = 'hari';
  bool _shelfLoaded = false; // sudah selesai memuat data bahan
  bool _manual = false; // tanggal sudah dipilih manual -> jangan ditimpa

  @override
  void initState() {
    super.initState();
    _muatBatasKadaluwarsa();
  }

  /// Ambil batas kadaluwarsa bahan dan hitung tanggal otomatisnya.
  Future<void> _muatBatasKadaluwarsa() async {
    Ingredient? ing;
    try {
      if (widget.item.ingredientId.isNotEmpty) {
        ing = await IngredientService.instance
            .watchOne(widget.item.ingredientId)
            .first;
      }
    } catch (e) {
      debugPrint('Gagal memuat batas kadaluwarsa: $e');
    }
    if (!mounted) return;
    setState(() {
      _shelfLoaded = true;
      if (ing != null) {
        _shelfValue = ing.shelfLifeValue;
        _shelfUnit = ing.shelfLifeUnit;
      }
      if (!_manual && _shelfValue > 0) {
        _date = _tambahBatas(DateTime.now(), _shelfValue, _shelfUnit);
      }
    });
  }

  static DateTime _tambahBatas(DateTime dari, int nilai, String satuan) {
    switch (satuan) {
      case 'minggu':
        return dari.add(Duration(days: nilai * 7));
      case 'bulan':
        return DateTime(dari.year, dari.month + nilai, dari.day);
      default: // hari
        return dari.add(Duration(days: nilai));
    }
  }

  String get _teksBatas => _shelfValue > 0 ? '$_shelfValue $_shelfUnit' : '';

  @override
  void dispose() {
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  double get _nilai => double.tryParse(_qty.text.trim().replaceAll(',', '.')) ?? 0;

  void _step(int d) {
    final v = (_nilai + d).clamp(0, 99999).toDouble();
    setState(() => _qty.text = fmtQ(v));
  }

  Future<void> _pickDate() async {
    final r = await showCustomDateDialog(
      context,
      initial: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (r != null) {
      setState(() {
        _date = r;
        _manual = true;
      });
    }
  }

  void _save() {
    // Tanggal belum terisi otomatis (data bahan belum termuat / batas belum
    // diatur) dan belum dipilih manual: minta pilih tanggal dulu.
    if (!_manual && (!_shelfLoaded || _shelfValue <= 0)) {
      showErrorToast(
        ScaffoldMessenger.of(context),
        'Pilih tanggal kadaluwarsa terlebih dahulu.',
      );
      return;
    }
    widget.item
      ..received = _nilai
      ..expiry = _date
      ..note = _note.text;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TerimaTopBar(title: 'Input Item'),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: AppColors.cardWarnBg,
                    padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
                    child: TItemTile(name: widget.item.name, sub: 'Dipesan ${widget.item.orderedText}'),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(25, 18, 25, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Jumlah Diterima', required: true),
                        Row(children: [
                          _StepBtn('-', () => _step(-1)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: cardDeco(),
                              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                IntrinsicWidth(
                                  child: TextField(
                                    controller: _qty,
                                    textAlign: TextAlign.center,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: ts(16, FontWeight.w600, AppColors.brownDark),
                                    decoration: const InputDecoration(
                                        isDense: true, border: InputBorder.none, constraints: BoxConstraints(minWidth: 24)),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(widget.item.unit, style: ts(13.5, FontWeight.w400, AppColors.subText)),
                              ]),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StepBtn('+', () => _step(1)),
                        ]),
                        const SizedBox(height: 16),
                        _label('Tanggal Kadaluwarsa', required: true),
                        InkWell(
                          onTap: _pickDate,
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: cardDeco(),
                            child: Row(children: [
                              const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.brown),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(
                                      '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}',
                                      style: ts(14, FontWeight.w400, AppColors.brownDark))),
                              const Icon(Icons.keyboard_arrow_down, size: 20, color: AppColors.brown),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TWarnBox(
                          !_shelfLoaded || _shelfValue > 0
                              ? 'Tanggal kadaluwarsa secara otomatis dibuat sesuai Batas Kadaluwarsa ${_shelfLoaded ? _teksBatas : '...'} yang sudah dibuat sebelumnya.\n\nJika tanggal tidak sesuai silahkan atur tanggal secara manual.'
                              : 'Batas Kadaluwarsa bahan ini belum diatur.\n\nSilahkan atur tanggal kadaluwarsa secara manual.',
                          boldText: !_shelfLoaded ? '...' : (_shelfValue > 0 ? _teksBatas : null),
                        ),
                        const SizedBox(height: 16),
                        _label('Catatan', optional: true),
                        Container(
                          decoration: cardDeco(),
                          child: TextField(
                            controller: _note,
                            maxLines: 4,
                            style: ts(14, FontWeight.w400, AppColors.brownDark),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.all(12),
                              hintText: 'Contoh: Kemasan sedikit penyok.',
                              hintStyle: ts(14, FontWeight.w400, AppColors.subText.withValues(alpha: 0.6)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(25, 8, 25, MediaQuery.of(context).padding.bottom + 16),
            child: TButton('Simpan Item', onTap: _save),
          ),
        ],
      ),
    );
  }

  Widget _label(String t, {bool required = false, bool optional = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      Expanded(child: Text(t, style: ts(14, FontWeight.w600, AppColors.brownDark))),
      if (required) Text('*Wajib', style: ts(12, FontWeight.w500, AppColors.red)),
      if (optional) Text('Opsional', style: ts(12, FontWeight.w400, AppColors.subText)),
    ]),
  );
}

class _StepBtn extends StatelessWidget {
  final String s;
  final VoidCallback onTap;
  const _StepBtn(this.s, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Container(
      width: 44, height: 44,
      alignment: Alignment.center,
      decoration: cardDeco(),
      child: Text(s, style: ts(18, FontWeight.w600, AppColors.brown)),
    ),
  );
}
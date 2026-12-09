import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks;
import 'package:flutter/material.dart';

import '../../kitchen/kitchen_model.dart' show RestockRequest, RestockStatus;
import '../../models/purchase_order.dart' show PoStatus, PurchaseOrder;
import '../../models/opname_data.dart';
import '../../models/receipt_data.dart' show PoReceipt;
import '../../services/receipt_service.dart' show ReceiptService;
import '../../models/transaction_data.dart';
import '../../models/waste_data.dart';
import '../../services/transaction_service.dart' show TrxStatus;
import '../partials/colors.dart';

TextStyle ak(double s, FontWeight w, Color c, {double? h}) =>
    ks(s * 1.1, w: w, c: c, h: h);

// ============================ STATUS & MODEL (DUMMY) ============================
enum AkStatus { selesai, diproses, menunggu, ditolak, dibatalkan, sebagian, tumpah, rusak, expired }

const _label = {
  AkStatus.selesai: 'Selesai',
  AkStatus.diproses: 'Diproses',
  AkStatus.menunggu: 'Menunggu',
  AkStatus.ditolak: 'Ditolak',
  AkStatus.dibatalkan: 'Dibatalkan',
  AkStatus.sebagian: 'Diterima Sebagian',
  AkStatus.tumpah: 'Tumpah',
  AkStatus.rusak: 'Rusak',
  AkStatus.expired: 'Expired',
};

String akLabel(AkStatus s) => _label[s]!;

(Color, Color) _tone(AkStatus s) {
  switch (s) {
    case AkStatus.selesai:
      return (AppColors.safeTagBg, AppColors.green);
    case AkStatus.diproses:
    case AkStatus.sebagian:
    case AkStatus.rusak:
      return (AppColors.infoBg, AppColors.sectionText);
    case AkStatus.menunggu:
    case AkStatus.tumpah:
      return (AppColors.warningStatusBg, AppColors.warningStatusText);
    default:
      return (AppColors.exhaustedStatusBg, AppColors.red);
  }
}

class AkItem {
  final String code, l1, l2;
  final AkStatus status;
  final String? note, r1, r2;
  final Object? ref; // objek asli (mis. RestockRequest) untuk buka detail
  const AkItem(this.code, this.l1, this.l2, this.status,
      {this.note, this.r1, this.r2, this.ref});
}

// ---- Request Restock (data asli) ----
const _bln = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const _blnPanjang = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

/// 29 Nov 2026, 19:41
String akWaktu(DateTime d) =>
    '${d.day} ${_bln[d.month - 1]} ${d.year}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// 27 November 2026
String akTanggal(DateTime d) => '${d.day} ${_blnPanjang[d.month - 1]} ${d.year}';

AkStatus akDariRestock(RestockStatus s) => switch (s) {
  RestockStatus.menunggu => AkStatus.menunggu,
  RestockStatus.diproses => AkStatus.diproses,
  RestockStatus.selesai => AkStatus.selesai,
  RestockStatus.ditolak => AkStatus.ditolak,
};

AkItem akDariRequest(RestockRequest r) => AkItem(
  r.kode,
  '${r.items.length} item',
  akWaktu(r.waktu),
  akDariRestock(r.status),
  note: r.status == RestockStatus.selesai && r.poDibuat != null
      ? 'PO dibuat pada ${akWaktu(r.poDibuat!)}'
      : null,
  ref: r,
);

// ---- Purchase Order (data asli) ----
AkStatus akDariPoStatus(PoStatus s) => switch (s) {
  PoStatus.draft || PoStatus.menunggu => AkStatus.menunggu,
// Bagi Owner, PO yang sudah di-ACC = selesai (tinggal pengiriman/penerimaan).
  PoStatus.diproses || PoStatus.diterima => AkStatus.selesai,
  PoStatus.ditolak => AkStatus.ditolak,
};

AkItem akDariPo(PurchaseOrder p) => AkItem(
  p.code,
  p.supplier,
  p.summary,
  akDariPoStatus(p.status),
  r1: p.status == PoStatus.diterima ? 'Diterima' : null,
  r2: p.status == PoStatus.diterima && p.receivedAt != null ? akTanggal(p.receivedAt!) : null,
  ref: p,
);

// ---- Terima (riwayat penerimaan PO) ----
/// Jumlah item PO yang sudah lengkap (akumulasi semua penerimaan >= jumlah PO).
int akTerimaLengkap(PurchaseOrder p, List<PoReceipt> rs) {
  final got = <String, double>{};
  for (final r in rs) {
    for (final l in r.items) {
      final k = ReceiptService.kunci(l.ingredientId, l.name);
      got[k] = (got[k] ?? 0) + l.received;
    }
  }
  return p.items
      .where((i) => (got[ReceiptService.kunci(i.ingredientId, i.name)] ?? 0) + 1e-6 >= i.qty)
      .length;
}

AkItem akDariTerima(PurchaseOrder p, List<PoReceipt> rs) {
  final selesai = p.status == PoStatus.diterima;
  final tgl = p.receivedAt ?? (rs.isEmpty ? null : rs.last.createdAt);
  return AkItem(
    p.code,
    p.supplier,
    p.summary,
    selesai ? AkStatus.selesai : AkStatus.sebagian,
    r1: selesai ? 'Diterima' : '${akTerimaLengkap(p, rs)} dari ${p.items.length} item',
    r2: selesai ? (tgl == null ? null : akTanggal(tgl)) : 'sudah diterima lengkap',
    ref: p,
  );
}

AkStatus akDariOpname(OpnameStatus s) => switch (s) {
  OpnameStatus.draft => AkStatus.diproses,
  OpnameStatus.menunggu => AkStatus.menunggu,
  OpnameStatus.selesai => AkStatus.selesai,
  OpnameStatus.ditolak => AkStatus.ditolak,
};

AkItem akDariOpnameSession(OpnameSession s) {
  final isRejectedDraft =
      s.status == OpnameStatus.draft && s.note != null && s.note!.isNotEmpty;
  final status = isRejectedDraft ? AkStatus.ditolak : akDariOpname(s.status);
  final noteBase = 'Dicatat Oleh: ${s.createdByName}';
  final fullNote = (s.note != null && s.note!.isNotEmpty && s.status != OpnameStatus.selesai)
      ? '$noteBase · Alasan ditolak: ${s.note}'
      : noteBase;
  return AkItem(
    s.dateRangeLabel,
    '${s.sesuaiCount} Sesuai · ${s.selisihCount} Selisih',
    '${s.countedCount}/${s.totalCount} Bahan',
    status,
    note: fullNote,
    ref: s,
  );
}

AkStatus akDariWasteReason(String reason) {
  switch (reason.toLowerCase()) {
    case 'tumpah':
      return AkStatus.tumpah;
    case 'rusak':
      return AkStatus.rusak;
    default:
      return AkStatus.expired;
  }
}

AkItem akDariWaste(WasteItem w) => AkItem(
  w.ingredientName,
  akWaktu(w.createdAt),
  '',
  akDariWasteReason(w.reason),
  r2: w.formattedQuantity,
  ref: w,
);

String akRupiah(int v, {bool space = true}) {
  final str = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
    buf.write(str[i]);
  }
  return '${v < 0 ? '-' : ''}Rp${space ? ' ' : ''}$buf';
}

/// 29 Nov 2026
String akTanggalPendek(DateTime d) => '${d.day} ${_bln[d.month - 1]} ${d.year}';

AkStatus akDariTrxStatus(String s) => switch (s) {
  TrxStatus.selesai => AkStatus.selesai,
  TrxStatus.dibatalkan => AkStatus.dibatalkan,
  _ => AkStatus.diproses,
};

AkItem akDariTransaksi(TransactionData t) => AkItem(
  t.code,
  akWaktu(t.createdAt),
  '',
  akDariTrxStatus(t.status),
  r1: akRupiah(t.total),
  r2: '${t.itemCount} Item',
  ref: t,
);

const _po = ['PO-0016', 'PT Abdi Jaya', '1 item · Rp 90.000'];
const _rr = ['RR-241129-002', '1 item', '29 Nov 2026, 19:41'];
const _op = ['Opname Mingguan', '16 Nov - 22 Nov', '40/40 Bahan'];

/// Daftar menunggu persetujuan. type: 0 PO, 1 Request Restock, 2 Opname.
List<AkItem> akPending(int type) {
  final d = [_po, _rr, _op][type];
  return List.generate(5, (_) => AkItem(d[0], d[1], d[2], AkStatus.menunggu));
}

// ============================ WIDGET UMUM ============================
class AkTopBar extends StatelessWidget {
  final String title;
  const AkTopBar(this.title, {super.key});

  @override
  Widget build(BuildContext context) => KitchenTopBar(title: title);
}

class AkBadge extends StatelessWidget {
  final AkStatus status;
  final String? label;
  const AkBadge(this.status, {super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final t = _tone(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: t.$1, borderRadius: BorderRadius.circular(20)),
      child: Text(label ?? akLabel(status), style: ak(11.5, FontWeight.w600, t.$2)),
    );
  }
}

class AkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool danger; // outlined merah
  const AkButton(this.label, this.onTap, {super.key, this.danger = false});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 56,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: danger ? Colors.white : KP.orange,
        foregroundColor: danger ? AppColors.red : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: danger ? const BorderSide(color: AppColors.red) : BorderSide.none,
        ),
      ),
      child: Text(label, style: ak(16, FontWeight.w700, danger ? AppColors.red : Colors.white)),
    ),
  );
}

/// Area tombol di bagian bawah halaman.
class AkBottom extends StatelessWidget {
  final List<Widget> children;
  const AkBottom(this.children, {super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(25, 8, 25, 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          children[i],
        ],
      ]),
    ),
  );
}

class AkInfo extends StatelessWidget {
  final String text;
  final bool error;
  const AkInfo(this.text, {super.key, this.error = false});

  @override
  Widget build(BuildContext context) {
    final c = error ? AppColors.red : AppColors.warmSubtitle;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: error ? AppColors.exhaustedStatusBg : AppColors.selectedBg,
          borderRadius: BorderRadius.circular(8)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(error ? Icons.error : Icons.info_outline, size: 18, color: c),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: ak(12.5, FontWeight.w400, c, h: 1.4))),
      ]),
    );
  }
}

class AkKV extends StatelessWidget {
  final String k, v;
  const AkKV(this.k, this.v, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(children: [
      Expanded(child: Text(k, style: ak(12.5, FontWeight.w600, AppColors.warmLabel))),
      Text(v, style: ak(12.5, FontWeight.w500, AppColors.neutralText)),
    ]),
  );
}

Widget akTitle(String t) => Container(
  width: double.infinity,
  padding: const EdgeInsets.only(bottom: 8),
  decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.navDivider))),
  child: Text(t, style: ak(16, FontWeight.w700, AppColors.sectionText)),
);

BoxDecoration akCard({Color color = Colors.white}) => kCardDecoration(color: color);

// ============================ DIALOG SETUJU / TOLAK ============================
Future<String?> _dialog(BuildContext c,
    {required bool tolak, required String prefix, required String highlight, required String sub}) =>
    showDialog<String>(
      context: c,
      builder: (_) => _AkDialog(tolak: tolak, prefix: prefix, highlight: highlight, sub: sub),
    );

/// Dialog "Setujui ...?". Mengembalikan true kalau owner menyetujui.
Future<bool> akSetuju(BuildContext c,
    {required String prefix,
      required String highlight,
      required String done,
      Future<void> Function()? kirim}) async {
  final r = await _dialog(c,
      tolak: false, prefix: prefix, highlight: highlight, sub: 'Tindakan ini tidak dapat diulang kembali');
  if (r == null) return false;
  try {
    await kirim?.call();
  } catch (e) {
    if (c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text('Gagal menyetujui: $e')));
    }
    return false;
  }
  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(done)));
  return true;
}

/// Dialog "Tolak ...?" dengan alasan wajib. Mengembalikan true kalau ditolak.
Future<bool> akTolak(BuildContext c,
    {required String prefix,
      required String highlight,
      required String sub,
      required String done,
      Future<void> Function(String alasan)? kirim}) async {
  final r = await _dialog(c, tolak: true, prefix: prefix, highlight: highlight, sub: sub);
  if (r == null) return false;
  try {
    await kirim?.call(r);
  } catch (e) {
    if (c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text('Gagal menolak: $e')));
    }
    return false;
  }
  if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(done)));
  return true;
}

class _AkDialog extends StatefulWidget {
  final bool tolak;
  final String prefix, highlight, sub;
  const _AkDialog(
      {required this.tolak, required this.prefix, required this.highlight, required this.sub});

  @override
  State<_AkDialog> createState() => _AkDialogState();
}

class _AkDialogState extends State<_AkDialog> {
  final _c = TextEditingController();
  bool _err = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tolak;
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                  color: t ? AppColors.deleteIconBg : AppColors.iconBox,
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(t ? Icons.close_rounded : Icons.help_outline_rounded,
                  size: 28, color: t ? AppColors.red : KP.orange),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text.rich(
                TextSpan(
                    style: ak(17, FontWeight.w700, KP.ink, h: 1.38),
                    children: [
                      TextSpan(text: widget.prefix),
                      TextSpan(
                          text: widget.highlight,
                          style: ak(17, FontWeight.w700, KP.orange, h: 1.38)),
                      const TextSpan(text: '?'),
                    ]),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(widget.sub,
                  textAlign: TextAlign.center,
                  style: ak(13, FontWeight.w400, AppColors.neutralText, h: 1.45)),
            ),
            if (t) ...[
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                    child: Text('Alasan', style: ak(14, FontWeight.w700, KP.ink))),
                Text('*Wajib', style: ak(12, FontWeight.w600, AppColors.red)),
              ]),
              const SizedBox(height: 8),
              TextField(
                controller: _c,
                maxLines: 3,
                onChanged: (_) => setState(() => _err = false),
                style: ak(14, FontWeight.w400, KP.ink),
                decoration: InputDecoration(
                  hintText: 'Berikan alasan penolakan',
                  hintStyle: ak(13.5, FontWeight.w400, AppColors.mutedText),
                  contentPadding: const EdgeInsets.all(14),
                  enabledBorder: _b(KP.line),
                  focusedBorder: _b(KP.brown, 1.5),
                ),
              ),
              if (_err)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Alasan wajib diisi',
                          style: ak(12, FontWeight.w500, AppColors.red))),
                ),
            ],
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: _Btn(t ? 'Kembali' : 'Batal', null,
                      () => Navigator.pop(context))),
              const SizedBox(width: 12),
              Expanded(
                child: _Btn(t ? 'Tolak' : 'Setuju', t ? AppColors.red : KP.orange,
                    () {
                  if (t && _c.text.trim().isEmpty) {
                    setState(() => _err = true);
                    return;
                  }
                  Navigator.pop(context, _c.text.trim());
                }),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  OutlineInputBorder _b(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w));
}

class _Btn extends StatelessWidget {
  final String label;
  final Color? fill;
  final VoidCallback onTap;
  const _Btn(this.label, this.fill, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill ?? Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: fill == null ? Border.all(color: KP.brown) : null,
      ),
      child: Text(label,
          style: ak(14.5, FontWeight.w700, fill == null ? KP.brown : Colors.white)),
    ),
  );
}
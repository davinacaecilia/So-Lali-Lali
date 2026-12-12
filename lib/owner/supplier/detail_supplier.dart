import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar, kCardDecoration;
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/ingredient_options.dart' show formatQty;
import '../../constants/supplier_options.dart';
import '../../models/ingredient.dart';
import '../../models/supplier_data.dart';
import '../../services/ingredient_service.dart';
import '../../services/supplier_service.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import 'edit_supplier.dart';
import 'popup_pilihbahan.dart' show BahanOption, PilihBahanMode, showPilihBahanSheet;
import 'popup_ubahharga.dart' show UbahHargaSheet;

// ===== Model tampilan =====
enum StatusStok { aman, menipis, habis }

class BahanSupplier {
  final String? ingredientId;
  final String nama;
  final String kategori;
  final int harga; // rupiah per satuan
  final String satuan;
  final double stok; // dalam satuan bahan (mis. kg)
  final double stokMinimum;
  final String? stokText; // mis. "6 L" (siap tampil)
  final bool utama;

  const BahanSupplier({
    this.ingredientId,
    required this.nama,
    this.kategori = 'Lainnya',
    required this.harga,
    required this.satuan,
    required this.stok,
    required this.stokMinimum,
    this.stokText,
    this.utama = false,
  });

  StatusStok get status {
    if (stok <= 0) return StatusStok.habis;
    if (stok < stokMinimum) return StatusStok.menipis;
    return StatusStok.aman;
  }

  String get stokLabel => stokText ?? '$stok $satuan';

  BahanSupplier copyWith({int? harga, bool? utama}) => BahanSupplier(
    ingredientId: ingredientId,
    nama: nama,
    kategori: kategori,
    harga: harga ?? this.harga,
    satuan: satuan,
    stok: stok,
    stokMinimum: stokMinimum,
    stokText: stokText,
    utama: utama ?? this.utama,
  );
}

class DetailSupplierPage extends StatefulWidget {
  /// id dokumen supplier di Firestore
  final String supplierId;
  final bool embedded;

  const DetailSupplierPage({
    super.key,
    required this.supplierId,
    this.embedded = false,
  });

  @override
  State<DetailSupplierPage> createState() => _DetailSupplierPageState();
}

class _DetailSupplierPageState extends State<DetailSupplierPage> {
  SupplierData? _supplier;
  List<SupplierItem> _items = [];
  List<Ingredient> _ingredients = [];

  bool _supplierLoaded = false;
  bool _itemsLoaded = false;
  bool _ingredientsLoaded = false;
  String? _error;

  final List<StreamSubscription<dynamic>> _subs = [];

  void _subscribe() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _supplierLoaded = false;
    _itemsLoaded = false;
    _ingredientsLoaded = false;
    _error = null;
    _subs.add(
      SupplierService.instance.watchOne(widget.supplierId).listen(
            (s) {
          if (!mounted) return;
          setState(() {
            _supplier = s;
            _supplierLoaded = true;
          });
        },
        onError: _onError,
      ),
    );
    _subs.add(
      SupplierService.instance.watchItems(widget.supplierId).listen(
            (list) {
          if (!mounted) return;
          setState(() {
            _items = list;
            _itemsLoaded = true;
          });
        },
        onError: _onError,
      ),
    );
    _subs.add(
      IngredientService.instance.watchAll().listen(
            (list) {
          if (!mounted) return;
          setState(() {
            _ingredients = list;
            _ingredientsLoaded = true;
          });
        },
        onError: _onError,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant DetailSupplierPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.supplierId != widget.supplierId) {
      setState(() => _subscribe());
    }
  }

  void _onError(Object e) {
    debugPrint('detail supplier error: $e');
    if (!mounted) return;
    setState(() => _error = 'Gagal memuat data supplier.');
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  /// Gabungkan item supplier dengan data bahan (nama, kategori, satuan, stok).
  List<BahanSupplier> get _bahan {
    final byId = {for (final i in _ingredients) i.id: i};
    final list = <BahanSupplier>[];

    for (final it in _items) {
      final ing = byId[it.ingredientId];
      if (ing == null) continue; // bahan sudah dihapus
      list.add(
        BahanSupplier(
          ingredientId: ing.id,
          nama: ing.name,
          kategori: ing.category.label,
          harga: it.price,
          satuan: ing.unit.label,
          stok: ing.totalStock / ing.unit.factor,
          stokMinimum: ing.minStock / ing.unit.factor,
          stokText: formatQty(ing.totalStock, ing.unit),
          utama: ing.mainSupplierId == widget.supplierId,
        ),
      );
    }
    list.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
    return list;
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  /// Jalankan aksi tulis ke Firestore, tampilkan hasilnya sebagai snackbar.
  Future<void> _jalankan(Future<void> Function() aksi, String sukses) async {
    try {
      await aksi();
      _pesan(sukses);
    } on ServiceException catch (e) {
      _pesan(e.message);
    } catch (e) {
      debugPrint('aksi supplier error: $e');
      _pesan('Terjadi kesalahan. Coba lagi.');
    }
  }

  Future<void> _editSupplier(SupplierData s) async {
    final hasil = await Navigator.push<EditSupplierResult>(
      context,
      slideFromRightRoute(EditSupplierPage(
        supplierId: s.id,
        nama: s.name,
        pic: s.pic,
        telp: s.phone,
        email: s.email,
        alamat: s.address,
        paymentTerm: s.paymentTerm,
        isActive: s.isActive,
      )),
    );
    if (!mounted) return;
    if (hasil?.dihapus == true) Navigator.pop(context); // supplier sudah dihapus
  }

  Future<void> _tambahBahan(SupplierData s) async {
    if (!_ingredientsLoaded) {
      _pesan('Memuat daftar bahan, coba lagi sebentar.');
      return;
    }
    if (_ingredients.isEmpty) {
      _pesan('Belum ada bahan. Tambahkan bahan dulu di tab Bahan.');
      return;
    }
    final picked = await showPilihBahanSheet(
      context,
      options: _ingredients.map(BahanOption.fromIngredient).toList(),
      usedIds: _items.map((e) => e.ingredientId).toSet(),
      usedLabel: 'Sudah disuplai',
      mode: PilihBahanMode.supplier,
    );
    if (!mounted || picked == null) return;
    await _jalankan(
          () => SupplierService.instance.saveItems(s.id, upserts: [
        SupplierItemInput(
          ingredientId: picked.option.id,
          price: picked.price,
          isMain: picked.isMain,
        ),
      ]),
      'Bahan ditambahkan',
    );
  }

  Future<void> _ubahHarga(SupplierData s, BahanSupplier b) async {
    final id = b.ingredientId;
    if (id == null) return;
    final hasil = await UbahHargaSheet.show(
      context,
      namaBahan: b.nama,
      kategori: b.kategori,
      satuan: b.satuan,
      hargaAwal: b.harga,
      utama: b.utama,
      namaSupplier: s.name,
      idSupplier: s.id,
    );
    if (!mounted || hasil == null) return;
    if (hasil.hapus) {
      await _jalankan(
            () => SupplierService.instance.removeItem(s.id, id),
        'Bahan dihapus dari supplier',
      );
    } else {
      await _jalankan(
            () => SupplierService.instance
            .updatePrice(s.id, id, hasil.harga!, isMain: hasil.utama),
        'Harga diperbarui',
      );
    }
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = _buildBody();

    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: kFont),
      ),
      child: widget.embedded
          ? body
          : Scaffold(
              backgroundColor: KP.bg,
              body: Column(
                children: [
                  _Header(onBack: () => Navigator.pop(context)),
                  Expanded(
                    child: AdaptiveCenteredPane(maxWidth: 820, child: body),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildBody() {
    if (_error != null) return _pesanTengah(_error!);

    if (!(_supplierLoaded && _itemsLoaded && _ingredientsLoaded)) {
      return const Center(
        child: CircularProgressIndicator(color: KP.orange),
      );
    }

    final s = _supplier;
    if (s == null || s.isDeleted) return _pesanTengah('Supplier tidak ditemukan.');

    final bahan = _bahan;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(25, 18, 25, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildProfilCard(s),
          const SizedBox(height: 16),
          _buildInfoKontak(s),
          const SizedBox(height: 16),
          _buildBahan(s, bahan),
        ],
      ),
    );
  }

  Widget _pesanTengah(String teks) {
    return Center(
      child: Text(teks,
          style: ks(15, c: AppColors.mutedText)),
    );
  }

  // ===== Profil + Tombol Kontak =====
  Widget _buildProfilCard(SupplierData s) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: kCardDecoration(),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.iconBox,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  supplierInitials(s.name),
                  style: ks(18, w: FontWeight.w700, c: AppColors.warningStatusText),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ks(16.5, w: FontWeight.w700, c: KP.ink, h: 1.25),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${s.code.isNotEmpty ? '${s.code} · ' : ''}${s.pic}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(12.5, c: KP.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: s.isActive
                      ? AppColors.safeTagBg
                      : AppColors.exhaustedStatusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      s.isActive ? Icons.check : Icons.close,
                      size: 11,
                      color: s.isActive ? AppColors.green : AppColors.red,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      s.isActive ? 'Aktif' : 'Nonaktif',
                      style: ks(
                        11.5,
                        w: FontWeight.w600,
                        c: s.isActive ? AppColors.green : AppColors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _tombolKontak(Icons.call, 'Telepon', () => _telepon(s)),
              const SizedBox(width: 10),
              _tombolKontak(Icons.chat, 'WhatsApp', () => _whatsapp(s)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tombolKontak(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: SizedBox(
        height: 44,
        child: ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18, color: AppColors.white),
          label: Text(
            label,
            style: ks(14, w: FontWeight.w600, c: AppColors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.barDark,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  // ===== Tombol Telepon & WhatsApp =====
  /// "+62 812-3344-5566" / "0812-3344-5566" -> "628123344556" (tanpa + / spasi / strip).
  String _nomorInternasional(String raw) {
    var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.isEmpty) return '';
    if (d.startsWith('62')) return d;
    d = d.replaceFirst(RegExp(r'^0+'), '');
    return '62$d';
  }

  Future<void> _bukaKontak(Uri uri, String gagal) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _pesan(gagal);
    } catch (e) {
      debugPrint('buka kontak error: $e');
      _pesan(gagal);
    }
  }

  Future<void> _telepon(SupplierData s) async {
    final no = _nomorInternasional(s.phone);
    if (no.isEmpty) return _pesan('Nomor telepon supplier belum diisi.');
    await _bukaKontak(Uri(scheme: 'tel', path: '+$no'),
        'Tidak bisa membuka aplikasi telepon.');
  }

  Future<void> _whatsapp(SupplierData s) async {
    final no = _nomorInternasional(s.phone);
    if (no.isEmpty) return _pesan('Nomor WhatsApp supplier belum diisi.');
    await _bukaKontak(Uri.parse('https://wa.me/$no'),
        'Tidak bisa membuka WhatsApp. Pastikan aplikasinya terpasang.');
  }

  // ===== Judul section dengan garis =====
  Widget _sectionTitle(String title, Widget trailing) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: ks(15.5, w: FontWeight.w700, c: AppColors.barDark)),
            trailing,
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: KP.line),
      ],
    );
  }

  // ===== Informasi Kontak =====
  Widget _buildInfoKontak(SupplierData s) {
    Widget baris(String label, String value, {bool last = false}) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: ks(13, c: KP.inkSoft)),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  value.isEmpty ? '-' : value,
                  textAlign: TextAlign.right,
                  style: ks(13.5, w: FontWeight.w600, c: KP.ink),
                ),
              ),
            ],
          ),
        ),
        if (!last) const Divider(height: 1, color: KP.line),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: kCardDecoration(),
      child: Column(
        children: [
          _sectionTitle(
            'Informasi Kontak',
            GestureDetector(
              onTap: () => _editSupplier(s),
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.edit_outlined,
                    size: 20, color: AppColors.barDark),
              ),
            ),
          ),
          const SizedBox(height: 4),
          baris('PIC', s.pic),
          baris('Telepon', s.phone),
          baris('Email', s.email),
          baris('Alamat', s.address),
          baris('Termin Pembayaran', s.paymentTerm, last: true),
        ],
      ),
    );
  }

  // ===== Bahan yang Disuplai =====
  Widget _buildBahan(SupplierData s, List<BahanSupplier> bahan) {
    final perluDipesan =
        bahan.where((b) => b.status != StatusStok.aman).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      decoration: kCardDecoration(),
      child: Column(
        children: [
          _sectionTitle(
            'Bahan yang Disuplai (${bahan.length})',
            Material(
              color: AppColors.barDark.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                onTap: () => _tambahBahan(s),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_rounded,
                          size: 17, color: AppColors.barDark),
                      const SizedBox(width: 4),
                      Text(
                        'Tambah',
                        style:
                            ks(13.5, w: FontWeight.w600, c: AppColors.barDark),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (bahan.isNotEmpty) ...[
            if (perluDipesan > 0) _buildBannerInfo(perluDipesan),
            ...bahan.asMap().entries.map((e) => _BahanTile(
              bahan: e.value,
              isLast: e.key == bahan.length - 1,
              onTap: () => _ubahHarga(s, e.value),
            )),
          ] else
            _buildEmptyState(s),
        ],
      ),
    );
  }

  Widget _buildBannerInfo(int jumlah) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        border: Border.all(color: AppColors.infoBorder),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 17, color: AppColors.infoText),
          const SizedBox(width: 8),
          Text('$jumlah bahan perlu dipesan',
              style: ks(13, w: FontWeight.w500, c: AppColors.infoText)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(SupplierData s) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      decoration: BoxDecoration(
        color: AppColors.cardHighlight,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.peach,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.inventory_2_outlined,
                size: 30, color: KP.brown),
          ),
          const SizedBox(height: 18),
          Text('Belum ada bahan yang disuplai',
              textAlign: TextAlign.center,
              style: ks(15, w: FontWeight.w700, c: KP.ink)),
          const SizedBox(height: 8),
          Text(
            'Tambahkan bahan baku yang dipasok oleh supplier ini untuk mulai mengelola stok.',
            textAlign: TextAlign.center,
            style: ks(14, c: AppColors.photoHint, h: 1.4),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () => _tambahBahan(s),
            icon: const Icon(Icons.add, size: 18, color: AppColors.barDark),
            label: Text('Tambah Bahan',
                style: ks(15, w: FontWeight.w600, c: AppColors.barDark)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(142, 40),
              side: const BorderSide(color: AppColors.barDark),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}

// ===== Item bahan =====
class _BahanTile extends StatelessWidget {
  final BahanSupplier bahan;
  final bool isLast;
  final VoidCallback onTap;
  const _BahanTile(
      {required this.bahan, required this.isLast, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : const Border(bottom: BorderSide(color: KP.line, width: 1)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(bahan.nama,
                            overflow: TextOverflow.ellipsis,
                            style: ks(14.5, w: FontWeight.w700, c: KP.ink)),
                      ),
                      if (bahan.utama) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.chipBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('Utama',
                              style: ks(10.5,
                                  w: FontWeight.w600,
                                  c: AppColors.warmSubtitle)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${formatRupiah(bahan.harga)} / ${bahan.satuan}',
                      style: ks(12.5, c: KP.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _StatusPill(bahan: bahan),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18, color: KP.inkSoft),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final BahanSupplier bahan;
  const _StatusPill({required this.bahan});

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final IconData icon;
    late final String label;

    switch (bahan.status) {
      case StatusStok.menipis:
        bg = AppColors.warningStatusBg;
        fg = AppColors.warningStatusText;
        icon = Icons.warning_amber_rounded;
        label = 'Menipis';
        break;
      case StatusStok.habis:
        bg = AppColors.exhaustedStatusBg;
        fg = AppColors.red;
        icon = Icons.cancel_outlined;
        label = 'Habis';
        break;
      case StatusStok.aman:
        bg = AppColors.safeBg;
        fg = AppColors.safeText;
        icon = Icons.check_circle_outline;
        label = 'Aman';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text('$label (${bahan.stokLabel})',
              style: ks(11.5, w: FontWeight.w600, c: fg)),
        ],
      ),
    );
  }
}

// ===== Header =====
class _Header extends StatelessWidget {
  final VoidCallback onBack;
  const _Header({required this.onBack});

  @override
  Widget build(BuildContext context) =>
      KitchenTopBar(title: 'Detail Supplier', onBack: onBack);
}
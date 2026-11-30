import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/ingredient_options.dart' show cloudinaryResize;
import '../../constants/menu_options.dart';
import '../../services/cloudinary_service.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/menu_service.dart';
import 'daftar_menu.dart';
import 'edit_resep_menu.dart';

enum _FotoAksi { kamera, galeri, hapus }

// =====================================================
// HALAMAN EDIT INFORMASI MENU
// Menyimpan ke Firestore, lalu mengembalikan MenuModel baru lewat pop.
// =====================================================
class EditDetailMenuPage extends StatefulWidget {
  final MenuModel menu;

  const EditDetailMenuPage({super.key, required this.menu});

  @override
  State<EditDetailMenuPage> createState() => _EditDetailMenuPageState();
}

class _EditDetailMenuPageState extends State<EditDetailMenuPage> {
  static const _headerBg = Color(0xFFFBF7EE);
  static const _textDark = Color(0xFF1E1408);
  static const _brown = Color(0xFF8A4B14);
  static const _beige = Color(0xFFF3E8D6);
  static const _orange = Color(0xFFE59E2C);
  static const _red = Color(0xFFC0191F);
  static const _peachIcon = Color(0xFFFBD9B8);
  static const _recipeBarBg = Color(0xFFFFEFE4);

  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;

  late String _category; // kunci kategori
  File? _newFoto;
  bool _removePhoto = false;
  bool _busy = false;

  bool get _hasPhoto =>
      _newFoto != null ||
          (!_removePhoto && (widget.menu.photoUrl?.isNotEmpty ?? false));

  @override
  void initState() {
    super.initState();
    final m = widget.menu;
    _nameCtrl = TextEditingController(text: m.name);
    _priceCtrl = TextEditingController(text: _fmtThousand(m.price));
    _category = kMenuCategories.any((c) => c.key == m.categoryKey)
        ? m.categoryKey
        : 'lainnya';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  static String _fmtThousand(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------- Foto ----------
  Future<void> _pickImage() async {
    final aksi = await showModalBottomSheet<_FotoAksi>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, color: _brown),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(ctx, _FotoAksi.kamera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, color: _brown),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(ctx, _FotoAksi.galeri),
          ),
          if (_hasPhoto)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: _red),
              title: const Text('Hapus foto', style: TextStyle(color: _red)),
              onTap: () => Navigator.pop(ctx, _FotoAksi.hapus),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );

    if (aksi == _FotoAksi.hapus) {
      setState(() {
        _newFoto = null;
        _removePhoto = true;
      });
    } else if (aksi != null) {
      await _ambilFoto(
          aksi == _FotoAksi.kamera ? ImageSource.camera : ImageSource.gallery);
    }
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    try {
      final p = await _picker.pickImage(
          source: sumber, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (p == null) return;
      final f = File(p.path);
      if (await f.length() > 5 * 1024 * 1024) {
        _showError('Ukuran foto melebihi 5 MB');
        return;
      }
      if (!mounted) return;
      setState(() {
        _newFoto = f;
        _removePhoto = false;
      });
    } catch (e) {
      debugPrint('pickImage error: $e');
      _showError('Tidak dapat mengakses kamera atau galeri');
    }
  }

  // ---------- Simpan ----------
  Future<void> _save() async {
    if (_busy) return;
    final name = _nameCtrl.text.trim();
    final price = int.tryParse(_priceCtrl.text.replaceAll('.', '')) ?? 0;
    if (name.isEmpty) return _showError('Nama menu wajib diisi');
    if (price <= 0) return _showError('Harga wajib diisi');

    final m = widget.menu;
    setState(() => _busy = true);
    try {
      String? url = m.photoUrl;
      if (_newFoto != null) {
        url = await CloudinaryService.instance.uploadImage(_newFoto!);
      } else if (_removePhoto) {
        url = null;
      }

      await MenuService.instance.updateDetail(
        m.docId,
        name: name,
        categoryKey: _category,
        price: price,
        photoUrl: _newFoto != null ? url : null,
        removePhoto: _removePhoto && _newFoto == null,
      );
      if (!mounted) return;

      Navigator.pop(
        context,
        MenuModel(
          docId: m.docId,
          id: m.id,
          name: name,
          category: menuCategoryByKey(_category).label,
          categoryKey: _category,
          price: price,
          recipe: m.recipe,
          photoUrl: url,
          imageAsset: m.imageAsset,
          icon: m.icon,
        ),
      );
    } on ServiceException catch (e) {
      _showError(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete() async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text('Menu "${widget.menu.name}" akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus', style: TextStyle(color: _red))),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await MenuService.instance.deactivate(widget.menu.docId);
      if (!mounted) return;
      // Tutup halaman edit + halaman informasi, kembali ke daftar menu.
      int n = 0;
      Navigator.of(context).popUntil((_) => n++ >= 2);
    } on ServiceException catch (e) {
      _showError(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Buka halaman edit resep. Bila disimpan, tutup halaman ini
  /// dan teruskan hasilnya ke halaman informasi.
  Future<void> _openRecipe() async {
    final r = await Navigator.push<MenuModel>(
      context,
      MaterialPageRoute(builder: (_) => EditResepMenuPage(menu: widget.menu)),
    );
    if (r != null && mounted) Navigator.pop(context, r);
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 19, 25, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildPhotoPicker(),
                  const SizedBox(height: 22),
                  _buildLabel('Nama Menu'),
                  const SizedBox(height: 8),
                  _buildNameField(),
                  const SizedBox(height: 22),
                  _buildLabel('Kategori Menu'),
                  const SizedBox(height: 8),
                  _buildDropdown(),
                  const SizedBox(height: 22),
                  _buildLabel('Harga (Rp)'),
                  const SizedBox(height: 8),
                  _buildPriceField(),
                  const SizedBox(height: 18),
                  _buildDeleteButton(),
                  const SizedBox(height: 20),
                  _buildRecipeBar(),
                ],
              ),
            ),
          ),
          _buildSaveButton(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _headerBg,
        boxShadow: [
          BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 70,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: IconButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, size: 22, color: _textDark),
                  ),
                ),
              ),
              const Text('Edit Informasi Menu',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: _textDark)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Area foto ----------
  Widget _buildPhotoPicker() {
    Widget? bg;
    if (_newFoto != null) {
      bg = Image.file(_newFoto!, fit: BoxFit.cover);
    } else if (!_removePhoto && (widget.menu.photoUrl?.isNotEmpty ?? false)) {
      bg = Image.network(
        cloudinaryResize(widget.menu.photoUrl!, width: 900),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox(),
      );
    }

    return InkWell(
      onTap: _busy ? null : _pickImage,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        height: 166,
        decoration: BoxDecoration(
          color: _beige,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _brown, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Stack(
            children: [
              if (bg != null)
                Positioned.fill(child: Opacity(opacity: 0.35, child: bg)),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: _peachIcon, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.photo_camera_outlined,
                          size: 24, color: _brown),
                    ),
                    const SizedBox(height: 14),
                    const Text('Ambil foto atau pilih dari galeri',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700, color: _textDark)),
                    const SizedBox(height: 3),
                    const Text('Maks. 5 MB',
                        style: TextStyle(fontSize: 12.5, color: _brown)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(text,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: _textDark)),
        const Text('*Wajib',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: _red)),
      ],
    );
  }

  OutlineInputBorder _border() => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: _brown, width: 1),
  );

  Widget _buildNameField() {
    return SizedBox(
      height: 56,
      child: TextField(
        controller: _nameCtrl,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(
            fontSize: 13.5, fontWeight: FontWeight.w700, color: _textDark),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 15),
          enabledBorder: _border(),
          focusedBorder: _border(),
        ),
      ),
    );
  }

  Widget _buildDropdown() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _brown, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _category,
          isExpanded: true,
          borderRadius: BorderRadius.circular(8),
          dropdownColor: Colors.white,
          icon: const Icon(Icons.keyboard_arrow_down, color: _brown),
          style: const TextStyle(
              fontSize: 13.5, fontWeight: FontWeight.w700, color: _textDark),
          items: kMenuCategories
              .map((c) => DropdownMenuItem(value: c.key, child: Text(c.label)))
              .toList(),
          onChanged: (v) {
            if (v != null) setState(() => _category = v);
          },
        ),
      ),
    );
  }

  Widget _buildPriceField() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _brown, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Row(
          children: [
            Container(
              width: 47,
              height: double.infinity,
              decoration: const BoxDecoration(
                color: _beige,
                border: Border(right: BorderSide(color: _brown, width: 1)),
              ),
              alignment: Alignment.center,
              child: const Text('Rp',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: _brown)),
            ),
            Expanded(
              child: TextField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [_ThousandFormatter()],
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: _textDark),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 17),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: _confirmDelete,
        borderRadius: BorderRadius.circular(6),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline, size: 18, color: _red),
              SizedBox(width: 6),
              Text('Hapus menu',
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: _red)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeBar() {
    return Material(
      color: _recipeBarBg,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: _busy ? null : _openRecipe,
        child: const SizedBox(
          height: 50,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Atur Rincian Resep & Bahan',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: _brown)),
                Icon(Icons.chevron_right, size: 20, color: _textDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(25, 8, 25, 22),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _busy ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: _orange,
              disabledBackgroundColor: _orange.withOpacity(0.6),
              foregroundColor: Colors.white,
              elevation: 0,
              shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: _busy
                ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white))
                : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline, size: 20),
                SizedBox(width: 8),
                Text('Simpan Perubahan',
                    style:
                    TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Formatter ribuan: 22000 -> 22.000
class _ThousandFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
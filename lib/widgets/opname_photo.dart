import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

const int _maxOpnamePhotoBytes = 5 * 1024 * 1024; // 5 MB

/// Membuka pilihan kamera / galeri untuk mengambil foto bukti opname.
Future<File?> pickOpnameProofPhoto(
  BuildContext context, {
  Color iconColor = const Color(0xFF7A4B1E),
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    constraints: MediaQuery.sizeOf(context).shortestSide >= 520
        ? const BoxConstraints(maxWidth: 540)
        : null,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: iconColor),
              title: const Text(
                'Ambil Foto',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: iconColor),
              title: const Text(
                'Pilih dari Galeri',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return null;

  final picked = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1600,
    imageQuality: 85,
  );
  if (picked == null) return null;

  final file = File(picked.path);
  final size = await file.length();
  if (!context.mounted) return null;
  if (size > _maxOpnamePhotoBytes) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Ukuran foto maksimal 5 MB')),
      );
    return null;
  }
  return file;
}

/// Menampilkan foto bukti dalam layar penuh dengan dukungan zoom.
Future<void> showOpnamePhotoPreview(
  BuildContext context, {
  File? file,
  String? photoUrl,
  String title = 'Foto Bukti Opname',
  VoidCallback? onReplace,
  VoidCallback? onRemove,
}) {
  return Navigator.push<void>(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _OpnamePhotoFullScreenPage(
        file: file,
        photoUrl: photoUrl,
        title: title,
        onReplace: onReplace,
        onRemove: onRemove,
      ),
    ),
  );
}

class _OpnamePhotoFullScreenPage extends StatelessWidget {
  final File? file;
  final String? photoUrl;
  final String title;
  final VoidCallback? onReplace;
  final VoidCallback? onRemove;

  const _OpnamePhotoFullScreenPage({
    this.file,
    this.photoUrl,
    this.title = 'Foto Bukti Opname',
    this.onReplace,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final Widget image;
    if (file != null) {
      image = Image.file(file!, fit: BoxFit.contain);
    } else if (photoUrl != null && photoUrl!.isNotEmpty) {
      image = Image.network(
        photoUrl!,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        },
        errorBuilder: (context, error, stackTrace) => const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_outlined, color: Colors.white70, size: 48),
            SizedBox(height: 8),
            Text(
              'Gagal memuat foto bukti opname',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      );
    } else {
      image = const SizedBox.shrink();
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (onReplace != null)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onReplace!();
              },
              icon: const Icon(Icons.photo_camera_outlined,
                  color: Colors.white, size: 18),
              label: const Text('Ganti', style: TextStyle(color: Colors.white)),
            ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Hapus foto',
              onPressed: () {
                Navigator.pop(context);
                onRemove!();
              },
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: image,
          ),
        ),
      ),
    );
  }
}

/// Kotak thumbnail foto bukti opname di header kartu.
/// Jika ada foto (`localFile` atau `photoUrl`), dapat diklik untuk preview penuh.
/// Jika belum ada foto dan [editable] bernilai true, menampilkan tombol tambah foto.
/// Jika belum ada foto dan [editable] bernilai false, menampilkan ikon fallback.
class OpnameThumbnailBox extends StatelessWidget {
  final double size;
  final double borderRadius;
  final File? localFile;
  final String? photoUrl;
  final bool editable;
  final VoidCallback? onPick;
  final VoidCallback? onReplace;
  final VoidCallback? onRemove;
  final Color fallbackBg;
  final Color fallbackIconColor;

  const OpnameThumbnailBox({
    super.key,
    required this.size,
    this.borderRadius = 8,
    this.localFile,
    this.photoUrl,
    this.editable = false,
    this.onPick,
    this.onReplace,
    this.onRemove,
    required this.fallbackBg,
    required this.fallbackIconColor,
  });

  bool get _hasPhoto =>
      localFile != null || (photoUrl != null && photoUrl!.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    if (_hasPhoto) {
      return GestureDetector(
        onTap: () => showOpnamePhotoPreview(
          context,
          file: localFile,
          photoUrl: photoUrl,
          onReplace: editable ? onReplace : null,
          onRemove: editable ? onRemove : null,
        ),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: SizedBox(
                width: size,
                height: size,
                child: localFile != null
                    ? Image.file(localFile!, fit: BoxFit.cover)
                    : Image.network(
                        photoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: fallbackBg,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: fallbackIconColor,
                            size: size * 0.45,
                          ),
                        ),
                      ),
              ),
            ),
            Positioned(
              right: 3,
              bottom: 3,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.zoom_out_map_rounded,
                  color: Colors.white,
                  size: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (editable) {
      return GestureDetector(
        onTap: onPick,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: fallbackBg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: fallbackIconColor.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_a_photo_outlined,
                color: fallbackIconColor,
                size: size * 0.42,
              ),
              if (size >= 52) ...[
                const SizedBox(height: 2),
                Text(
                  'Bukti',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: fallbackIconColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fallbackBg,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        Icons.assignment_outlined,
        color: fallbackIconColor,
        size: size * 0.5,
      ),
    );
  }
}

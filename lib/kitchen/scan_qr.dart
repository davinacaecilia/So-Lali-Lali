import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../kasir/kasir_theme.dart';
import '../models/opname_data.dart';
import '../services/ingredient_service.dart' show ServiceException;
import '../services/opname_service.dart';
import '../widgets/app_toast.dart';
import 'detail_stock.dart';

/// Scan QR / Barcode Bahan dengan kamera live (`mobile_scanner`).
class ScanQrPage extends StatefulWidget {
  final String sessionId;
  final List<OpnameLineItem> items;
  const ScanQrPage({
    super.key,
    required this.sessionId,
    required this.items,
  });

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage> {
  final MobileScannerController _scannerCtrl = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  OpnameLineItem? _terdeteksi;
  String? _lastScannedRaw;
  String? _notFoundCode;
  bool _flash = false;

  @override
  void dispose() {
    _scannerCtrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw == null || raw.isEmpty) continue;
      if (raw == _lastScannedRaw) return;
      _lastScannedRaw = raw;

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
          _terdeteksi = match.first;
          _notFoundCode = null;
        });
      } else {
        HapticFeedback.lightImpact();
        setState(() {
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

  Future<void> _berikutnya() async {
    final item = _terdeteksi!;
    await _scannerCtrl.stop();
    if (!mounted) return;
    final baseQty = await showDetailStockSheet(context, item: item);
    if (baseQty == null || !mounted) {
      await _scannerCtrl.start();
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      await OpnameService.instance.savePhysicalCount(
        sessionId: widget.sessionId,
        ingredientId: item.ingredientId,
        physicalStock: baseQty,
      );
      if (mounted) {
        Navigator.pop(context);
        showSuccessToast(messenger, 'Stok ${item.name} berhasil disimpan');
      }
    } on ServiceException catch (e) {
      if (!mounted) return;
      await _scannerCtrl.start();
      if (!mounted) return;
      showErrorToast(ScaffoldMessenger.of(context), e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _terdeteksi;
    return Scaffold(
      backgroundColor: KColors.navyDark,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(25, 20, 25, 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.maybePop(context),
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Scan QR Bahan',
                      textAlign: TextAlign.center,
                      style: ks(17, w: FontWeight.w700, c: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 32),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(25, 12, 25, 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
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
                          color: const Color(0xFF2A3552),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.videocam_off_outlined,
                                color: Colors.white70,
                                size: 40,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                denied
                                    ? 'Izin kamera ditolak.\nAktifkan izin kamera di Pengaturan HP > Aplikasi.'
                                    : 'Kamera tidak dapat diakses.\nPastikan izin kamera sudah diaktifkan.',
                                textAlign: TextAlign.center,
                                style: ks(13, c: Colors.white70, h: 1.4),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    // Overlay frame & kontrol flash
                    Container(
                      color: Colors.black.withValues(alpha: 0.22),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 224,
                                height: 190,
                                child: Stack(
                                  children: [
                                    _corner(top: true, left: true),
                                    _corner(top: true, left: false),
                                    _corner(top: false, left: true),
                                    _corner(top: false, left: false),
                                    Center(
                                      child: Container(
                                        width: 192,
                                        height: 2,
                                        color: KColors.amber,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Arahkan kamera ke barcode atau QR',
                                style: ks(13, w: FontWeight.w600, c: Colors.white),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pastikan kode terlihat jelas dan tidak buram',
                                style: ks(12.5, c: const Color(0xFFF3DFC0)),
                              ),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: _toggleFlash,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: _flash
                                        ? KColors.amber
                                        : const Color(0xFF4A5468)
                                            .withValues(alpha: 0.85),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _flash ? Icons.flash_on : Icons.flash_off,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Panel bawah: hasil deteksi
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(25, 22, 25, 0),
            decoration: const BoxDecoration(
              color: KColors.creamCard,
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
                    Text('Bahan terdeteksi', style: ks(13, c: KColors.rustDark)),
                    const SizedBox(height: 4),
                    Text(
                      b?.name ?? 'Belum ada',
                      style: ks(20, w: FontWeight.w800, c: KColors.navy),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b != null
                          ? '${b.code} · Stok sistem: ${b.formatQty(b.systemStock)} · ${b.category.label}'
                          : (_notFoundCode != null
                              ? 'Kode "$_notFoundCode" tidak cocok dengan bahan opname'
                              : 'Arahkan kamera ke QR/barcode bahan'),
                      style: ks(
                        13,
                        c: b == null && _notFoundCode != null
                            ? KColors.red
                            : KColors.navy,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: Material(
                        color: b == null
                            ? const Color(0xFFEFE9E1)
                            : const Color(0xFFF8DFC4),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: b == null ? null : _berikutnya,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Berikutnya',
                                style: ks(
                                  15,
                                  w: FontWeight.w700,
                                  c: b == null ? KColors.muted : KColors.rust,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward,
                                size: 18,
                                color: b == null ? KColors.muted : KColors.rust,
                              ),
                            ],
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
      ),
    );
  }

  Widget _corner({required bool top, required bool left}) {
    const sisi = BorderSide(color: KColors.amber, width: 5);
    return Positioned(
      top: top ? 0 : null,
      bottom: top ? null : 0,
      left: left ? 0 : null,
      right: left ? null : 0,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          border: Border(
            top: top ? sisi : BorderSide.none,
            bottom: top ? BorderSide.none : sisi,
            left: left ? sisi : BorderSide.none,
            right: left ? BorderSide.none : sisi,
          ),
        ),
      ),
    );
  }
}

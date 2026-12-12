import 'package:flutter/material.dart';

/// Menampilkan toast sukses bergaya pop-up coklat (seragam dengan halaman Owner).
void showSuccessToast(
  ScaffoldMessengerState messenger,
  String message, {
  Duration duration = const Duration(seconds: 3),
  VoidCallback? onAction,
  String actionLabel = 'Lihat',
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF4A3622),
        elevation: 6,
        duration: duration,
        margin: const EdgeInsets.fromLTRB(25, 0, 25, 24),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            const Icon(Icons.check, size: 20, color: Color(0xFF6FCF97)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Menampilkan toast error/peringatan bergaya pop-up senada dengan [showSuccessToast].
void showErrorToast(
  ScaffoldMessengerState messenger,
  String message, {
  Duration duration = const Duration(seconds: 3),
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF5C1E1E),
        elevation: 6,
        duration: duration,
        margin: const EdgeInsets.fromLTRB(25, 0, 25, 24),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 20,
              color: Color(0xFFFF8A80),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

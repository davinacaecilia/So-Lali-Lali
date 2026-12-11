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
            if (onAction != null)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF2C14E),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
}

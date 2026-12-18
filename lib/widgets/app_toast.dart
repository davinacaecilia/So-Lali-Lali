import 'dart:async';

import 'package:flutter/material.dart';

import '../app_navigator.dart';

OverlayEntry? _activeToastEntry;
Timer? _activeToastTimer;

void _dismissActiveToast() {
  _activeToastTimer?.cancel();
  _activeToastTimer = null;
  _activeToastEntry?.remove();
  _activeToastEntry = null;
}

void _showOverlayToast(
  ScaffoldMessengerState messenger, {
  required Color backgroundColor,
  required IconData icon,
  required Color iconColor,
  required String message,
  required Duration duration,
  VoidCallback? onAction,
  String actionLabel = 'Lihat',
}) {
  final overlay = appNavigatorKey.currentState?.overlay ??
      Overlay.maybeOf(messenger.context, rootOverlay: true);

  final card = Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Icon(icon, size: 20, color: iconColor),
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
        if (onAction != null) ...[
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () {
              _dismissActiveToast();
              onAction();
            },
            child: Text(
              actionLabel,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFFF2C14E),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  if (overlay == null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          elevation: 6,
          duration: duration,
          margin: const EdgeInsets.fromLTRB(25, 0, 25, 24),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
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
    return;
  }

  _dismissActiveToast();

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) {
      final bottomPad = MediaQuery.viewPaddingOf(ctx).bottom;
      return Positioned(
        left: 25,
        right: 25,
        bottom: 24 + bottomPad,
        child: IgnorePointer(
          ignoring: onAction == null,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Material(
                color: Colors.transparent,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, child) => Opacity(
                    opacity: v,
                    child: Transform.translate(
                      offset: Offset(0, (1 - v) * 16),
                      child: child,
                    ),
                  ),
                  child: card,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  _activeToastEntry = entry;
  overlay.insert(entry);
  _activeToastTimer = Timer(duration, () {
    if (_activeToastEntry == entry) {
      _dismissActiveToast();
    }
  });
}

/// Menampilkan toast sukses bergaya pop-up coklat di bagian bawah layar.
void showSuccessToast(
  ScaffoldMessengerState messenger,
  String message, {
  Duration duration = const Duration(seconds: 3),
  VoidCallback? onAction,
  String actionLabel = 'Lihat',
}) {
  _showOverlayToast(
    messenger,
    backgroundColor: const Color(0xFF4A3622),
    icon: Icons.check,
    iconColor: const Color(0xFF6FCF97),
    message: message,
    duration: duration,
    onAction: onAction,
    actionLabel: actionLabel,
  );
}

/// Menampilkan toast error/peringatan bergaya pop-up di bagian bawah layar.
void showErrorToast(
  ScaffoldMessengerState messenger,
  String message, {
  Duration duration = const Duration(seconds: 3),
}) {
  _showOverlayToast(
    messenger,
    backgroundColor: const Color(0xFF5C1E1E),
    icon: Icons.error_outline_rounded,
    iconColor: const Color(0xFFFF8A80),
    message: message,
    duration: duration,
  );
}

import 'package:flutter/material.dart';

/// Kunci global agar layanan di luar widget (mis. AuthService) bisa
/// berpindah halaman dan menampilkan snackbar, misalnya saat akun dinonaktifkan.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
GlobalKey<ScaffoldMessengerState>();
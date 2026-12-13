import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tubes/services/notif_service.dart';
import 'package:tubes/services/background_task.dart';
import 'firebase_options.dart';
import 'app_navigator.dart';

import 'owner/dashboard.dart';
import 'kitchen/kitchen_screen.dart';
import 'kasir/kasir_screen.dart';
import 'purchasing/dashboard.dart';
import 'owner/partials/colors.dart';

import 'screen/splash.dart';
import 'auth/login.dart';
import 'auth/daftar.dart';
import 'auth/lupa_password.dart';
import 'auth/verifikasi_akun.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotifService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      scaffoldMessengerKey: appMessengerKey,
      title: 'SO LALI-LALI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: kFont,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2F4366), // navy dari style guide
        ),
        scaffoldBackgroundColor: AppColors.background,
        bottomSheetTheme: const BottomSheetThemeData(
          constraints: BoxConstraints(maxWidth: 560),
        ),
        dialogTheme: const DialogThemeData(
          constraints: BoxConstraints(maxWidth: 480),
        ),
        useMaterial3: true,
      ),
      // home: const DashboardOwnerPage(),
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/daftar': (context) => const RegisterScreen(),
        '/lupa-password': (context) => const ForgotPasswordScreen(),
        '/verifikasi-akun': (context) => const VerifyEmailScreen(),

        // beranda per peran
        '/owner': (context) => const DashboardOwnerPage(),
        '/purchasing': (context) => const DashboardPurchasing(),
        '/kitchen': (context) => const KitchenScreen(),
        '/kasir': (context) => const KasirScreen(),
      },
    );
  }
}
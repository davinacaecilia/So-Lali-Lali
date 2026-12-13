import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show SnackBar, Text;
import '../app_navigator.dart';
import 'company_service.dart';
import 'notif_service.dart';
import 'background_task.dart';

/// Error yang pesannya sudah siap ditampilkan ke user.
class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _googleReady = false;

  /// Nama route tujuan untuk tiap role.
  /// Role tak dikenal diarahkan kembali ke '/login'.
  static String routeForRole(String role) {
    switch (role) {
      case 'owner':
        return '/owner';
      case 'purchasing':
        return '/purchasing';
      case 'kitchen':
        return '/kitchen';
      case 'cashier':
        return '/kasir';
      default:
        return '/login';
    }
  }

  /// Route beranda untuk sesi yang sedang login.
  /// null = belum login, atau akun tidak valid / nonaktif.
  Future<String?> currentRoute() async {
    final u = _auth.currentUser;
    debugPrint('currentRoute: user=${u?.uid}');
    if (u == null) return null;
    try {
      return routeForRole(await _checkRole(u.uid));
    } catch (e) {
      debugPrint('currentRoute error: $e');
      return null;
    }
  }

  Future<void> _initGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize();
    _googleReady = true;
  }

  /// Masuk / daftar dengan Google. Mengembalikan role user,
  /// atau null kalau user membatalkan pemilihan akun.
  Future<String?> signInWithGoogle() async {
    try {
      await _initGoogle();

      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw AuthException('Gagal mengambil token Google. Coba lagi.');
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final cred = await _auth.signInWithCredential(credential);
      final user = cred.user!;

      final ref = _db.collection('users').doc(user.uid);
      final doc = await ref.get();

      // Akun baru -> jadikan Owner
      if (!doc.exists) {
        await ref.set({
          'name': user.displayName ?? '',
          'email': user.email ?? '',
          'role': 'owner',
          'isActive': true,
          'ownerId': user.uid, // perusahaan = uid Owner
          'createdAt': FieldValue.serverTimestamp(),
        });
        CompanyService.instance.set(user.uid);
        _startAccountWatch(user.uid);
        return 'owner';
      }

      // Akun sudah ada: Google hanya boleh untuk Owner
      final data = doc.data()!;
      if (data['role'] != 'owner') {
        await logout();
        throw AuthException('Login Google hanya untuk Owner.');
      }
      if (data['isActive'] != true) {
        await logout();
        throw AuthException('Akun Anda nonaktif. Hubungi Owner.');
      }
      CompanyService.instance.setFromUserDoc(user.uid, data);
      _startAccountWatch(user.uid);
      return 'owner';
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthException('Login Google gagal: ${e.description ?? e.code.name}');
    } on FirebaseAuthException catch (e) {
      throw AuthException(_firebaseMessage(e));
    } on FirebaseException catch (e) {
      throw AuthException('Gagal mengakses database: ${e.message ?? e.code}');
    }
  }

  /// Nama perusahaan milik akun Owner yang sedang login ('' bila belum diisi).
  Future<String> currentBusinessName() async {
    final u = _auth.currentUser;
    if (u == null) return '';
    final doc = await _db.collection('users').doc(u.uid).get();
    return ((doc.data()?['businessName'] as String?) ?? '').trim();
  }

  /// Simpan / ubah nama perusahaan (hanya Owner, untuk dirinya sendiri).
  Future<void> setBusinessName(String name) async {
    final u = _auth.currentUser;
    if (u == null) throw AuthException('Sesi berakhir. Silakan login ulang.');
    final v = name.trim();
    if (v.isEmpty) throw AuthException('Nama perusahaan wajib diisi.');
    if (v.length > 100) throw AuthException('Nama perusahaan maksimal 100 karakter.');
    try {
      await _db.collection('users').doc(u.uid).update({'businessName': v});
    } on FirebaseException catch (e) {
      throw AuthException('Gagal menyimpan nama perusahaan: ${e.message ?? e.code}');
    }
  }

  /// Login email + password. Mengembalikan role user.
  Future<String> login(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return await _checkRole(cred.user!.uid);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_firebaseMessage(e));
    } on FirebaseException catch (e) {
      throw AuthException('Gagal mengakses database: ${e.message ?? e.code}');
    }
  }

  /// Daftar Owner dengan email + password.
  Future<void> registerOwner({
    required String name,
    required String businessName,
    required String email,
    required String password,
  }) async {
    UserCredential? cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': name,
        'businessName': businessName,
        'email': email,
        'role': 'owner',
        'isActive': true,
        'ownerId': cred.user!.uid, // perusahaan = uid Owner
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw AuthException(_firebaseMessage(e));
    } on FirebaseException catch (e) {
      // Data gagal tersimpan -> hapus akun Auth supaya tidak menggantung
      await cred?.user?.delete();
      throw AuthException('Gagal menyimpan data: ${e.message ?? e.code}');
    }
  }

  /// Cek dokumen user di Firestore, kembalikan role-nya.
  Future<String> _checkRole(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) {
      await logout();
      throw AuthException('Akun belum terdaftar di sistem.');
    }
    final data = doc.data()!;
    if (data['isActive'] != true) {
      await logout();
      throw AuthException('Akun Anda nonaktif. Hubungi Owner.');
    }
    CompanyService.instance.setFromUserDoc(uid, data);
    _startAccountWatch(uid);
    return data['role'] as String;
  }

  /// Kirim email berisi tautan reset password.
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      // Email yang tidak terdaftar sengaja diabaikan supaya orang lain
      // tidak bisa menebak email siapa saja yang punya akun.
      if (e.code == 'user-not-found') return;
      throw AuthException(_firebaseMessage(e));
    }
  }

  /// Ubah password akun email+password (wajib verifikasi password lama).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw AuthException('Sesi login berakhir, silakan masuk lagi.');
    }

    final hasPasswordProvider =
    user.providerData.any((p) => p.providerId == 'password');
    if (!hasPasswordProvider) {
      throw AuthException(
        'Akun ini masuk menggunakan Google dan tidak memiliki password.',
      );
    }

    try {
      final cred = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        throw AuthException('Password lama salah.');
      }
      throw AuthException(_firebaseMessage(e));
    }
  }

  // ---------- Pantau status akun ----------

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _accountSub;
  bool _forcingLogout = false;

  /// Pantau dokumen `users/{uid}`. Kalau akun dinonaktifkan Owner (atau dihapus)
  /// saat sedang dipakai, otomatis keluar dan kembali ke halaman login.
  void _startAccountWatch(String uid) {
    NotifService.requestPermission().catchError((_) {});
    startBackgroundCheck().catchError((_) {});
    _accountSub?.cancel();
    _accountSub = _db.collection('users').doc(uid).snapshots().listen(
          (snap) {
        if (_forcingLogout) return;
        final data = snap.data();
        // Abaikan snapshot kosong dari cache saat belum ada data sama sekali.
        if (!snap.exists && snap.metadata.isFromCache) return;
        if (!snap.exists || data == null || data['isActive'] != true) {
          _forceLogout('Akun Anda telah dinonaktifkan. Hubungi Owner.');
        }
      },
      onError: (e) => debugPrint('Pantau akun error: $e'),
    );
  }

  Future<void> _forceLogout(String message) async {
    if (_forcingLogout) return;
    _forcingLogout = true;
    try {
      await logout();
      appNavigatorKey.currentState
          ?.pushNamedAndRemoveUntil('/login', (_) => false);
      appMessengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      _forcingLogout = false;
    }
  }

  Future<void> logout() async {
    stopBackgroundCheck().catchError((_) {});
    _accountSub?.cancel();
    _accountSub = null;
    CompanyService.instance.clear();
    await _auth.signOut();
    if (_googleReady) await GoogleSignIn.instance.signOut();
  }

  String _firebaseMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email atau password salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Password terlalu lemah.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'account-exists-with-different-credential':
        return 'Email ini sudah terdaftar dengan metode login lain.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      default:
        return 'Autentikasi gagal (${e.code}).';
    }
  }
}
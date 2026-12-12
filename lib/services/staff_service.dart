import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/staff_data.dart';
import 'ingredient_service.dart' show ServiceException;

class StaffService {
  StaffService._();
  static final StaffService instance = StaffService._();

  final _col = FirebaseFirestore.instance.collection('users');

  /// Hanya staff milik Owner yang sedang login (ownerId == uid Owner).
  Stream<List<StaffData>> watchAll() => _col
      .where('ownerId', isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
      .where('role', whereIn: kStaffRoles.map((r) => r.key).toList())
      .snapshots()
      .map((s) => s.docs.map(StaffData.fromDoc).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  /// Instance Firebase kedua, supaya sesi Owner tidak berganti.
  Future<FirebaseApp> _creatorApp() async {
    for (final a in Firebase.apps) {
      if (a.name == 'staffCreator') return a;
    }
    return Firebase.initializeApp(
      name: 'staffCreator',
      options: Firebase.app().options,
    );
  }

  Future<void> addStaff({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final auth = FirebaseAuth.instanceFor(app: await _creatorApp());
    UserCredential? cred;
    try {
      cred = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final ownerUid = FirebaseAuth.instance.currentUser?.uid;
      var businessName = '';
      if (ownerUid != null) {
        final ownerDoc = await _col.doc(ownerUid).get();
        businessName =
            (ownerDoc.data()?['businessName'] as String? ?? '').trim();
      }
      // Ditulis dengan sesi Owner (Firestore bawaan).
      await _col.doc(cred.user!.uid).set({
        'name': name.trim(),
        'email': email.trim(),
        if (businessName.isNotEmpty) 'businessName': businessName,
        'role': role,
        'isActive': true,
        'ownerId': ownerUid, // perusahaan Owner pembuat
        'createdBy': ownerUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw ServiceException(_authMsg(e));
    } on FirebaseException catch (e) {
      try {
        await cred?.user?.delete(); // batalkan akun Auth yang sudah terbuat
      } catch (_) {}
      throw ServiceException('Gagal menyimpan akun: ${e.message ?? e.code}');
    }
  }

  Future<void> setActive(String uid, bool active) async {
    try {
      await _col.doc(uid).update({'isActive': active});
    } on FirebaseException catch (e) {
      throw ServiceException('Gagal mengubah status: ${e.message ?? e.code}');
    }
  }

  String _authMsg(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return 'Gagal membuat akun (${e.code}).';
    }
  }
}
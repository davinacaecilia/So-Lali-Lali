import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Identitas perusahaan (tenant) untuk akun yang sedang login.
///
/// - Owner: `ownerId` = uid miliknya sendiri.
/// - Staff: `ownerId` = uid Owner yang membuat akunnya.
///
/// Semua dokumen bisnis (bahan, menu, supplier, PO, request, waste, opname,
/// transaksi, receipt) menyimpan `ownerId`, dan Firestore rules hanya
/// mengizinkan akses bila `ownerId` dokumen sama dengan `ownerId` user.
class CompanyService {
  CompanyService._();
  static final CompanyService instance = CompanyService._();

  String? _id;

  /// ownerId perusahaan aktif. Kosong bila profil belum dimuat
  /// (query akan kosong / ditolak rules, lalu listener mencoba lagi).
  String get id => _id ?? '';

  bool get ready => _id != null && _id!.isNotEmpty;

  /// Dipanggil setelah dokumen `users/{uid}` dibaca saat login.
  void setFromUserDoc(String uid, Map<String, dynamic> data) {
    final fromDoc = data['ownerId'];
    if (fromDoc is String && fromDoc.isNotEmpty) {
      _id = fromDoc;
    } else {
      // Akun lama (sebelum multi-perusahaan): Owner = dirinya sendiri.
      _id = data['role'] == 'owner' ? uid : null;
    }
  }

  void set(String ownerId) => _id = ownerId;

  void clear() => _id = null;

  /// Pastikan ownerId sudah termuat (mis. saat sesi dipulihkan).
  Future<void> ensureLoaded() async {
    if (ready) return;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final doc =
    await FirebaseFirestore.instance.collection('users').doc(u.uid).get();
    setFromUserDoc(u.uid, doc.data() ?? {});
  }

  /// Filter standar: `where ownerId == perusahaan aktif`.
  Query<Map<String, dynamic>> scope(Query<Map<String, dynamic>> q) =>
      q.where('ownerId', isEqualTo: id);

  /// ID dokumen counter per perusahaan, mis. `abc123_ingredients`.
  String counterId(String name) => '${id}_$name';

  /// Id dokumen yang diberi awalan perusahaan, mis. `abc123_PO-261210-001`.
  String prefixed(String code) => '${id}_$code';

  /// Kebalikan [prefixed] (id lama tanpa awalan dikembalikan apa adanya).
  String stripPrefix(String docId) =>
      (ready && docId.startsWith('${id}_')) ? docId.substring(id.length + 1) : docId;
}
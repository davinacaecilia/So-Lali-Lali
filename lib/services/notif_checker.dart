import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notif_service.dart';

final _db = FirebaseFirestore.instance;

Future<Set<String>> _ids(Query<Map<String, dynamic>> q) async =>
    (await q.get()).docs.map((d) => d.id).toSet();

// Notif hanya untuk ID yang belum pernah diberi tahu.
// Kalau dokumen keluar dari kondisinya lalu masuk lagi, notif muncul lagi.
Future<void> _cek(SharedPreferences prefs, String key, Set<String> sekarang,
    int notifId, String title, String Function(int n) body) async {
  final lama = (prefs.getStringList(key) ?? []).toSet();
  final baru = sekarang.difference(lama);
  if (baru.isNotEmpty) {
    await NotifService.show(notifId, title, body(baru.length));
  }
  await prefs.setStringList(key, sekarang.toList());
}

Future<void> cekNotifikasi() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;

  final me = (await _db.collection('users').doc(uid).get()).data();
  if (me == null || me['isActive'] != true) return;
  final role = me['role'] as String;
  final ownerId = me['ownerId'] as String;
  final prefs = await SharedPreferences.getInstance();

  Query<Map<String, dynamic>> col(String name) =>
      _db.collection(name).where('ownerId', isEqualTo: ownerId);

  // ---------- Per role ----------
  if (role == 'owner') {
    await _cek(prefs, '$uid:req', await _ids(col('restock_requests').where('status', isEqualTo: 'diajukan')),
        1, 'Request restock baru', (n) => '$n request menunggu persetujuan');
    await _cek(prefs, '$uid:po', await _ids(col('purchase_orders').where('status', isEqualTo: 'menunggu')),
        2, 'Purchase order baru', (n) => '$n PO menunggu persetujuan');
    await _cek(prefs, '$uid:opn', await _ids(col('opnames').where('status', isEqualTo: 'menunggu')),
        3, 'Opname menunggu review', (n) => '$n opname perlu di-review');
  }

  if (role == 'purchasing') {
    await _cek(prefs, '$uid:req_ok', await _ids(col('restock_requests').where('status', isEqualTo: 'disetujui')),
        4, 'Request disetujui', (n) => '$n request siap dibuatkan PO');
    await _cek(prefs, '$uid:po_ok', await _ids(col('purchase_orders').where('status', isEqualTo: 'diproses')),
        5, 'PO disetujui', (n) => '$n PO siap diterima');
  }

  if (role == 'kitchen') {
    await _cek(
        prefs,
        '$uid:req_hasil',
        await _ids(col('restock_requests')
            .where('requestedBy', isEqualTo: uid)
            .where('status', whereIn: ['disetujui', 'ditolak'])),
        6, 'Request kamu diproses', (n) => '$n request sudah diputuskan Owner');
  }

  if (role == 'kitchen' || role == 'purchasing') {
    await _cek(prefs, '$uid:opn_draft', await _ids(col('opnames').where('status', isEqualTo: 'draft')),
        7, 'Opname mingguan', (n) => 'Ada sesi opname yang perlu diisi');
  }

  // ---------- Low stock & expiry (owner, purchasing, kitchen) ----------
  if (role != 'cashier') {
    final bahan = await col('ingredients').where('isActive', isEqualTo: true).get();
    final batas = DateTime.now().add(const Duration(days: 3));
    final low = <String>{};
    final exp = <String>{};
    for (final d in bahan.docs) {
      final m = d.data();
      final stok = (m['totalStock'] as num?) ?? 0;
      final min = (m['minStock'] as num?) ?? 0;
      if (stok <= min) low.add(d.id);
      final ne = m['nearestExpiry'];
      if (ne is Timestamp && stok > 0 && ne.toDate().isBefore(batas)) {
        exp.add(d.id);
      }
    }
    await _cek(prefs, '$uid:low', low, 8, 'Stok menipis', (n) => '$n bahan di bawah stok minimum');
    await _cek(prefs, '$uid:exp', exp, 9, 'Hampir kedaluwarsa', (n) => '$n bahan akan kedaluwarsa dalam 3 hari');
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction_data.dart';
import 'company_service.dart';

/// Pembacaan riwayat transaksi untuk Owner (read-only).
/// Data ditulis oleh Kasir lewat TransactionService, koleksi `transactions`.
class TransactionHistoryService {
  TransactionHistoryService._();
  static final TransactionHistoryService instance =
  TransactionHistoryService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('transactions');

  /// Stream transaksi diurutkan dari yang terbaru. Dibatasi supaya ringan.
  /// Butuh indeks komposit: transactions (ownerId ASC, createdAt DESC).
  Stream<List<TransactionData>> watchAll({int limit = 500}) => _col
      .where('ownerId', isEqualTo: CompanyService.instance.id)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(TransactionData.fromDoc).toList());

  /// Satu transaksi (dipakai halaman detail supaya status ikut ter-update).
  Stream<TransactionData?> watchOne(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? TransactionData.fromDoc(d) : null);
}
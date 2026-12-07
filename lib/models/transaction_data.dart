import 'package:cloud_firestore/cloud_firestore.dart';

/// Satu baris pesanan di dalam transaksi (field `items` di Firestore).
class TransactionLine {
  final String menuId;
  final String code;
  final String name;
  final int price; // harga satuan saat transaksi
  final int qty;

  const TransactionLine({
    required this.menuId,
    required this.code,
    required this.name,
    required this.price,
    required this.qty,
  });

  int get subtotal => price * qty;

  factory TransactionLine.fromMap(Map<String, dynamic> d) => TransactionLine(
        menuId: (d['menuId'] as String?) ?? '',
        code: (d['code'] as String?) ?? '',
        name: (d['name'] as String?) ?? '',
        price: (d['price'] as num? ?? 0).toInt(),
        qty: (d['qty'] as num? ?? 0).toInt(),
      );
}

/// Data transaksi dari koleksi `transactions` (dibuat oleh Kasir).
/// Owner hanya membaca.
class TransactionData {
  final String id;
  final String code; // TRX-yyMMdd-nnn
  final DateTime createdAt;
  final String cashierName;
  final String? customerName;
  final String paymentMethod;
  final String status; // TrxStatus.diproses | selesai | dibatalkan
  final String? cancelReason;
  final int total;
  final int itemCount;
  final List<TransactionLine> items;

  const TransactionData({
    required this.id,
    required this.code,
    required this.createdAt,
    required this.cashierName,
    this.customerName,
    required this.paymentMethod,
    required this.status,
    this.cancelReason,
    required this.total,
    required this.itemCount,
    required this.items,
  });

  factory TransactionData.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final lines = ((d['items'] as List?) ?? const [])
        .map((e) => TransactionLine.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    return TransactionData(
      id: doc.id,
      code: (d['code'] as String?) ?? '',
      // createdAt masih null sesaat setelah disimpan (menunggu server).
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      cashierName: (d['cashierName'] as String?) ?? '-',
      customerName: (d['customerName'] as String?)?.trim(),
      paymentMethod: (d['paymentMethod'] as String?) ?? '-',
      status: (d['status'] as String?) ?? 'diproses',
      cancelReason: d['cancelReason'] as String?,
      // Total & jumlah item dihitung dari `items` supaya selalu sama dengan
      // rincian pesanan. Field `total`/`itemCount` di dokumen hanya dipakai
      // kalau `items` kosong.
      total: lines.isNotEmpty
          ? lines.fold<int>(0, (s, i) => s + i.subtotal)
          : (d['total'] as num?)?.toInt() ?? 0,
      itemCount: lines.isNotEmpty
          ? lines.fold<int>(0, (s, i) => s + i.qty)
          : (d['itemCount'] as num?)?.toInt() ?? 0,
      items: lines,
    );
  }
}

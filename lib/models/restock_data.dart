import 'package:cloud_firestore/cloud_firestore.dart';

class RestockStatus {
  static const diajukan = 'diajukan'; // menunggu Owner
  static const disetujui = 'disetujui'; // siap dibuatkan PO
  static const ditolak = 'ditolak';
  static const diproses = 'diproses'; // PO sudah dibuat
  static const selesai = 'selesai'; // barang sudah diterima
}

class RestockLine {
  final String ingredientId, name, unit; // unit = satuan tampilan (kg, L, ...)
  final double qty;

  const RestockLine({
    required this.ingredientId,
    required this.name,
    required this.qty,
    required this.unit,
  });

  factory RestockLine.fromMap(Map<String, dynamic> m) => RestockLine(
    ingredientId: m['ingredientId'] ?? '',
    name: m['name'] ?? '',
    qty: (m['qty'] as num? ?? 0).toDouble(),
    unit: m['unit'] ?? '',
  );

  Map<String, dynamic> toMap() =>
      {'ingredientId': ingredientId, 'name': name, 'qty': qty, 'unit': unit};
}

class RestockRequest {
  final String id, code, status, requestedByName;
  final DateTime neededBy, createdAt;
  final String? rejectReason;
  final List<RestockLine> items;

  const RestockRequest({
    required this.id,
    required this.code,
    required this.status,
    required this.requestedByName,
    required this.neededBy,
    required this.createdAt,
    required this.items,
    this.rejectReason,
  });

  factory RestockRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return RestockRequest(
      id: doc.id,
      code: d['code'] ?? '',
      status: d['status'] ?? RestockStatus.diajukan,
      requestedByName: d['requestedByName'] ?? '',
      neededBy: (d['neededBy'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      rejectReason: d['rejectReason'] as String?,
      items: ((d['items'] as List?) ?? const [])
          .map((e) => RestockLine.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}
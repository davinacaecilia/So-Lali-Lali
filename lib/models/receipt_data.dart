import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/company_service.dart';

/// Satu baris item pada satu penerimaan barang.
class ReceiptLine {
  final String ingredientId;
  final String name;
  final String unit;
  final double ordered; // jumlah di PO
  final double received; // jumlah diterima pada penerimaan ini
  final DateTime expiry;
  final String note;

  const ReceiptLine({
    required this.ingredientId,
    required this.name,
    required this.unit,
    required this.ordered,
    required this.received,
    required this.expiry,
    this.note = '',
  });

  Map<String, dynamic> toMap() => {
    'ingredientId': ingredientId,
    'name': name,
    'unit': unit,
    'ordered': ordered,
    'received': received,
    'expiryDate': Timestamp.fromDate(expiry),
    'note': note,
  };

  factory ReceiptLine.fromMap(Map e) => ReceiptLine(
    ingredientId: (e['ingredientId'] ?? '') as String,
    name: (e['name'] ?? '') as String,
    unit: (e['unit'] ?? '') as String,
    ordered: ((e['ordered'] as num?) ?? 0).toDouble(),
    received: ((e['received'] as num?) ?? 0).toDouble(),
    expiry: (e['expiryDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
    note: (e['note'] ?? '') as String,
  );
}

/// Dokumen purchase_orders/{poCode}/receipts/{id}.
class PoReceipt {
  final String id;
  final String poCode;
  final int number;
  final List<ReceiptLine> items;
  final String photoUrl;
  final String createdByName;
  final DateTime createdAt;

  const PoReceipt({
    required this.id,
    required this.poCode,
    required this.number,
    required this.items,
    required this.photoUrl,
    required this.createdByName,
    required this.createdAt,
  });

  factory PoReceipt.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return PoReceipt(
      id: doc.id,
      poCode: CompanyService.instance
          .stripPrefix(doc.reference.parent.parent?.id ?? ''),
      number: ((d['number'] as num?) ?? 1).toInt(),
      items: [
        for (final e in (d['items'] as List? ?? const []))
          if (e is Map) ReceiptLine.fromMap(e),
      ],
      photoUrl: (d['photoUrl'] ?? '') as String,
      createdByName: (d['createdByName'] ?? '') as String,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
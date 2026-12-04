import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/ingredient_options.dart';

class WasteItem {
  final String id;
  final String ingredientId;
  final String ingredientName;
  final String categoryKey;
  final String unitKey;
  final String batchId;
  final int batchNumber;
  final String batchLabel;
  final int quantity; // satuan dasar
  final String reason; // Rusak | Tumpah | Expired
  final String? photoUrl;
  final String? createdBy;
  final String createdByName;
  final DateTime createdAt;

  const WasteItem({
    required this.id,
    required this.ingredientId,
    required this.ingredientName,
    required this.categoryKey,
    required this.unitKey,
    required this.batchId,
    required this.batchNumber,
    required this.batchLabel,
    required this.quantity,
    required this.reason,
    this.photoUrl,
    this.createdBy,
    this.createdByName = 'Sistem',
    required this.createdAt,
  });

  UnitOption get unit => unitByKey(unitKey);
  CategoryOption get category => categoryByKey(categoryKey);

  /// Jumlah dalam satuan tampil (mis. kg / L / pcs).
  double get displayQuantity => quantity / unit.factor;

  String get formattedQuantity {
    final v = displayQuantity;
    final numStr = v == v.roundToDouble()
        ? v.round().toString()
        : v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
    return '$numStr ${unit.label}';
  }

  factory WasteItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final batchNum = (d['batchNumber'] as num? ?? 0).toInt();
    return WasteItem(
      id: doc.id,
      ingredientId: (d['ingredientId'] as String?) ?? '',
      ingredientName: (d['ingredientName'] as String?) ?? '',
      categoryKey: (d['categoryKey'] as String?) ?? 'lainnya',
      unitKey: (d['unitKey'] as String?) ?? 'pcs',
      batchId: (d['batchId'] as String?) ?? '',
      batchNumber: batchNum,
      batchLabel: (d['batchLabel'] as String?) ??
          'Batch ${batchNum.toString().padLeft(2, '0')}',
      quantity: (d['quantity'] as num? ?? 0).toInt(),
      reason: (d['reason'] as String?) ?? 'Rusak',
      photoUrl: d['photoUrl'] as String?,
      createdBy: d['createdBy'] as String?,
      createdByName: (d['createdByName'] as String?) ?? 'Sistem',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../constants/ingredient_options.dart';

enum OpnameStatus {
  draft,
  menunggu,
  selesai,
  ditolak;

  static OpnameStatus fromString(String? value) {
    switch (value) {
      case 'menunggu':
        return OpnameStatus.menunggu;
      case 'selesai':
        return OpnameStatus.selesai;
      case 'ditolak':
        return OpnameStatus.ditolak;
      case 'draft':
      default:
        return OpnameStatus.draft;
    }
  }
}

class OpnameLineItem {
  final String ingredientId;
  final String code;
  final String name;
  final String categoryKey;
  final String unitKey;
  final int systemStock; // satuan dasar (g / ml / pcs)
  final int? physicalStock; // null = belum diisi, dalam satuan dasar

  const OpnameLineItem({
    required this.ingredientId,
    required this.code,
    required this.name,
    required this.categoryKey,
    required this.unitKey,
    required this.systemStock,
    this.physicalStock,
  });

  UnitOption get unit => unitByKey(unitKey);
  CategoryOption get category => categoryByKey(categoryKey);

  bool get isCounted => physicalStock != null;

  /// Selisih dalam satuan dasar (positif = berlebih, negatif = kurang).
  int get diff => (physicalStock ?? systemStock) - systemStock;

  double get displaySystem => systemStock / unit.factor;
  double? get displayPhysical =>
      physicalStock == null ? null : physicalStock! / unit.factor;
  double get displayDiff => diff / unit.factor;

  String formatValue(int baseQty, {bool withSign = false}) {
    final val = baseQty / unit.factor;
    final formatted = val == val.roundToDouble()
        ? val.round().toString()
        : val.toStringAsFixed(6).replaceFirst(RegExp(r'\.?0+$'), '');
    final prefix = withSign && baseQty > 0 ? '+' : '';
    return '$prefix$formatted';
  }

  String formatQty(int baseQty, {bool withSign = false}) =>
      '${formatValue(baseQty, withSign: withSign)} ${unit.label}';

  Map<String, dynamic> toMap() => {
        'ingredientId': ingredientId,
        'code': code,
        'name': name,
        'categoryKey': categoryKey,
        'unitKey': unitKey,
        'systemStock': systemStock,
        'physicalStock': physicalStock,
      };

  factory OpnameLineItem.fromMap(Map<String, dynamic> d) => OpnameLineItem(
        ingredientId: (d['ingredientId'] as String?) ?? '',
        code: (d['code'] as String?) ?? '',
        name: (d['name'] as String?) ?? '',
        categoryKey: (d['categoryKey'] as String?) ?? 'lainnya',
        unitKey: (d['unitKey'] as String?) ?? 'pcs',
        systemStock: (d['systemStock'] as num? ?? 0).toInt(),
        physicalStock: (d['physicalStock'] as num?)?.toInt(),
      );

  OpnameLineItem copyWith({int? physicalStock, bool clearPhysical = false}) =>
      OpnameLineItem(
        ingredientId: ingredientId,
        code: code,
        name: name,
        categoryKey: categoryKey,
        unitKey: unitKey,
        systemStock: systemStock,
        physicalStock:
            clearPhysical ? null : (physicalStock ?? this.physicalStock),
      );
}

class OpnameSession {
  final String id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;
  final OpnameStatus status;
  final List<OpnameLineItem> items;
  final String? createdBy;
  final String createdByName;
  final DateTime createdAt;
  final String? submittedByName;
  final DateTime? submittedAt;
  final String? reviewedByName;
  final DateTime? reviewedAt;
  final String? note;
  final String? photoUrl;

  const OpnameSession({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.items,
    this.createdBy,
    this.createdByName = 'Purchasing',
    required this.createdAt,
    this.submittedByName,
    this.submittedAt,
    this.reviewedByName,
    this.reviewedAt,
    this.note,
    this.photoUrl,
  });

  String get recorderName =>
      (submittedByName != null && submittedByName!.trim().isNotEmpty)
          ? submittedByName!
          : createdByName;

  int get totalCount => items.length;
  int get countedCount => items.where((e) => e.isCounted).length;
  int get sesuaiCount =>
      items.where((e) => e.isCounted && e.diff == 0).length;
  int get selisihCount =>
      items.where((e) => e.isCounted && e.diff != 0).length;

  static const _hariIndo = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _bulanSingkat = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String get dateRangeLabel {
    final s = '${startDate.day} ${_bulanSingkat[startDate.month - 1]}';
    final e = '${endDate.day} ${_bulanSingkat[endDate.month - 1]}';
    return '$s - $e';
  }

  String get submittedTimeLabel {
    final dt = submittedAt;
    if (dt == null) return '';
    final hari = _hariIndo[dt.weekday - 1];
    final tgl = '${dt.day} ${_bulanSingkat[dt.month - 1]}';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hari, $tgl · $hh:$mm WIB';
  }

  String? get statusNote {
    switch (status) {
      case OpnameStatus.draft:
        return note != null && note!.isNotEmpty
            ? 'Ditolak Owner: $note'
            : null;
      case OpnameStatus.menunggu:
        return 'Menunggu persetujuan Owner';
      case OpnameStatus.selesai:
        return 'Disetujui Owner';
      case OpnameStatus.ditolak:
        return note != null && note!.isNotEmpty
            ? 'Ditolak Owner: $note'
            : 'Ditolak Owner';
    }
  }

  factory OpnameSession.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final rawItems = (d['items'] as List?) ?? const [];
    return OpnameSession(
      id: doc.id,
      title: (d['title'] as String?) ?? 'Opname Mingguan',
      startDate: (d['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (d['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: OpnameStatus.fromString(d['status'] as String?),
      items: rawItems
          .whereType<Map>()
          .map((e) => OpnameLineItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      createdBy: d['createdBy'] as String?,
      createdByName: (d['createdByName'] as String?) ?? 'Purchasing',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      submittedByName: d['submittedByName'] as String?,
      submittedAt: (d['submittedAt'] as Timestamp?)?.toDate(),
      reviewedByName: d['reviewedByName'] as String?,
      reviewedAt: (d['reviewedAt'] as Timestamp?)?.toDate(),
      note: d['note'] as String?,
      photoUrl: d['photoUrl'] as String?,
    );
  }
}

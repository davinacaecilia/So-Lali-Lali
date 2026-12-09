/// Status PO (dipakai purchase_page, detail_po, review_po).
enum PoStatus { draft, menunggu, diproses, ditolak, diterima }

/// Satu baris item di PO.
class PoLine {
  final String ingredientId;
  final String name;
  final String unit;
  final double qty;
  final int price;
  const PoLine(this.name, this.unit, this.qty, this.price, {this.ingredientId = ''});
  int get subtotal => (qty * price).round();
}

/// Isi satu PO yang akan dibuat (satu supplier = satu PO).
class PoDraft {
  final String supplierId;
  final String supplierName;
  final List<PoLine> items;
  const PoDraft({required this.supplierId, required this.supplierName, required this.items});
  int get total => items.fold(0, (s, e) => s + e.subtotal);
}

/// Supplier aktif dari koleksi `suppliers`.
class PoSupplier {
  final String id;
  final String code;
  final String name;
  const PoSupplier({required this.id, required this.code, required this.name});
}

class PurchaseOrder {
  final String code;
  final String supplierId;
  final String supplier;
  final PoStatus status;
  final DateTime createdAt;
  final String requestedBy;
  final String? requestCode; // request restock asal (kalau ada)
  final String? rejectReason;
  final DateTime? decidedAt;
  final DateTime? receivedAt;
  final List<PoLine> items;

  const PurchaseOrder({
    required this.code,
    required this.supplier,
    required this.status,
    required this.createdAt,
    required this.requestedBy,
    required this.items,
    this.supplierId = '',
    this.requestCode,
    this.rejectReason,
    this.decidedAt,
    this.receivedAt,
  });

  int get total => items.fold(0, (s, e) => s + e.subtotal);
  String get summary => '${items.length} item · ${_rupiah(total)}';
}

String _rupiah(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp $b';
}

const _bln = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// 29 Nov 2026, 19:41
String poWaktu(DateTime d) =>
    '${d.day} ${_bln[d.month - 1]} ${d.year}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
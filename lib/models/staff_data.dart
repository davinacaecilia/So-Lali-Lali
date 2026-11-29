import 'package:cloud_firestore/cloud_firestore.dart';

class StaffRole {
  final String key;
  final String label;
  const StaffRole(this.key, this.label);
}

const kStaffRoles = [
  StaffRole('purchasing', 'Purchasing'),
  StaffRole('kitchen', 'Kitchen Staff'),
  StaffRole('cashier', 'Staff Kasir'),
];

class StaffData {
  final String uid, name, email, role;
  final bool isActive;
  final DateTime createdAt;

  const StaffData(this.uid, this.name, this.email, this.role, this.isActive, this.createdAt);

  factory StaffData.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return StaffData(
      doc.id,
      d['name'] ?? '',
      d['email'] ?? '',
      d['role'] ?? '',
      d['isActive'] ?? true,
      (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
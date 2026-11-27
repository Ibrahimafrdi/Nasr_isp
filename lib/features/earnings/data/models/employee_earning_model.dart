import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/features/earnings/domain/entities/employee_earning_entity.dart';

class EmployeeEarningModel extends EmployeeEarningEntity {
  const EmployeeEarningModel({
    required super.id,
    required super.employeeId,
    required super.installationId,
    required super.customerId,
    required super.customerName,
    required super.amount,
    required super.month,
    required super.status,
    required super.createdAt,
  });

  factory EmployeeEarningModel.fromMap(Map<String, dynamic> map, String docId) {
    return EmployeeEarningModel(
      id: docId,
      employeeId: map['employeeId'] as String? ?? '',
      installationId: map['installationId'] as String? ?? docId,
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      month: map['month'] as String? ?? '',
      status: EarningStatus.fromString(map['status'] as String?),
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'employeeId': employeeId,
      'installationId': installationId,
      'customerId': customerId,
      'customerName': customerName,
      'amount': amount,
      'month': month,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory EmployeeEarningModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return EmployeeEarningModel.fromMap(data, doc.id);
  }

  EmployeeEarningModel copyWith({
    String? id,
    String? employeeId,
    String? installationId,
    String? customerId,
    String? customerName,
    double? amount,
    String? month,
    EarningStatus? status,
    DateTime? createdAt,
  }) {
    return EmployeeEarningModel(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      installationId: installationId ?? this.installationId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

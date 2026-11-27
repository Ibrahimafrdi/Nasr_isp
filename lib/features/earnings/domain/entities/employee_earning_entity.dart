import 'package:nasr_isp/core/constants/app_constants.dart';

class EmployeeEarningEntity {
  final String id;
  final String employeeId;
  final String installationId;
  final String customerId;
  final String customerName;
  final double amount;
  final String month; // 'yyyy-MM'
  final EarningStatus status;
  final DateTime createdAt;

  const EmployeeEarningEntity({
    required this.id,
    required this.employeeId,
    required this.installationId,
    required this.customerId,
    required this.customerName,
    required this.amount,
    required this.month,
    required this.status,
    required this.createdAt,
  });

  bool get isEarned => status == EarningStatus.earned;
  bool get isReversed => status == EarningStatus.reversed;
}

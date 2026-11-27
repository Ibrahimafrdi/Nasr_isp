import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nasr_isp/features/earnings/data/models/employee_earning_model.dart';

abstract class EarningRemoteDataSource {
  Future<List<EmployeeEarningModel>> getEarningsByEmployeeMonth(
    String employeeId,
    String month,
  );
  Future<List<EmployeeEarningModel>> getEarningsByMonth(String month);
  Future<double> getEmployeeBaseSalary(String employeeId);
}

class EarningRemoteDataSourceImpl implements EarningRemoteDataSource {
  final FirebaseFirestore _firestore;

  EarningRemoteDataSourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _earningsCol =>
      _firestore.collection('employee_earnings');

  CollectionReference get _payrollCol =>
      _firestore.collection('employee_payroll');

  @override
  Future<List<EmployeeEarningModel>> getEarningsByEmployeeMonth(
    String employeeId,
    String month,
  ) async {
    final snapshot = await _earningsCol
        .where('employeeId', isEqualTo: employeeId)
        .where('month', isEqualTo: month)
        .get();
    final list = snapshot.docs
        .map((doc) => EmployeeEarningModel.fromFirestore(doc))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<EmployeeEarningModel>> getEarningsByMonth(String month) async {
    final snapshot = await _earningsCol
        .where('month', isEqualTo: month)
        .get();
    final list = snapshot.docs
        .map((doc) => EmployeeEarningModel.fromFirestore(doc))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<double> getEmployeeBaseSalary(String employeeId) async {
    final doc = await _payrollCol.doc(employeeId).get();
    if (!doc.exists) return 0.0;
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return (data['salary'] as num?)?.toDouble() ?? 0.0;
  }
}

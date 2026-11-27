import 'package:nasr_isp/features/earnings/domain/entities/employee_earning_entity.dart';

abstract class EarningRepository {
  Future<List<EmployeeEarningEntity>> getEarningsByEmployeeMonth(
    String employeeId,
    String month,
  );
  Future<List<EmployeeEarningEntity>> getEarningsByMonth(String month);
  Future<double> getEmployeeBaseSalary(String employeeId);
}

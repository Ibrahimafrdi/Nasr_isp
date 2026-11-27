import 'package:nasr_isp/features/earnings/domain/repositories/earning_repository.dart';

class GetEmployeeBaseSalary {
  final EarningRepository repository;

  GetEmployeeBaseSalary(this.repository);

  Future<double> call(String employeeId) {
    return repository.getEmployeeBaseSalary(employeeId);
  }
}

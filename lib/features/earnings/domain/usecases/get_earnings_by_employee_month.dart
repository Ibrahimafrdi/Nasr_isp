import 'package:nasr_isp/features/earnings/domain/entities/employee_earning_entity.dart';
import 'package:nasr_isp/features/earnings/domain/repositories/earning_repository.dart';

class GetEarningsByEmployeeMonth {
  final EarningRepository repository;

  GetEarningsByEmployeeMonth(this.repository);

  Future<List<EmployeeEarningEntity>> call(
    String employeeId,
    String month,
  ) {
    return repository.getEarningsByEmployeeMonth(employeeId, month);
  }
}

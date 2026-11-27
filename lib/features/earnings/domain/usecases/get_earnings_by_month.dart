import 'package:nasr_isp/features/earnings/domain/entities/employee_earning_entity.dart';
import 'package:nasr_isp/features/earnings/domain/repositories/earning_repository.dart';

class GetEarningsByMonth {
  final EarningRepository repository;

  GetEarningsByMonth(this.repository);

  Future<List<EmployeeEarningEntity>> call(String month) {
    return repository.getEarningsByMonth(month);
  }
}

import 'package:nasr_isp/features/earnings/data/datasources/earning_remote_data_source.dart';
import 'package:nasr_isp/features/earnings/domain/entities/employee_earning_entity.dart';
import 'package:nasr_isp/features/earnings/domain/repositories/earning_repository.dart';

class EarningRepositoryImpl implements EarningRepository {
  final EarningRemoteDataSource remoteDataSource;

  EarningRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<EmployeeEarningEntity>> getEarningsByEmployeeMonth(
    String employeeId,
    String month,
  ) {
    return remoteDataSource.getEarningsByEmployeeMonth(employeeId, month);
  }

  @override
  Future<List<EmployeeEarningEntity>> getEarningsByMonth(String month) {
    return remoteDataSource.getEarningsByMonth(month);
  }

  @override
  Future<double> getEmployeeBaseSalary(String employeeId) {
    return remoteDataSource.getEmployeeBaseSalary(employeeId);
  }
}

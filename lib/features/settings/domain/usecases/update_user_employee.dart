import 'package:nasr_isp/features/settings/domain/repositories/user_management_repository.dart';

class UpdateUserEmployee {
  final UserManagementRepository repository;

  UpdateUserEmployee(this.repository);

  Future<void> call({required String uid, required String? employeeId}) async {
    return repository.updateUserEmployee(uid, employeeId);
  }
}

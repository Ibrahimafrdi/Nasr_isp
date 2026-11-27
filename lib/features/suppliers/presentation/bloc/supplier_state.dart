import 'package:equatable/equatable.dart';
import 'package:nasr_isp/features/suppliers/domain/entities/supplier_detail_entity.dart';
import 'package:nasr_isp/features/suppliers/domain/entities/supplier_entity.dart';

/// Every state carries the last known supplier list and the last loaded
/// supplier detail, so opening a detail page can never wipe the list
/// (and vice versa).
abstract class SupplierState extends Equatable {
  final List<SupplierEntity> suppliers;
  final SupplierDetailEntity? detail;

  const SupplierState({this.suppliers = const [], this.detail});

  @override
  List<Object?> get props => [suppliers, detail];
}

class SupplierInitial extends SupplierState {
  const SupplierInitial({super.suppliers, super.detail});
}

class SupplierLoading extends SupplierState {
  const SupplierLoading({super.suppliers, super.detail});
}

class SuppliersLoaded extends SupplierState {
  const SuppliersLoaded(List<SupplierEntity> suppliers, {super.detail})
    : super(suppliers: suppliers);
}

class SupplierDetailLoaded extends SupplierState {
  const SupplierDetailLoaded(SupplierDetailEntity detail, {super.suppliers})
    : super(detail: detail);

  /// Non-null here, since this state always has a detail.
  @override
  SupplierDetailEntity get detail => super.detail!;
}

class SupplierActionSuccess extends SupplierState {
  final String message;
  final String? createdSupplierId;

  const SupplierActionSuccess(
    this.message, {
    this.createdSupplierId,
    super.suppliers,
    super.detail,
  });

  @override
  List<Object?> get props => [message, createdSupplierId, suppliers, detail];
}

class SupplierError extends SupplierState {
  final String message;

  const SupplierError(this.message, {super.suppliers, super.detail});

  @override
  List<Object?> get props => [message, suppliers, detail];
}

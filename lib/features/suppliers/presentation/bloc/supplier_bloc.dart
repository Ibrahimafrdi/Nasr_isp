import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nasr_isp/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/add_supplier.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/add_supplier_payment.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/cancel_purchase.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/deactivate_supplier.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/get_supplier_detail.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/get_suppliers.dart';
import 'package:nasr_isp/features/suppliers/domain/usecases/update_supplier.dart';
import 'package:nasr_isp/features/suppliers/presentation/bloc/supplier_event.dart';
import 'package:nasr_isp/features/suppliers/presentation/bloc/supplier_state.dart';

class SupplierBloc extends Bloc<SupplierEvent, SupplierState> {
  final AddSupplier addSupplier;
  final UpdateSupplier updateSupplier;
  final DeactivateSupplier deactivateSupplier;
  final GetSuppliers getSuppliers;
  final GetSupplierDetail getSupplierDetail;
  final AddSupplierPayment addSupplierPayment;
  final CancelPurchase cancelPurchase;

  SupplierBloc({
    required this.addSupplier,
    required this.updateSupplier,
    required this.deactivateSupplier,
    required this.getSuppliers,
    required this.getSupplierDetail,
    required this.addSupplierPayment,
    required this.cancelPurchase,
  }) : super(const SupplierInitial()) {
    on<LoadSuppliersEvent>(_onLoadSuppliers);
    on<LoadSupplierDetailEvent>(_onLoadSupplierDetail);
    on<AddSupplierEvent>(_onAddSupplier);
    on<UpdateSupplierEvent>(_onUpdateSupplier);
    on<DeactivateSupplierEvent>(_onDeactivateSupplier);
    on<AddSupplierPaymentEvent>(_onAddSupplierPayment);
    on<CancelPurchaseEvent>(_onCancelPurchase);
  }

  // ── Helpers ────────────────────────────────────────────────────────────
  // Always read `state` at emit time (not before an await) so a handler
  // never overwrites data that another handler loaded in the meantime.

  SupplierLoading _loading() =>
      SupplierLoading(suppliers: state.suppliers, detail: state.detail);

  SupplierError _error(Object e) => SupplierError(
    e.toString(),
    suppliers: state.suppliers,
    detail: state.detail,
  );

  /// Replaces one supplier inside the cached list (no extra Firestore read).
  List<SupplierEntity> _withUpdated(
    List<SupplierEntity> list,
    SupplierEntity updated,
  ) => list.map((s) => s.id == updated.id ? updated : s).toList();

  Future<void> _reloadDetail(
    String supplierId,
    Emitter<SupplierState> emit,
  ) async {
    final detail = await getSupplierDetail(supplierId);
    emit(
      SupplierDetailLoaded(
        detail,
        suppliers: _withUpdated(state.suppliers, detail.supplier),
      ),
    );
  }

  // ── Handlers ───────────────────────────────────────────────────────────

  Future<void> _onLoadSuppliers(
    LoadSuppliersEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      final list = await getSuppliers(activeOnly: event.activeOnly);
      emit(SuppliersLoaded(list, detail: state.detail));
    } catch (e) {
      emit(_error(e));
    }
  }

  Future<void> _onLoadSupplierDetail(
    LoadSupplierDetailEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      await _reloadDetail(event.supplierId, emit);
    } catch (e) {
      emit(_error(e));
    }
  }

  Future<void> _onAddSupplier(
    AddSupplierEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      final newId = await addSupplier(event.supplier);
      emit(
        SupplierActionSuccess(
          'Supplier added successfully',
          createdSupplierId: newId,
          suppliers: state.suppliers,
          detail: state.detail,
        ),
      );
      final list = await getSuppliers();
      emit(SuppliersLoaded(list, detail: state.detail));
    } catch (e) {
      emit(_error(e));
    }
  }

  Future<void> _onUpdateSupplier(
    UpdateSupplierEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      await updateSupplier(event.supplier);
      emit(
        SupplierActionSuccess(
          'Supplier updated successfully',
          suppliers: state.suppliers,
          detail: state.detail,
        ),
      );
      await _reloadDetail(event.supplier.id, emit);
    } catch (e) {
      emit(_error(e));
    }
  }

  Future<void> _onDeactivateSupplier(
    DeactivateSupplierEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      await deactivateSupplier(event.supplierId);
      emit(
        SupplierActionSuccess(
          'Supplier deactivated successfully',
          suppliers: state.suppliers,
          detail: state.detail,
        ),
      );
      final list = await getSuppliers();
      // Reload the detail too, so the detail page shows "Inactive"
      // instead of "Failed to load supplier details".
      final detail = await getSupplierDetail(event.supplierId);
      emit(SuppliersLoaded(list, detail: detail));
    } catch (e) {
      emit(_error(e));
    }
  }

  Future<void> _onAddSupplierPayment(
    AddSupplierPaymentEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      await addSupplierPayment(
        supplierId: event.supplierId,
        purchaseId: event.purchaseId,
        amount: event.amount,
        method: event.method,
        date: event.date,
        notes: event.notes,
      );
      emit(
        SupplierActionSuccess(
          'Payment recorded successfully',
          suppliers: state.suppliers,
          detail: state.detail,
        ),
      );
      await _reloadDetail(event.supplierId, emit);
    } catch (e) {
      emit(_error(e));
    }
  }

  Future<void> _onCancelPurchase(
    CancelPurchaseEvent event,
    Emitter<SupplierState> emit,
  ) async {
    emit(_loading());
    try {
      await cancelPurchase(event.purchaseId, performedBy: event.performedBy);
      emit(
        SupplierActionSuccess(
          'Purchase cancelled successfully',
          suppliers: state.suppliers,
          detail: state.detail,
        ),
      );
      await _reloadDetail(event.supplierId, emit);
    } catch (e) {
      emit(_error(e));
    }
  }
}

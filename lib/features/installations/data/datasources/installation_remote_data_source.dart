import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/core/finance/billing_cycle.dart';
import 'package:nasr_isp/features/installations/data/models/installation_model.dart';

abstract class InstallationRemoteDataSource {
  Future<void> addInstallation(InstallationModel installation);
  Future<List<InstallationModel>> getInstallations({
    String? status,
    String? connectionType,
    String? employeeId,
    String? searchQuery,
  });
  Future<List<InstallationModel>> getInstallationsByCustomer(String customerId);
  Future<void> updateInstallation(InstallationModel installation);
  Future<void> deleteInstallation(String id);
}

class InstallationRemoteDataSourceImpl implements InstallationRemoteDataSource {
  final FirebaseFirestore _firestore;

  InstallationRemoteDataSourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _col => _firestore.collection('installations');
  CollectionReference get _earningsCol =>
      _firestore.collection('employee_earnings');

  // ---------------------------------------------------------------------------
  // _syncEarning — called inside a Firestore transaction.
  // Rule: ALL reads must precede ALL writes (Firestore transaction constraint).
  //
  // isCompleted == true  → upsert earning with status 'earned'
  // isCompleted == false → if doc already exists, set status 'reversed'
  // ---------------------------------------------------------------------------
  Future<void> _syncEarning(
    Transaction transaction,
    InstallationModel installation, {
    required bool isCompleted,
  }) async {
    final laborCost = installation.laborCost ?? 0.0;
    final employeeId = installation.assignedEmployeeId;

    // If completing with no cost or no employee, nothing to record.
    if (isCompleted && (laborCost <= 0 || employeeId == null)) return;

    final earningRef = _earningsCol.doc(installation.id);
    // READ first (transaction rule)
    final earningSnap = await transaction.get(earningRef);

    if (isCompleted) {
      final completedAt = installation.completedAt ?? DateTime.now();
      final month = BillingCycle.monthKey(completedAt);
      transaction.set(earningRef, {
        'employeeId': employeeId,
        'installationId': installation.id,
        'customerId': installation.customerId,
        'customerName': installation.customerName,
        'amount': laborCost,
        'month': month,
        'status': EarningStatus.earned.name,
        'createdAt': earningSnap.exists
            ? earningSnap.get('createdAt')
            : FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: false));
    } else {
      // Reversing — only write if doc exists
      if (earningSnap.exists) {
        transaction.update(earningRef, {
          'status': EarningStatus.reversed.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
  }

  // Syncs the customer's status/installationCost and decrements inventory
  // stock (with stockOut movement docs) for a job transitioning to
  // Completed. All transaction reads (customer doc + every inventory item
  // doc) are gathered up front and validated before any writes are issued —
  // Firestore transactions require every read to precede every write, so
  // reads and writes must never be interleaved in the loop below.
  Future<void> _syncCustomerAndInventoryForCompletion(
    Transaction transaction,
    InstallationModel installation,
  ) async {
    // ---- Reads ----
    final customerDocRef = _firestore.collection('customers').doc(installation.customerId);
    final customerDoc = await transaction.get(customerDocRef);

    final items = installation.itemsUsed ?? const [];
    final itemDocRefs = <DocumentReference>[];
    final itemSnapshots = <DocumentSnapshot>[];
    for (final item in items) {
      final itemDocRef = _firestore.collection('inventory').doc(item.inventoryItemId);
      itemDocRefs.add(itemDocRef);
      itemSnapshots.add(await transaction.get(itemDocRef));
    }

    for (var i = 0; i < items.length; i++) {
      if (!itemSnapshots[i].exists) {
        throw Exception('Inventory item ${items[i].itemName} does not exist.');
      }
      final itemData = itemSnapshots[i].data() as Map<String, dynamic>? ?? {};
      final quantityInStock = (itemData['quantityInStock'] as num?)?.toInt() ?? 0;
      if (quantityInStock < items[i].quantity) {
        throw Exception(
          'Insufficient stock for ${items[i].itemName}. Available: $quantityInStock, Required: ${items[i].quantity}',
        );
      }
    }

    // ---- Writes (only after every read above has completed) ----
    if (customerDoc.exists) {
      final customerData = customerDoc.data() ?? {};
      // We deliberately do NOT mirror installationCost onto the customer doc.
      // CustomerModel neither reads nor writes that key, nothing renders it,
      // and the old first-write-wins guard made it wrong the moment a
      // customer had a second installation. Per-job billing is read from the
      // installations collection instead (see customer_details_page).
      final currentStatus = customerData['status'] as String? ?? '';
      if (currentStatus != 'active') {
        transaction.update(customerDocRef, {'status': 'active'});
      }
    }

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final itemDocRef = itemDocRefs[i];
      final itemData = itemSnapshots[i].data() as Map<String, dynamic>? ?? {};
      final quantityInStock = (itemData['quantityInStock'] as num?)?.toInt() ?? 0;
      final newQty = quantityInStock - item.quantity;

      final movementDocRef = itemDocRef.collection('movements').doc();
      transaction.set(movementDocRef, {
        'itemId': item.inventoryItemId,
        'type': StockMovementType.stockOut.name,
        'quantity': item.quantity,
        'reason': 'Used in Installation for ${installation.customerName} (ID: ${installation.id})',
        'date': FieldValue.serverTimestamp(),
        'performedBy': installation.assignedEmployeeName ?? 'System',
      });

      transaction.update(itemDocRef, {
        'quantityInStock': newQty,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Future<void> addInstallation(InstallationModel installation) async {
    final docRef = _col.doc(installation.id.isEmpty ? null : installation.id);
    final effectiveInstallation = installation.id.isEmpty
        ? installation.copyWith(id: docRef.id)
        : installation;

    // Check if status is completed on creation
    if (effectiveInstallation.status == InstallationStatus.completed) {
      await _firestore.runTransaction((transaction) async {
        await _syncCustomerAndInventoryForCompletion(transaction, effectiveInstallation);
        await _syncEarning(transaction, effectiveInstallation, isCompleted: true);

        // Save installation
        final data = effectiveInstallation.toMap();
        data['createdAt'] = FieldValue.serverTimestamp();
        data['completedAt'] = FieldValue.serverTimestamp();
        transaction.set(docRef, data);
      });
    } else {
      final data = effectiveInstallation.toMap();
      data['createdAt'] = FieldValue.serverTimestamp();
      await docRef.set(data);
    }
  }

  @override
  Future<List<InstallationModel>> getInstallations({
    String? status,
    String? connectionType,
    String? employeeId,
    String? searchQuery,
  }) async {
    Query query = _col;

    if (status != null && status.isNotEmpty) {
      query = query.where('status', isEqualTo: status);
    }
    if (connectionType != null && connectionType.isNotEmpty) {
      query = query.where('connectionType', isEqualTo: connectionType);
    }
    if (employeeId != null && employeeId.isNotEmpty) {
      query = query.where('assignedEmployeeId', isEqualTo: employeeId);
    }

    final snapshot = await query.get();
    List<InstallationModel> list = snapshot.docs.map((doc) => InstallationModel.fromFirestore(doc)).toList();

    // Sort in-memory by createdAt descending
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Filter in-memory by customer name, customer ID, or customer userId
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final queryLower = searchQuery.toLowerCase().trim();
      Set<String> matchingCustomerIds = {};
      try {
        final custSnap = await _firestore.collection('customers').get();
        matchingCustomerIds = custSnap.docs
            .where((doc) {
              final d = doc.data();
              final uid = (d['userId'] ?? d['user_id'] ?? d['username'])
                      ?.toString()
                      .toLowerCase() ??
                  '';
              final name = (d['name'] ?? '').toString().toLowerCase();
              final phone = (d['phone'] ?? '').toString().toLowerCase();
              return uid.contains(queryLower) ||
                  name.contains(queryLower) ||
                  phone.contains(queryLower);
            })
            .map((doc) => doc.id)
            .toSet();
      } catch (_) {}

      list = list.where((inst) {
        return inst.customerName.toLowerCase().contains(queryLower) ||
            inst.customerId.toLowerCase().contains(queryLower) ||
            matchingCustomerIds.contains(inst.customerId);
      }).toList();
    }

    return list;
  }

  @override
  Future<List<InstallationModel>> getInstallationsByCustomer(String customerId) async {
    final snapshot = await _col
        .where('customerId', isEqualTo: customerId)
        .get();
    
    final list = snapshot.docs.map((doc) => InstallationModel.fromFirestore(doc)).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> updateInstallation(InstallationModel installation) async {
    final docRef = _col.doc(installation.id);
    final currentDoc = await docRef.get();
    if (!currentDoc.exists) {
      throw Exception('Installation with ID ${installation.id} does not exist.');
    }

    final currentData = currentDoc.data() as Map<String, dynamic>? ?? {};
    final currentStatusStr = currentData['status'] as String? ?? 'pending';

    final isTransitioningToCompleted = currentStatusStr != 'completed' &&
        installation.status == InstallationStatus.completed;

    if (isTransitioningToCompleted) {
      await _firestore.runTransaction((transaction) async {
        await _syncCustomerAndInventoryForCompletion(transaction, installation);
        await _syncEarning(transaction, installation, isCompleted: true);

        // Update installation doc
        final data = installation.toMap();
        data.remove('createdAt'); // keep original createdAt
        data['completedAt'] = FieldValue.serverTimestamp();
        transaction.update(docRef, data);
      });
    } else {
      // Already completed: re-sync earning if laborCost or assignedEmployeeId
      // may have changed, or if moving OUT of completed (reversing).
      final isStillCompleted =
          installation.status == InstallationStatus.completed;
      final wasCompleted = currentStatusStr == 'completed';

      if (isStillCompleted || wasCompleted) {
        await _firestore.runTransaction((transaction) async {
          // All reads before writes — earningRef read is inside _syncEarning
          await _syncEarning(
            transaction,
            installation,
            isCompleted: isStillCompleted,
          );
          // Write installation doc inside the same transaction
          final data = installation.toMap();
          data.remove('createdAt');
          if (isStillCompleted) {
            data['completedAt'] =
                currentData['completedAt'] ?? FieldValue.serverTimestamp();
          } else {
            data['completedAt'] = null;
          }
          transaction.update(docRef, data);
        });
      } else {
        final data = installation.toMap();
        data.remove('createdAt');
        data['completedAt'] = null;
        await docRef.update(data);
      }
    }
  }

  @override
  Future<void> deleteInstallation(String id) async {
    // Reverse the earning (if any) before deleting the installation doc.
    // We do this in a transaction so the earning update is atomic with the delete.
    await _firestore.runTransaction((transaction) async {
      final earningRef = _earningsCol.doc(id);
      final earningSnap = await transaction.get(earningRef); // read first
      if (earningSnap.exists) {
        transaction.update(earningRef, {
          'status': EarningStatus.reversed.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.delete(_col.doc(id));
    });
  }
}

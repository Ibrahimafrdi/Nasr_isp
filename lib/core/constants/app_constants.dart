/// App constants
class AppConstants {
  // App info
  static const String appName = 'ISP NASR';
  static const String appVersion = '1.0.0';

  // Pagination
  static const int itemsPerPage = 10;
  static const int maxCachedPages = 5;

  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration debounceDelay = Duration(milliseconds: 500);
  static const Duration animationDuration = Duration(milliseconds: 300);

  // Spacing
  static const double paddingXSmall = 4;
  static const double paddingSmall = 8;
  static const double paddingMedium = 16;
  static const double paddingLarge = 24;
  static const double paddingXLarge = 32;

  // Border radius
  static const double radiusSmall = 4;
  static const double radiusMedium = 8;
  static const double radiusLarge = 16;

  // Icon sizes
  static const double iconSizeSmall = 16;
  static const double iconSizeMedium = 24;
  static const double iconSizeLarge = 32;
  static const double iconSizeXLarge = 48;

  // Breakpoints intentionally live in `shared/utils/responsive.dart` — the
  // single source of truth. Do not re-declare them here.
}

/// Route paths
class RoutePaths {
  static const String root = '/';
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String customers = '/customers';
  static const String customerDetails = '/customers/:id';
  static const String addCustomer = '/customers/add';
  static const String editCustomer = '/customers/:id/edit';
  static const String packages = '/packages';
  static const String payments = '/payments';
  static const String expenses = '/expenses';
  static const String employees = '/employees';
  static const String installations = '/installations';
  static const String complaints = '/complaints';
  static const String settings = '/settings';
  static const String inventory = '/inventory';
  static const String reports = '/reports';
  static const String suppliers = '/suppliers';
  static const String supplierDetails = '/suppliers/:id';
}

/// User roles
enum UserRole {
  admin,
  employee;

  bool get isAdmin => this == UserRole.admin;
  bool get isEmployee => this == UserRole.employee;
}

/// Customer status
enum CustomerStatus {
  active,
  expiringSoon,
  expired,
  inactive;

  String get label {
    switch (this) {
      case CustomerStatus.active:
        return 'Active';
      case CustomerStatus.expiringSoon:
        return 'Expiring Soon';
      case CustomerStatus.expired:
        return 'Expired';
      case CustomerStatus.inactive:
        return 'Inactive';
    }
  }

  String get displayName => label;
}

/// Payment status
enum PaymentStatus {
  pending,
  completed,
  failed,
  partial;

  String get label {
    switch (this) {
      case PaymentStatus.pending:
        return 'Pending';
      case PaymentStatus.completed:
        return 'Completed';
      case PaymentStatus.failed:
        return 'Failed';
      case PaymentStatus.partial:
        return 'Partial';
    }
  }
}

/// Expense category
enum ExpenseCategory {
  fuel,
  equipment,
  salary,
  maintenance,
  rent,
  internet,
  electricity,
  other;

  String get label {
    switch (this) {
      case ExpenseCategory.fuel:
        return 'Fuel';
      case ExpenseCategory.equipment:
        return 'Equipment';
      case ExpenseCategory.salary:
        return 'Salary';
      case ExpenseCategory.maintenance:
        return 'Maintenance';
      case ExpenseCategory.rent:
        return 'Rent';
      case ExpenseCategory.internet:
        return 'Internet';
      case ExpenseCategory.electricity:
        return 'Electricity';
      case ExpenseCategory.other:
        return 'Other';
    }
  }
}

/// Connection type
enum ConnectionType {
  wireless,
  opticalFibre;

  String get label {
    switch (this) {
      case ConnectionType.wireless:
        return 'Wireless';
      case ConnectionType.opticalFibre:
        return 'Optical Fibre';
    }
  }

  String get displayName => label;
}

/// Inventory category
enum InventoryCategory {
  equipment,
  consumable;

  String get label {
    switch (this) {
      case InventoryCategory.equipment:
        return 'Equipment';
      case InventoryCategory.consumable:
        return 'Consumable';
    }
  }
}

/// Which job type an inventory item's stock is applicable to. Drives the
/// required "Applicable To" field on inventory items, used to filter stock
/// and to auto-select an installation's BOM for its connection type.
/// `both` covers shared consumables (e.g. cable ties).
enum InventoryConnectionType {
  wireless,
  opticalFibre,
  both;

  String get label {
    switch (this) {
      case InventoryConnectionType.wireless:
        return 'Wireless';
      case InventoryConnectionType.opticalFibre:
        return 'Optical Fibre';
      case InventoryConnectionType.both:
        return 'Both';
    }
  }
}

/// Stock movement type
enum StockMovementType {
  stockIn,
  stockOut;

  String get label {
    switch (this) {
      case StockMovementType.stockIn:
        return 'Stock In';
      case StockMovementType.stockOut:
        return 'Stock Out';
    }
  }
}

enum StockIssuePurpose {
  tower,
  replacement,
  damagedLost,
  other,
  sale;

  String get label {
    switch (this) {
      case StockIssuePurpose.tower:
        return 'Tower';
      case StockIssuePurpose.replacement:
        return 'Replacement';
      case StockIssuePurpose.damagedLost:
        return 'Damaged / Lost';
      case StockIssuePurpose.other:
        return 'Other';
      case StockIssuePurpose.sale:
        return 'Sold';
    }
  }
}

/// Installation status
enum InstallationStatus {
  pending,
  inProgress,
  completed,
  cancelled;

  String get label {
    switch (this) {
      case InstallationStatus.pending:
        return 'Pending';
      case InstallationStatus.inProgress:
        return 'In Progress';
      case InstallationStatus.completed:
        return 'Completed';
      case InstallationStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get displayName => label;
}

/// Technician earning status (labour credited from a completed installation).
/// Defined ONCE here. Do not re-declare it anywhere else.
enum EarningStatus {
  earned,
  reversed;

  String get label {
    switch (this) {
      case EarningStatus.earned:
        return 'Earned';
      case EarningStatus.reversed:
        return 'Reversed';
    }
  }

  String get displayName => label;

  /// Normalize unknown strings on read; defaults to [earned].
  static EarningStatus fromString(String? value) {
    if (value == null || value.isEmpty) return EarningStatus.earned;
    return EarningStatus.values.firstWhere(
      (e) => e.name == value || e.label.toLowerCase() == value.toLowerCase(),
      orElse: () => EarningStatus.earned,
    );
  }
}

/// Employee status
enum EmployeeStatus {
  active,
  inactive;

  String get label {
    switch (this) {
      case EmployeeStatus.active:
        return 'Active';
      case EmployeeStatus.inactive:
        return 'Inactive';
    }
  }

  String get displayName => label;
}

/// Supplier payment status
enum SupplierPaymentStatus {
  unpaid,
  partial,
  paid;

  String get label {
    switch (this) {
      case SupplierPaymentStatus.unpaid:
        return 'Unpaid';
      case SupplierPaymentStatus.partial:
        return 'Partial';
      case SupplierPaymentStatus.paid:
        return 'Paid';
    }
  }

  String get displayName => label;

  /// Normalize unknown strings on read; defaults to [unpaid].
  static SupplierPaymentStatus fromString(String? value) {
    if (value == null || value.isEmpty) return SupplierPaymentStatus.unpaid;
    return SupplierPaymentStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SupplierPaymentStatus.unpaid,
    );
  }
}

/// Payment method (shared across supplier payments and customer payments)
enum PaymentMethod {
  cash,
  bankTransfer,
  jazzCash,
  easyPaisa;

  String get label {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.jazzCash:
        return 'JazzCash';
      case PaymentMethod.easyPaisa:
        return 'EasyPaisa';
    }
  }

  String get displayName => label;

  /// Normalize unknown strings on read; defaults to [cash].
  static PaymentMethod fromString(String? value) {
    if (value == null || value.isEmpty) return PaymentMethod.cash;
    return PaymentMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}

/// Complaint type
enum ComplaintType {
  noConnection,
  slowSpeed,
  intermittent,
  billing,
  deviceProblem,
  relocation,
  other;

  String get label {
    switch (this) {
      case ComplaintType.noConnection:
        return 'No Connection';
      case ComplaintType.slowSpeed:
        return 'Slow Speed';
      case ComplaintType.intermittent:
        return 'Intermittent';
      case ComplaintType.billing:
        return 'Billing';
      case ComplaintType.deviceProblem:
        return 'Device Problem';
      case ComplaintType.relocation:
        return 'Relocation';
      case ComplaintType.other:
        return 'Other';
    }
  }

  String get displayName => label;
}

/// Complaint priority
enum ComplaintPriority {
  low,
  medium,
  high,
  urgent;

  String get label {
    switch (this) {
      case ComplaintPriority.low:
        return 'Low';
      case ComplaintPriority.medium:
        return 'Medium';
      case ComplaintPriority.high:
        return 'High';
      case ComplaintPriority.urgent:
        return 'Urgent';
    }
  }

  String get displayName => label;
}

/// Complaint status
enum ComplaintStatus {
  open,
  inProgress,
  resolved,
  closed;

  String get label {
    switch (this) {
      case ComplaintStatus.open:
        return 'Open';
      case ComplaintStatus.inProgress:
        return 'In Progress';
      case ComplaintStatus.resolved:
        return 'Resolved';
      case ComplaintStatus.closed:
        return 'Closed';
    }
  }

  String get displayName => label;
}

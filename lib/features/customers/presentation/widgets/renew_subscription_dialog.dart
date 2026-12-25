import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/core/finance/index.dart';
import 'package:nasr_isp/core/theme/app_colors.dart';
import 'package:nasr_isp/core/theme/app_theme.dart';
import 'package:nasr_isp/core/utils/input_formatters.dart';
import 'package:nasr_isp/core/utils/utils.dart';
import 'package:nasr_isp/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:nasr_isp/features/packages/domain/entities/package_entity.dart';
import 'package:nasr_isp/features/packages/presentation/bloc/packages_bloc.dart';
import 'package:nasr_isp/features/packages/presentation/bloc/packages_state.dart';
import 'package:nasr_isp/shared/models/models.dart';
import 'package:nasr_isp/shared/utils/responsive.dart';

/// Collects a month's subscription payment and extends the customer's expiry.
///
/// Allows changing the customer's package during renewal; when changed, the
/// standard bill and collected amount default to the new package's price.
Future<void> showRenewSubscriptionDialog(
  BuildContext context, {
  required CustomerModel customer,
  required String packageName,
  bool isAdmin = false,
  DateTime Function() clock = DateTime.now,
}) {
  final isMobileDialog = Responsive.isMobile(context);
  List<PackageEntity> packages = const [];
  try {
    final pkgState = context.read<PackagesBloc>().state;
    if (pkgState is PackagesLoaded) {
      packages = pkgState.packages;
    }
  } catch (_) {
    // PackagesBloc may not be mounted in isolated widget tests.
  }

  return showDialog<void>(
    context: context,
    useSafeArea: !isMobileDialog,
    builder: (_) => _RenewSubscriptionDialog(
      customer: customer,
      packageName: packageName,
      packages: packages,
      // The parent's context owns CustomersBloc; the dialog route does not.
      customersBloc: context.read<CustomersBloc>(),
      isAdmin: isAdmin,
      clock: clock,
      isMobileDialog: isMobileDialog,
    ),
  );
}

class _RenewSubscriptionDialog extends StatefulWidget {
  final CustomerModel customer;
  final String packageName;
  final List<PackageEntity> packages;
  final CustomersBloc customersBloc;
  final bool isAdmin;
  final DateTime Function() clock;
  final bool isMobileDialog;

  const _RenewSubscriptionDialog({
    required this.customer,
    required this.packageName,
    required this.packages,
    required this.customersBloc,
    required this.isAdmin,
    required this.clock,
    required this.isMobileDialog,
  });

  @override
  State<_RenewSubscriptionDialog> createState() =>
      _RenewSubscriptionDialogState();
}

class _RenewSubscriptionDialogState extends State<_RenewSubscriptionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late DateTime _renewalDate;
  String? _selectedPackageId;
  late double _effectiveMonthlyBill;
  late List<PackageEntity> _availablePackages;
  String _method = 'cash';
  String _notes = '';
  bool _isSubmitting = false;
  bool _updateMonthlyBill = false;

  @override
  void initState() {
    super.initState();
    _renewalDate = BillingCycle.dateOnly(widget.clock());
    _selectedPackageId = widget.customer.packageId;
    _effectiveMonthlyBill = widget.customer.monthlyBill;
    _amountController = TextEditingController(
      text: widget.isAdmin
          ? widget.customer.monthlyBill.toStringAsFixed(0)
          : '',
    );
    _availablePackages = _filterPackages();
  }

  List<PackageEntity> _filterPackages() {
    if (widget.packages.isEmpty) return const [];
    final connType = widget.customer.connectionType == 'fiber'
        ? ConnectionType.opticalFibre
        : ConnectionType.wireless;
    final matching = widget.packages
        .where(
          (p) =>
              (p.isActive && p.matchesConnectionType(connType)) ||
              p.id == widget.customer.packageId,
        )
        .toList();
    if (matching.isNotEmpty) return matching;
    return widget.packages
        .where((p) => p.isActive || p.id == widget.customer.packageId)
        .toList();
  }

  bool get _packageChanged =>
      _selectedPackageId != null &&
      _selectedPackageId != widget.customer.packageId;

  String get _selectedPackageName {
    if (_selectedPackageId == null) return widget.packageName;
    for (final p in _availablePackages) {
      if (p.id == _selectedPackageId) return p.name;
    }
    return widget.packageName;
  }

  void _onPackageChanged(String? newId) {
    if (newId == null || newId == _selectedPackageId) return;
    PackageEntity? picked;
    for (final p in _availablePackages) {
      if (p.id == newId) {
        picked = p;
        break;
      }
    }
    if (picked == null) return;
    setState(() {
      _selectedPackageId = newId;
      _effectiveMonthlyBill = newId == widget.customer.packageId
          ? widget.customer.monthlyBill
          : picked!.price;
      if (widget.isAdmin) {
        _amountController.text = _effectiveMonthlyBill.toStringAsFixed(0);
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double get _enteredAmount =>
      double.tryParse(_amountController.text.trim()) ?? 0.0;

  DateTime get _newExpiry => BillingCycle.addMonths(_renewalDate);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    // Resolved before the await: after Navigator.pop this State is deactivated
    // and its context can no longer look an ancestor up.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final bloc = widget.customersBloc;
    bloc.add(
      RenewCustomerEvent(
        customer: widget.customer,
        amountReceived: _enteredAmount,
        renewalDate: _renewalDate,
        method: _method,
        notes: _notes.trim().isEmpty ? null : _notes.trim(),
        updateMonthlyBill: _updateMonthlyBill,
        newPackageId: _packageChanged ? _selectedPackageId : null,
        newMonthlyBill: _packageChanged ? _effectiveMonthlyBill : null,
      ),
    );

    // The handler reloads the list on success and emits CustomersError on
    // failure, so either terminal state resolves this wait.
    final settled = await bloc.stream.firstWhere(
      (s) => s is CustomersLoaded || s is CustomersError,
    );
    if (!mounted) return;

    final outcome = bloc.lastRenewal;
    navigator.pop();

    if (settled is CustomersError || outcome == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            settled is CustomersError
                ? settled.message
                : 'Renewal did not complete. Please try again.',
          ),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    final until = DateTimeUtils.formatDate(outcome.renewedUntil ?? _newExpiry);
    final String message;
    if (!widget.isAdmin) {
      message = '${widget.customer.name} renewed through $until.';
    } else if (outcome.isPaidInFull) {
      if (_enteredAmount > _effectiveMonthlyBill) {
        message = '${widget.customer.name} renewed through $until '
            'with ${DateTimeUtils.formatCurrency(_enteredAmount)} collected.';
      } else {
        message = '${widget.customer.name} renewed through $until.';
      }
    } else {
      message = '${widget.customer.name} renewed through $until — '
          '${DateTimeUtils.formatCurrency(outcome.outstanding)} '
          'still outstanding. Settle it from the Payments page.';
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: outcome.isPaidInFull
            ? AppTheme.successColor
            : Colors.orange.shade800,
        duration: Duration(seconds: outcome.isPaidInFull ? 3 : 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saveIcon = _isSubmitting
        ? const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : const Icon(Icons.autorenew, size: 16);
    final saveLabel = Text(_isSubmitting ? 'Renewing...' : 'Confirm Renewal');
    final title = 'Renew: ${widget.customer.name}';

    if (widget.isMobileDialog) {
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(title),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(key: _formKey, child: _form()),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submit,
                icon: saveIcon,
                label: saveLabel,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return AlertDialog(
      title: Text(title),
      content: Form(
        key: _formKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(child: _form()),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _submit,
          icon: saveIcon,
          label: saveLabel,
        ),
      ],
    );
  }

  Widget _form() {
    final bill = _effectiveMonthlyBill;
    final shortfall = (bill - _enteredAmount).clamp(0.0, double.infinity);
    final extra = (_enteredAmount - bill).clamp(0.0, double.infinity);

    final dropdownValue =
        _availablePackages.any((p) => p.id == _selectedPackageId)
            ? _selectedPackageId
            : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _currentPeriodSummary(),
        const Divider(height: 24),

        if (_availablePackages.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            value: dropdownValue,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Package',
              helperText: _packageChanged
                  ? 'Switching from ${widget.packageName} to $_selectedPackageName'
                  : null,
            ),
            items: _availablePackages
                .map(
                  (pkg) => DropdownMenuItem<String>(
                    value: pkg.id,
                    child: Text(
                      widget.isAdmin
                          ? '${pkg.name} (${DateTimeUtils.formatCurrency(pkg.price)})'
                          : pkg.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: _onPackageChanged,
          ),
          const SizedBox(height: 16),
        ],

        TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
            labelText: 'Amount Received (PKR)',
            hintText: widget.isAdmin
                ? 'Standard bill: ${DateTimeUtils.formatCurrency(bill)}'
                : 'Enter amount collected',
            prefixText: 'PKR ',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: AppInputFormatters.decimal,
          onChanged: (_) => setState(() {}),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Please enter an amount';
            final val = double.tryParse(v.trim());
            if (val == null) return 'Enter a valid number';
            if (val < 0) return 'Amount cannot be negative';
            return null;
          },
        ),
        const SizedBox(height: 16),

        DropdownButtonFormField<String>(
          value: _method,
          decoration: const InputDecoration(labelText: 'Payment Method'),
          items: const [
            DropdownMenuItem(value: 'cash', child: Text('Cash')),
            DropdownMenuItem(
              value: 'bankTransfer',
              child: Text('Bank Transfer'),
            ),
            DropdownMenuItem(value: 'easypaisa', child: Text('EasyPaisa')),
            DropdownMenuItem(value: 'jazzcash', child: Text('JazzCash')),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _method = v);
          },
        ),
        const SizedBox(height: 8),

        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(
            Icons.calendar_today,
            color: AppColors.primaryBlue,
          ),
          title: const Text('Renewal Date', style: TextStyle(fontSize: 13)),
          subtitle: Text(
            DateTimeUtils.formatDate(_renewalDate),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.edit_calendar, size: 18),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _renewalDate,
              firstDate: DateTime(2020),
              lastDate: widget.clock(),
            );
            if (picked != null) {
              setState(() => _renewalDate = BillingCycle.dateOnly(picked));
            }
          },
        ),
        const SizedBox(height: 8),

        TextFormField(
          decoration: const InputDecoration(labelText: 'Notes (Optional)'),
          onChanged: (v) => _notes = v,
        ),
        const SizedBox(height: 16),

        _newExpiryPreview(),
        if (widget.isAdmin && shortfall > 0) ...[
          const SizedBox(height: 10),
          _shortfallNotice(shortfall),
        ],
        if (widget.isAdmin && extra > 0) ...[
          const SizedBox(height: 10),
          _extraNotice(extra),
          const SizedBox(height: 8),
          _updateRateOption(),
        ],
      ],
    );
  }

  Widget _currentPeriodSummary() {
    final due = widget.customer.effectiveDueDate;
    final now = widget.clock();
    final days = due == null ? null : BillingCycle.dayUntilDue(due, now);

    final String expiryLabel;
    final Color expiryColor;
    if (due == null) {
      expiryLabel = 'No expiry on record';
      expiryColor = AppTheme.mediumGray;
    } else if (days! < 0) {
      expiryLabel =
          '${DateTimeUtils.formatDate(due)} · expired ${-days} day${days == -1 ? '' : 's'} ago';
      expiryColor = AppTheme.errorColor;
    } else if (days == 0) {
      expiryLabel = '${DateTimeUtils.formatDate(due)} · expires today';
      expiryColor = AppTheme.errorColor;
    } else {
      expiryLabel = '${DateTimeUtils.formatDate(due)} · in $days days';
      expiryColor = Colors.orange.shade800;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryRow(
          Icons.speed,
          _packageChanged ? 'New Package' : 'Package',
          _selectedPackageName,
          valueColor: _packageChanged ? AppColors.primaryBlue : null,
        ),
        if (widget.isAdmin)
          _summaryRow(
            Icons.receipt_long,
            _packageChanged ? 'New Monthly Bill' : 'Monthly Bill',
            DateTimeUtils.formatCurrency(_effectiveMonthlyBill),
            valueColor: _packageChanged ? AppColors.primaryBlue : null,
          ),
        _summaryRow(
          Icons.event_busy,
          'Current Expiry',
          expiryLabel,
          valueColor: expiryColor,
        ),
      ],
    );
  }

  Widget _summaryRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppTheme.mediumGray),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 12, color: AppTheme.mediumGray),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: valueColor ?? AppTheme.darkGray,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows the committed outcome before the operator commits to it — the
  /// renewal date drives the new expiry, so an operator back-dating a
  /// collection can see exactly where the cycle lands.
  Widget _newExpiryPreview() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.successColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.event_available,
            size: 18,
            color: AppTheme.successColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New expiry after renewal',
                  style: TextStyle(fontSize: 11, color: AppTheme.mediumGray),
                ),
                Text(
                  DateTimeUtils.formatDate(_newExpiry),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _shortfallNotice(double shortfall) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: Colors.orange.shade800),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Part payment. The subscription still renews to '
              '${DateTimeUtils.formatDate(_newExpiry)}, and '
              '${DateTimeUtils.formatCurrency(shortfall)} stays outstanding — '
              'settle it later from the Payments page.',
              style: TextStyle(fontSize: 11.5, color: Colors.orange.shade900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _extraNotice(double extra) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.add_circle_outline,
            size: 16,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Extra Collection: +${DateTimeUtils.formatCurrency(extra)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Collecting ${DateTimeUtils.formatCurrency(_enteredAmount)} against standard monthly bill of ${DateTimeUtils.formatCurrency(_effectiveMonthlyBill)}. The full ${DateTimeUtils.formatCurrency(_enteredAmount)} will be recorded as collected revenue.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.primaryBlue.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _updateRateOption() {
    return InkWell(
      onTap: () => setState(() => _updateMonthlyBill = !_updateMonthlyBill),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: _updateMonthlyBill,
                onChanged: (val) {
                  setState(() => _updateMonthlyBill = val ?? false);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Also update standard monthly bill to ${DateTimeUtils.formatCurrency(_enteredAmount)} for future renewals',
                style: const TextStyle(fontSize: 12, color: AppTheme.darkGray),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

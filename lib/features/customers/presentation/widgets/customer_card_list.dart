import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/core/finance/index.dart';
import 'package:nasr_isp/core/theme/app_theme.dart';
import 'package:nasr_isp/core/utils/utils.dart';
import 'package:nasr_isp/shared/models/models.dart';
import 'package:nasr_isp/shared/widgets/info_chip.dart';
import 'package:nasr_isp/shared/widgets/status_badge.dart';

/// Mobile card list for the Customers page.
///
/// Compact cards: the whole card opens the customer, the less-used actions
/// live in a ⋮ menu (Delete last, in red), and Renew / Remind only appear
/// on the cards that actually need them.
///
/// Pure UI — callbacks are provided by the parent page.
class CustomerCardList extends StatelessWidget {
  final List<CustomerModel> customers;
  final UserModel currentUser;

  /// Resolves a package ID to its display name.
  final String Function(String? packageId) getPackageName;

  /// Called when the user chooses "Delete" from the card menu.
  final void Function(CustomerModel customer) onDelete;

  /// Called when the user taps "Renew" on a card whose subscription is
  /// expired or inside the renewal window.
  final void Function(CustomerModel customer) onRenew;
  final void Function(CustomerModel customer)? onRemind;

  /// Called when the user chooses "Deactivate" / "Reactivate".
  final void Function(CustomerModel customer) onToggleStatus;

  const CustomerCardList({
    super.key,
    required this.customers,
    required this.currentUser,
    required this.getPackageName,
    required this.onDelete,
    required this.onRenew,
    this.onRemind,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: customers
          .map(
            (customer) => _CustomerCard(
              key: ValueKey(customer.id),
              customer: customer,
              currentUser: currentUser,
              getPackageName: getPackageName,
              onDelete: onDelete,
              onRenew: onRenew,
              onRemind: onRemind,
              onToggleStatus: onToggleStatus,
              now: now,
            ),
          )
          .toList(),
    );
  }
}

enum _CardAction { view, edit, toggleStatus, delete }

class _CustomerCard extends StatelessWidget {
  final CustomerModel customer;
  final UserModel currentUser;
  final String Function(String? packageId) getPackageName;
  final void Function(CustomerModel customer) onDelete;
  final void Function(CustomerModel customer) onRenew;
  final void Function(CustomerModel customer)? onRemind;
  final void Function(CustomerModel customer) onToggleStatus;
  final DateTime now;

  const _CustomerCard({
    super.key,
    required this.customer,
    required this.currentUser,
    required this.getPackageName,
    required this.onDelete,
    required this.onRenew,
    this.onRemind,
    required this.onToggleStatus,
    required this.now,
  });

  static const Color _ink = Color(0xFF14213D);

  /// Same wording as the desktop table's Next Due Date cell, so the two
  /// layouts never describe the same customer differently.
  static String _dueLabel(DateTime due, DateTime now) {
    final days = BillingCycle.dayUntilDue(due, now);
    if (BillingCycle.isExpird(due, now)) {
      if (BillingCycle.dateOnly(
        due,
      ).isAtSameMomentAs(BillingCycle.dateOnly(now))) {
        return 'Expired today (12 PM)';
      }
      return 'Overdue by ${-days}d';
    }
    if (days == 0) return 'Due today (12 PM)';
    if (days <= BillingCycle.renewalWindowDays) return 'Due in ${days}d';
    return DateTimeUtils.formatDate(due);
  }

  void _open(BuildContext context) =>
      context.go('${RoutePaths.customers}/${customer.id}');

  void _onMenu(BuildContext context, _CardAction action) {
    switch (action) {
      case _CardAction.view:
        _open(context);
        break;
      case _CardAction.edit:
        context.go('${RoutePaths.customers}/${customer.id}/edit');
        break;
      case _CardAction.toggleStatus:
        onToggleStatus(customer);
        break;
      case _CardAction.delete:
        onDelete(customer);
        break;
    }
  }

  PopupMenuItem<_CardAction> _menuItem({
    required _CardAction value,
    required IconData icon,
    required String label,
    Color? color,
  }) {
    return PopupMenuItem<_CardAction>(
      value: value,
      height: 46,
      child: Row(
        children: [
          Icon(icon, size: 19, color: color ?? AppTheme.darkGray),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: color ?? _ink,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDueForRenewal = customer.isDueForRenewalAt(now);
    final isExpired = customer.isExpiredAt(now);
    // Null while off service, so the due chip drops off an inactive card.
    final due = customer.billingDueDate;

    final hasUserId = customer.userId != null && customer.userId!.isNotEmpty;
    final phone = customer.phone.isNotEmpty
        ? customer.phone
        : customer.id.toUpperCase();
    final subtitle = hasUserId ? '$phone · ${customer.userId}' : phone;

    final dueColor = isExpired
        ? AppTheme.errorColor
        : (isDueForRenewal ? Colors.orange.shade800 : null);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppTheme.lightGray.withValues(alpha: 0.7)),
        ),
        child: InkWell(
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name, status and menu
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                height: 1.25,
                                color: _ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.mediumGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: StatusBadge(status: customer.status),
                    ),
                    PopupMenuButton<_CardAction>(
                      tooltip: 'More actions',
                      icon: const Icon(
                        Icons.more_vert,
                        size: 22,
                        color: AppTheme.mediumGray,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onSelected: (a) => _onMenu(context, a),
                      itemBuilder: (_) => [
                        _menuItem(
                          value: _CardAction.view,
                          icon: Icons.visibility_outlined,
                          label: 'View details',
                        ),
                        _menuItem(
                          value: _CardAction.edit,
                          icon: Icons.edit_outlined,
                          label: 'Edit',
                        ),
                        _menuItem(
                          value: _CardAction.toggleStatus,
                          icon: customer.isActive
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          label: customer.isActive
                              ? 'Deactivate'
                              : 'Reactivate',
                          color: customer.isActive
                              ? null
                              : AppTheme.successColor,
                        ),
                        if (currentUser.isAdmin) ...[
                          const PopupMenuDivider(height: 8),
                          _menuItem(
                            value: _CardAction.delete,
                            icon: Icons.delete_outline,
                            label: 'Delete',
                            color: AppTheme.errorColor,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Package, connection type, price, due date
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      InfoChip(Icons.speed, getPackageName(customer.packageId)),
                      InfoChip(
                        customer.connectionType == 'fiber'
                            ? Icons.cable
                            : Icons.wifi,
                        customer.connectionType == 'fiber'
                            ? 'Fiber'
                            : 'Wireless',
                        color: customer.connectionType == 'fiber'
                            ? Colors.purple
                            : null,
                      ),
                      if (currentUser.isAdmin)
                        InfoChip(
                          Icons.monetization_on,
                          DateTimeUtils.formatCurrency(customer.monthlyBill),
                        ),
                      if (due != null)
                        InfoChip(
                          Icons.event,
                          _dueLabel(due, now),
                          color: dueColor,
                        ),
                    ],
                  ),
                ),

                // Only cards that need attention get an action row.
                if (isDueForRenewal) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => onRenew(customer),
                            icon: const Icon(Icons.autorenew, size: 18),
                            label: const Text('Renew'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: isExpired
                                  ? AppTheme.errorColor
                                  : Colors.orange.shade700,
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        if (onRemind != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => onRemind!(customer),
                              icon: const Icon(Icons.chat_outlined, size: 18),
                              label: const Text('Remind'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                foregroundColor: const Color(0xFF0F766E),
                                side: const BorderSide(
                                  color: Color(0xFF0F766E),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

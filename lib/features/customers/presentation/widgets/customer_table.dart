import 'package:flutter/material.dart';
import 'package:nasr_isp/core/finance/index.dart';
import 'package:nasr_isp/core/utils/utils.dart';
import 'package:nasr_isp/features/customers/data/models/customer_model.dart';

// Colours for the Customers screen. Private to this file so the app theme
// does not have to change.
const Color _kInk = Color(0xFF14213D);
const Color _kMuted = Color(0xFF5B6472);
const Color _kFaint = Color(0xFF8A93A1);
const Color _kBorder = Color(0xFFE3E6EB);
const Color _kTeal = Color(0xFF0F766E);
const Color _kTealSoft = Color(0xFFE6F4F1);
const Color _kDanger = Color(0xFFB42318);
const Color _kRowHover = Color(0xFFF8FAFB);
const Color _kHeaderBg = Color(0xFFF8F9FB);

/// Formats a PKR amount in full with commas, like `Rs 420,686`.
String formatRs(num value) {
  final digits = value.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}Rs $buffer';
}

String _days(int n) => n == 1 ? '1 day' : '$n days';

/// Full-width customers table for desktop.
///
/// Pure UI - every action is a callback from the page. One row = one
/// customer: who they are, what plan, what they pay, where they stand, and a
/// single obvious action (Renew when due), with the rest tucked in a menu.
class CustomerTable extends StatelessWidget {
  final List<CustomerModel> customers;
  final bool isAdmin;
  final String Function(String? packageId) getPackageName;
  final String? footerText;
  final void Function(CustomerModel customer) onView;
  final void Function(CustomerModel customer) onRenew;
  final void Function(CustomerModel customer) onRemind;
  final void Function(CustomerModel customer) onEdit;
  final void Function(CustomerModel customer) onToggleStatus;
  final void Function(CustomerModel customer) onDelete;

  const CustomerTable({
    super.key,
    required this.customers,
    required this.isAdmin,
    required this.getPackageName,
    required this.onView,
    required this.onRenew,
    required this.onRemind,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
    this.footerText,
  });

  /// Below this width we switch from the table to a mobile card layout.
  static const double _mobileBreakpoint = 600;

  /// Below this width the table scrolls sideways inside its card instead of
  /// squeezing its columns.
  static const double _minTableWidth = 960;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return LayoutBuilder(
      builder: (context, constraints) {
        // ── Mobile / narrow: card list ──
        if (constraints.maxWidth < _mobileBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...customers.map(
                (c) => _CustomerCard(
                  customer: c,
                  now: now,
                  isAdmin: isAdmin,
                  packageName: getPackageName(c.packageId),
                  onView: onView,
                  onRenew: onRenew,
                  onRemind: onRemind,
                  onEdit: onEdit,
                  onToggleStatus: onToggleStatus,
                  onDelete: onDelete,
                ),
              ),
              if (footerText != null)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  child: Text(
                    footerText!,
                    style: const TextStyle(fontSize: 13, color: _kMuted),
                  ),
                ),
            ],
          );
        }

        // ── Desktop / wide: full table ──
        final table = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderRow(isAdmin: isAdmin),
            ...customers.map(
              (c) => _CustomerRow(
                customer: c,
                now: now,
                isAdmin: isAdmin,
                packageName: getPackageName(c.packageId),
                onView: onView,
                onRenew: onRenew,
                onRemind: onRemind,
                onEdit: onEdit,
                onToggleStatus: onToggleStatus,
                onDelete: onDelete,
              ),
            ),
            if (footerText != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  color: _kHeaderBg,
                  border: Border(top: BorderSide(color: _kBorder)),
                ),
                child: Text(
                  footerText!,
                  style: const TextStyle(fontSize: 13, color: _kMuted),
                ),
              ),
          ],
        );

        final Widget body = constraints.maxWidth >= _minTableWidth
            ? table
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: _minTableWidth, child: table),
              );
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: body,
        );
      },
    );
  }
}

// Column layout shared by the header and every row.
const int _flexCustomer = 26;
const int _flexPlan = 20;
const int _flexBill = 12;
const int _flexStatus = 24;
const double _actionsWidth = 240;

class _HeaderRow extends StatelessWidget {
  final bool isAdmin;
  const _HeaderRow({required this.isAdmin});

  Widget _h(String text, int flex) => Expanded(
    flex: flex,
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: _kMuted,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: _kHeaderBg,
        border: Border(bottom: BorderSide(color: _kBorder)),
      ),
      child: Row(
        children: [
          _h('Customer', _flexCustomer),
          _h('Plan', _flexPlan),
          if (isAdmin) _h('Monthly bill', _flexBill),
          _h('Status', _flexStatus),
          SizedBox(
            width: _actionsWidth,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'ACTIONS',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: _kMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _Tone { ok, warn, bad, off }

class _StatusInfo {
  final String label;
  final String detail;
  final _Tone tone;
  const _StatusInfo(this.label, this.detail, this.tone);
}

_StatusInfo _statusFor(CustomerModel c, DateTime now) {
  if (!c.isActive) {
    return const _StatusInfo('Inactive', 'Not billing', _Tone.off);
  }
  final due = c.billingDueDate;
  if (due == null) {
    return const _StatusInfo('Active', 'No due date', _Tone.ok);
  }
  final date = DateTimeUtils.formatDate(due);
  final est = c.nextDueDate == null ? ' (est.)' : '';
  final diff = BillingCycle.dayUntilDue(due, now);

  if (c.isExpiredAt(now)) {
    final sameDay = BillingCycle.dateOnly(
      due,
    ).isAtSameMomentAs(BillingCycle.dateOnly(now));
    final when = sameDay ? 'Expired today' : 'Overdue ${_days(-diff)}';
    return _StatusInfo('Expired', '$when · $date$est', _Tone.bad);
  }
  if (diff == 0) {
    return _StatusInfo('Due today', 'Due today · $date$est', _Tone.warn);
  }
  if (diff <= BillingCycle.renewalWindowDays) {
    return _StatusInfo(
      'Expiring soon',
      'In ${_days(diff)} · $date$est',
      _Tone.warn,
    );
  }
  return _StatusInfo('Active', 'Renews $date$est', _Tone.ok);
}

class _CustomerRow extends StatelessWidget {
  final CustomerModel customer;
  final DateTime now;
  final bool isAdmin;
  final String packageName;
  final void Function(CustomerModel customer) onView;
  final void Function(CustomerModel customer) onRenew;
  final void Function(CustomerModel customer) onRemind;
  final void Function(CustomerModel customer) onEdit;
  final void Function(CustomerModel customer) onToggleStatus;
  final void Function(CustomerModel customer) onDelete;

  const _CustomerRow({
    required this.customer,
    required this.now,
    required this.isAdmin,
    required this.packageName,
    required this.onView,
    required this.onRenew,
    required this.onRemind,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final isDue = c.isDueForRenewalAt(now);
    final isExpired = c.isExpiredAt(now);
    final status = _statusFor(c, now);
    final isFiber = c.connectionType == 'fiber';
    final name = c.name.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return InkWell(
      onTap: () => onView(c),
      hoverColor: _kRowHover,
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: _kBorder)),
        ),
        child: Row(
          children: [
            // Customer: avatar, name, phone
            Expanded(
              flex: _flexCustomer,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: _kTealSoft,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _kTeal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name.isEmpty ? 'Unnamed customer' : name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            if (c.userId != null && c.userId!.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0F62FE,
                                  ).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF0F62FE,
                                    ).withValues(alpha: 0.25),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  c.userId!,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F62FE),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.phone.isEmpty ? 'No phone' : c.phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: _kMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Plan: package, connection type underneath
            Expanded(
              flex: _flexPlan,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    packageName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _kInk,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isFiber ? Icons.cable : Icons.wifi,
                        size: 14,
                        color: _kFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isFiber ? 'Fiber' : 'Wireless',
                        style: const TextStyle(fontSize: 12, color: _kMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Monthly bill (admin only, same as the mobile cards)
            if (isAdmin)
              Expanded(
                flex: _flexBill,
                child: Text(
                  formatRs(c.monthlyBill),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _kInk,
                  ),
                ),
              ),
            // Status pill + due detail
            Expanded(
              flex: _flexStatus,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StatusPill(label: status.label, tone: status.tone),
                  const SizedBox(height: 4),
                  Text(
                    status.detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: status.tone == _Tone.bad ? _kDanger : _kMuted,
                    ),
                  ),
                ],
              ),
            ),
            // Actions: one primary, one icon, one menu
            SizedBox(
              width: _actionsWidth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isDue)
                    Tooltip(
                      message: isExpired
                          ? 'Expired - collect payment and renew'
                          : 'Renew early',
                      child: ElevatedButton(
                        onPressed: () => onRenew(c),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(84, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Renew'),
                      ),
                    ),
                  if (isDue)
                    IconButton(
                      tooltip: 'Send WhatsApp reminder',
                      onPressed: () => onRemind(c),
                      icon: const Icon(
                        Icons.chat_outlined,
                        size: 20,
                        color: _kTeal,
                      ),
                    ),
                  const SizedBox(width: 4),
                  if (isAdmin)
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: () => onEdit(c),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color: _kMuted,
                      ),
                    ),
                  _moreMenu(c),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moreMenu(CustomerModel c) {
    return PopupMenuButton<String>(
      tooltip: 'More actions',
      icon: const Icon(Icons.more_horiz, size: 22, color: _kMuted),
      onSelected: (value) {
        switch (value) {
          case 'view':
            onView(c);
            break;
          case 'edit':
            onEdit(c);
            break;
          case 'toggle':
            onToggleStatus(c);
            break;
          case 'delete':
            onDelete(c);
            break;
        }
      },
      itemBuilder: (context) => [
        _menuItem('view', Icons.visibility_outlined, 'View details'),
        if (isAdmin) _menuItem('edit', Icons.edit_outlined, 'Edit'),
        if (isAdmin || !c.isActive)
          _menuItem(
            'toggle',
            c.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline,
            c.isActive ? 'Deactivate' : 'Reactivate',
          ),
        if (isAdmin) ...[
          const PopupMenuDivider(),
          _menuItem('delete', Icons.delete_outline, 'Delete', danger: true),
        ],
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    bool danger = false,
  }) {
    final color = danger ? _kDanger : _kInk;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}

/// Mobile card for a single customer, used by [CustomerTable] when width is
/// narrow. Keeps the same colour scheme and callbacks as the table rows.
class _CustomerCard extends StatelessWidget {
  final CustomerModel customer;
  final DateTime now;
  final bool isAdmin;
  final String packageName;
  final void Function(CustomerModel customer) onView;
  final void Function(CustomerModel customer) onRenew;
  final void Function(CustomerModel customer) onRemind;
  final void Function(CustomerModel customer) onEdit;
  final void Function(CustomerModel customer) onToggleStatus;
  final void Function(CustomerModel customer) onDelete;

  const _CustomerCard({
    required this.customer,
    required this.now,
    required this.isAdmin,
    required this.packageName,
    required this.onView,
    required this.onRenew,
    required this.onRemind,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final isDue = c.isDueForRenewalAt(now);
    final isExpired = c.isExpiredAt(now);
    final status = _statusFor(c, now);
    final isFiber = c.connectionType == 'fiber';
    final name = c.name.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _kBorder),
        ),
        child: InkWell(
          onTap: () => onView(c),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top row: avatar + name/phone + status pill + menu ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: _kTealSoft,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kTeal,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name.isEmpty ? 'Unnamed customer' : name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                if (c.userId != null &&
                                    c.userId!.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F62FE)
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: const Color(0xFF0F62FE)
                                            .withValues(alpha: 0.25),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      c.userId!,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F62FE),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c.phone.isEmpty ? 'No phone' : c.phone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _kMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: _StatusPill(label: status.label, tone: status.tone),
                    ),
                    _cardMoreMenu(c),
                  ],
                ),

                const SizedBox(height: 10),

                // ── Info chips: plan, connection, bill, due detail ──
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _infoChip(
                        isFiber ? Icons.cable : Icons.wifi,
                        '$packageName · ${isFiber ? 'Fiber' : 'Wireless'}',
                      ),
                      if (isAdmin)
                        _infoChip(
                          Icons.monetization_on_outlined,
                          formatRs(c.monthlyBill),
                        ),
                      _infoChip(
                        Icons.event_outlined,
                        status.detail,
                        color: status.tone == _Tone.bad
                            ? _kDanger
                            : status.tone == _Tone.warn
                                ? const Color(0xFF7A3E00)
                                : null,
                      ),
                    ],
                  ),
                ),

                // ── Action row (only when due) ──
                if (isDue) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => onRenew(c),
                            icon: const Icon(Icons.autorenew, size: 18),
                            label: const Text('Renew'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  isExpired ? _kDanger : _kTeal,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size(0, 42),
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
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => onRemind(c),
                            icon: const Icon(Icons.chat_outlined, size: 18),
                            label: const Text('Remind'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _kTeal,
                              side: const BorderSide(color: _kTeal),
                              minimumSize: const Size(0, 42),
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

  Widget _infoChip(IconData icon, String text, {Color? color}) {
    final c = color ?? _kMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: c),
          ),
        ),
      ],
    );
  }

  Widget _cardMoreMenu(CustomerModel c) {
    return PopupMenuButton<String>(
      tooltip: 'More actions',
      icon: const Icon(Icons.more_vert, size: 22, color: _kMuted),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (value) {
        switch (value) {
          case 'view':
            onView(c);
            break;
          case 'edit':
            onEdit(c);
            break;
          case 'toggle':
            onToggleStatus(c);
            break;
          case 'delete':
            onDelete(c);
            break;
        }
      },
      itemBuilder: (context) => [
        _cardMenuItem('view', Icons.visibility_outlined, 'View details'),
        if (isAdmin) _cardMenuItem('edit', Icons.edit_outlined, 'Edit'),
        if (isAdmin || !c.isActive)
          _cardMenuItem(
            'toggle',
            c.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline,
            c.isActive ? 'Deactivate' : 'Reactivate',
          ),
        if (isAdmin) ...[
          const PopupMenuDivider(),
          _cardMenuItem('delete', Icons.delete_outline, 'Delete', danger: true),
        ],
      ],
    );
  }

  PopupMenuItem<String> _cardMenuItem(
    String value,
    IconData icon,
    String label, {
    bool danger = false,
  }) {
    final color = danger ? _kDanger : _kInk;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final _Tone tone;
  const _StatusPill({required this.label, required this.tone});

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    switch (tone) {
      case _Tone.ok:
        fg = const Color(0xFF067647);
        bg = const Color(0xFFE7F6EC);
        break;
      case _Tone.warn:
        fg = const Color(0xFF7A3E00);
        bg = const Color(0xFFFFF4E5);
        break;
      case _Tone.bad:
        fg = _kDanger;
        bg = const Color(0xFFFDECEA);
        break;
      case _Tone.off:
        fg = _kMuted;
        bg = const Color(0xFFEEF0F3);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

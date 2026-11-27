import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nasr_isp/core/theme/app_colors.dart';
import 'package:nasr_isp/core/theme/app_theme.dart';
import 'package:nasr_isp/features/suppliers/domain/entities/supplier_entity.dart';

class SupplierCard extends StatelessWidget {
  final SupplierEntity supplier;
  final VoidCallback onTap;

  const SupplierCard({
    super.key,
    required this.supplier,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat('#,##0', 'en_US');
    final hasPending = supplier.pendingBalance > 0.0001;
    final initials = supplier.name.trim().isEmpty
        ? 'S'
        : supplier.name.trim().characters.first.toUpperCase();

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: AppColors.lightGray),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            supplier.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.charcoal,
                            ),
                          ),
                          if (supplier.phone.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            _InfoLine(
                              icon: Icons.call_outlined,
                              text: supplier.phone,
                            ),
                          ],
                          if (supplier.address != null &&
                              supplier.address!.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            _InfoLine(
                              icon: Icons.location_on_outlined,
                              text: supplier.address!,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: hasPending
                        ? AppTheme.errorColor.withValues(alpha: 0.08)
                        : AppTheme.successColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: hasPending
                          ? AppTheme.errorColor.withValues(alpha: 0.28)
                          : AppTheme.successColor.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    hasPending
                        ? 'Due: Rs. ${currency.format(supplier.pendingBalance)}'
                        : 'Account settled',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: hasPending
                          ? AppTheme.errorColor
                          : AppTheme.successColor,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 13),
                child: Divider(height: 1, color: AppColors.lightGray),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _AmountColumn(
                      label: 'Total Purchased',
                      value: 'Rs. ${currency.format(supplier.totalPurchased)}',
                      alignment: CrossAxisAlignment.start,
                      valueColor: AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AmountColumn(
                      label: 'Total Paid',
                      value: 'Rs. ${currency.format(supplier.totalPaid)}',
                      alignment: CrossAxisAlignment.end,
                      valueColor: AppTheme.successColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppTheme.mediumGray),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.3,
              color: AppTheme.darkGray,
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountColumn extends StatelessWidget {
  final String label;
  final String value;
  final CrossAxisAlignment alignment;
  final Color valueColor;

  const _AmountColumn({
    required this.label,
    required this.value,
    required this.alignment,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 10,
            color: AppTheme.mediumGray,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment == CrossAxisAlignment.end
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

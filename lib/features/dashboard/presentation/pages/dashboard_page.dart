import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/core/finance/billing_cycle.dart';
import 'package:nasr_isp/core/theme/app_colors.dart';
import 'package:nasr_isp/features/auth/domain/entities/user_entity.dart';
import 'package:nasr_isp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:nasr_isp/features/complaints/domain/entities/complaint_entity.dart';
import 'package:nasr_isp/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:nasr_isp/features/earnings/data/models/employee_earning_model.dart';
import 'package:nasr_isp/features/earnings/domain/usecases/get_earnings_by_employee_month.dart';
import 'package:nasr_isp/features/earnings/domain/usecases/get_employee_base_salary.dart';
import 'package:nasr_isp/shared/models/models.dart';
import 'package:nasr_isp/shared/widgets/premium_data_table.dart';
import 'package:nasr_isp/shared/widgets/status_badge.dart';
import 'package:nasr_isp/shared/widgets/responsive_table.dart';
import 'package:nasr_isp/shared/widgets/mobile_dashboard_card.dart';

const _kAccent = Color(0xFF0F766E);
const _kInk = Color(0xFF14213D);
const _kBorder = Color(0xFFE3E6EB);
const _kMuted = Color(0xFF5B6472);

class DashboardPage extends StatefulWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  /// Expenses are admin-only in Firestore, so the dashboard must know the role
  /// before it decides what to load.
  bool get _isAdmin {
    final s = context.read<AuthBloc>().state;
    return s is! AuthAuthenticated || s.user.isAdmin;
  }

  String? get _userId {
    final s = context.read<AuthBloc>().state;
    return s is AuthAuthenticated ? s.user.id : null;
  }

  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(
      LoadDashboardEvent(isAdmin: _isAdmin, userId: _userId),
    );
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<DashboardBloc>();
    bloc.add(RefreshDashboardEvent(isAdmin: _isAdmin, userId: _userId));
    await bloc.stream.firstWhere(
      (s) => s is DashboardLoaded || s is DashboardError,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        if (authState is! AuthAuthenticated) {
          return const Center(child: Text('Not authenticated'));
        }

        final user = authState.user;
        final isAdmin = user.isAdmin;

        return BlocBuilder<DashboardBloc, DashboardState>(
          builder: (context, state) {
            if (state is DashboardLoading) {
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(_kAccent),
                ),
              );
            }

            if (state is DashboardError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.errorRed,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.message,
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<DashboardBloc>().add(
                        LoadDashboardEvent(isAdmin: isAdmin, userId: user.id),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            final loaded = state is DashboardLoaded ? state : null;
            final stats =
                loaded?.stats ??
                const DashboardStatsModel(
                  totalCustomers: 0,
                  activeCustomers: 0,
                  expiredCustomers: 0,
                  expiringsoon: 0,
                  subscriberRunRateMargin: 0,
                  cashCollectedThisMonth: 0,
                  monthlyExpenses: 0,
                  netProfit: 0,
                  pendingPayments: 0,
                  pendingPaymentsCount: 0,
                  pendingInstallations: 0,
                  completedInstallations: 0,
                  monthlyInstallationRevenue: 0,
                  monthlyInstallationCost: 0,
                  monthlyInstallationProfit: 0,
                );

            return RefreshIndicator(
              onRefresh: _onRefresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== HEADER + QUICK ACTIONS =====
                    _buildHeader(context, user.name, isAdmin),

                    const SizedBox(height: 24),

                    // ===== NEEDS ATTENTION (admin) =====
                    if (isAdmin && loaded != null) ...[
                      _buildAttentionBar(context, stats),
                    ],

                    // ===== MONEY (admin) =====
                    if (isAdmin) ...[
                      const _SectionTitle('Money this month'),

                      const SizedBox(height: 4),
                      _buildNetProfit(stats),
                      const SizedBox(height: 16),
                      _cardGrid([
                        _StatCard(
                          label: 'Monthly revenue',
                          value: _rs(stats.subscriberRunRateRevenue),
                          note: 'Billed to ${stats.activeCustomers} customers',
                        ),
                        _StatCard(
                          label: 'Vendor cost',
                          value: _rs(stats.subscriberVendorCost),
                          note: 'What you pay for the packages',
                        ),
                        _StatCard(
                          label: 'Margin (revenue minus cost)',
                          value: _rs(stats.subscriberRunRateMargin),
                          valueColor: _kAccent,
                          note: stats.unpricedCustomerCount > 0
                              ? 'Overstated · ${stats.unpricedCustomerCount} of ${stats.activeCustomers} have no package cost'
                              : _marginPercentNote(stats),
                        ),
                        _StatCard(
                          label: 'Collected so far',
                          value: _rs(stats.currentMonthCollected),
                          progress: stats.marginCollectionRate ?? 0,
                          note: _collectionSubtitle(stats),
                        ),
                        _StatCard(
                          label: 'Product sales',
                          value: _rs(stats.monthlyProductSalesProfit),
                          valueColor: _kAccent,
                          note:
                              'Revenue: ${_rs(stats.monthlyProductSalesRevenue)} · ${stats.monthlyProductSalesCount} sales',
                        ),
                      ]),
                      const SizedBox(height: 32),
                    ],

                    // ===== CUSTOMERS =====
                    const _SectionTitle('Customers'),
                    _cardGrid([
                      _StatCard(
                        label: 'Total customers',
                        value: stats.totalCustomers.toString(),
                      ),
                      if (!isAdmin)
                        _StatCard(
                          label: 'Active customers',
                          value: stats.activeCustomers.toString(),
                          valueColor: _kAccent,
                        ),
                      _StatCard(
                        label: 'Expiring in 7 days',
                        value: stats.expiringsoon.toString(),
                        valueColor: AppColors.warningOrange,
                      ),
                      _StatCard(
                        label: 'Expired, not renewed',
                        value: stats.expiredCustomersDueCount.toString(),
                        valueColor: AppColors.errorRed,
                        note: '${stats.expiredCustomers} expired in total',
                      ),
                      if (isAdmin)
                        _StatCard(
                          label: 'Waiting to be paid',
                          value: _rs(stats.pendingThisMonth),
                          valueColor: AppColors.errorRed,
                          note: _pendingSubtitle(stats),
                        ),
                    ]),
                    const SizedBox(height: 32),

                    // ===== INSTALLATIONS (employee) =====
                    if (!isAdmin) ...[
                      _SectionTitle(
                        'Installations',
                        actionLabel: 'Open installations',
                        onAction: () => context.go(RoutePaths.installations),
                      ),
                      _cardGrid([
                        _StatCard(
                          label: 'Pending installations',
                          value: stats.pendingInstallations.toString(),
                          valueColor: AppColors.warningOrange,
                          note: 'Waiting or in progress',
                        ),
                        _StatCard(
                          label: 'Completed installations',
                          value: stats.completedInstallations.toString(),
                          valueColor: _kAccent,
                        ),
                      ]),
                      const SizedBox(height: 32),
                    ],

                    // ===== MY OPEN COMPLAINTS (employee) =====
                    if (!isAdmin) ...[
                      _SectionTitle(
                        'My open complaints',
                        actionLabel: 'See all',
                        onAction: () => context.go(RoutePaths.complaints),
                      ),
                      _buildMyComplaints(context, loaded?.myOpenComplaints),
                      const SizedBox(height: 32),
                    ],

                    // ===== THIS MONTH'S PAY (employee only) =====
                    if (!isAdmin) ...[
                      const _SectionTitle('This month\'s pay'),
                      _TechPaySection(user: user),
                      const SizedBox(height: 32),
                    ],

                    // ===== RENEW SOON (everyone; no money columns) =====
                    _SectionTitle(
                      'Renew soon (next 7 days)',
                      actionLabel: 'See all customers',
                      onAction: () => context.go(RoutePaths.customers),
                    ),
                    _buildExpiringTable(
                      (loaded?.expiringCustomers ?? <CustomerModel>[])
                          .take(5)
                          .toList(),
                    ),
                    const SizedBox(height: 32),

                    // ===== RECENT PAYMENTS (admin) =====
                    if (isAdmin) ...[
                      _SectionTitle(
                        'Recent payments',
                        actionLabel: 'See all payments',
                        onAction: () => context.go(RoutePaths.payments),
                      ),
                      _buildRecentPaymentsTable(
                        (loaded?.recentPayments ?? <PaymentModel>[])
                            .take(5)
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ===== helpers =====
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }

  /// Rs 420,686 style, always the full number so the cards add up.
  String _rs(double amount) {
    final digits = amount.round().toString();
    final withCommas = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return 'Rs $withCommas';
  }

  String _marginPercentNote(DashboardStatsModel s) {
    if (s.subscriberRunRateRevenue <= 0) return 'Revenue minus vendor cost';
    final pct = (s.subscriberRunRateMargin / s.subscriberRunRateRevenue * 100)
        .round();
    return '$pct% of revenue';
  }

  String _collectionSubtitle(DashboardStatsModel stats) {
    if (stats.subscriberRunRateMargin <= 0) {
      return 'Renewals billed to the current month';
    }
    final pct = ((stats.marginCollectionRate ?? 0) * 100).round();
    final realized = _rs(stats.currentMonthMarginCollected);
    final target = _rs(stats.subscriberRunRateMargin);
    if (stats.marginNotYetCollected <= 0) {
      return 'Margin realized $realized, full run rate collected';
    }
    return 'Margin realized $realized of $target · $pct%';
  }

  String _pendingAlertMessage(DashboardStatsModel stats) {
    final clauses = <String>[];
    if (stats.expiredCustomersDueCount > 0) {
      clauses.add(
        '${stats.expiredCustomersDueCount} expired '
        '${stats.expiredCustomersDueCount == 1 ? 'customer has' : 'customers have'} '
        'not renewed this month (${_rs(stats.expiredCustomersDue)})',
      );
    }
    if (stats.currentMonthOutstanding > 0) {
      clauses.add(
        '${_rs(stats.currentMonthOutstanding)} is outstanding on part-paid renewals',
      );
    }
    return '${clauses.join(', and ')}.';
  }

  String _pendingSubtitle(DashboardStatsModel stats) {
    final parts = <String>[];
    if (stats.expiredCustomersDueCount > 0) {
      parts.add(
        '${stats.expiredCustomersDueCount} expired awaiting renewal '
        '(${_rs(stats.expiredCustomersDue)})',
      );
    }
    if (stats.currentMonthOutstanding > 0) {
      parts.add('${_rs(stats.currentMonthOutstanding)} part-paid');
    }
    return parts.isEmpty ? 'Fully collected for this month' : parts.join(' · ');
  }

  /// Cards sit in rows of 4 / 2 / 1 depending on the available width.
  Widget _cardGrid(List<Widget> cards) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 16.0;
        final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
        final width = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((card) => SizedBox(width: width, child: card))
              .toList(),
        );
      },
    );
  }

  // ===== HEADER =====
  // Wide screens: greeting on the left, buttons on the right.
  // Phones and small screens: greeting first, buttons underneath.
  Widget _buildHeader(BuildContext context, String name, bool isAdmin) {
    return LayoutBuilder(
      builder: (context, c) {
        final isWide = c.maxWidth >= 1000;

        final greeting = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Good ${_getGreeting()}, $name',
              style: GoogleFonts.inter(
                fontSize: isWide ? 26 : 22,
                fontWeight: FontWeight.w700,
                color: _kInk,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isAdmin
                  ? 'Here is how your internet business is doing this month.'
                  : 'Here is what needs your attention today.',
              style: GoogleFonts.inter(fontSize: 14, color: _kMuted),
            ),
          ],
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: greeting),
              const SizedBox(width: 16),
              _buildQuickActions(context, isAdmin),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            greeting,
            const SizedBox(height: 16),
            _buildQuickActions(context, isAdmin),
          ],
        );
      },
    );
  }

  // ===== QUICK ACTIONS =====
  Widget _buildQuickActions(BuildContext context, bool isAdmin) {
    final outlined = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 44),
      foregroundColor: _kInk,
      side: const BorderSide(color: Color(0xFFC9CED6)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
    );
    final primary = ElevatedButton.styleFrom(
      minimumSize: const Size(0, 44),
      backgroundColor: _kAccent,
      foregroundColor: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
    );

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (isAdmin)
          OutlinedButton(
            style: outlined,
            onPressed: () => context.go(RoutePaths.addCustomer),
            child: const Text('Add customer'),
          ),
        ElevatedButton(
          style: primary,
          onPressed: () => context.go(RoutePaths.payments),
          child: const Text('Collect payment'),
        ),
        if (isAdmin) ...[
          OutlinedButton(
            style: outlined,
            onPressed: () => context.go(RoutePaths.expenses),
            child: const Text('Add expense'),
          ),
          OutlinedButton(
            style: outlined,
            onPressed: () => context.go(RoutePaths.inventory),
            child: const Text('Add stock'),
          ),
        ] else ...[
          OutlinedButton(
            style: outlined,
            onPressed: () => context.go(RoutePaths.installations),
            child: const Text('Installations'),
          ),
          OutlinedButton(
            style: outlined,
            onPressed: () => context.go(RoutePaths.complaints),
            child: const Text('My complaints'),
          ),
        ],
      ],
    );
  }

  // ===== ONE ATTENTION BAR (replaces the two alert banners) =====
  Widget _buildAttentionBar(BuildContext context, DashboardStatsModel stats) {
    final hasExpiring = stats.expiringsoon > 0;
    final hasPending = stats.pendingThisMonth > 0;
    if (!hasExpiring && !hasPending) return const SizedBox.shrink();

    final lines = <String>[
      if (hasExpiring)
        '${stats.expiringsoon} customers expire in the next 7 days.',
      if (hasPending) _pendingAlertMessage(stats),
    ];
    const brown = Color(0xFF7A3E00);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 32),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF2C98A)),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Needs your attention',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: brown,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lines.join(' '),
                  style: GoogleFonts.inter(fontSize: 14, color: brown),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (hasExpiring)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: brown,
                    side: const BorderSide(color: brown),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.go(RoutePaths.customers),
                  child: const Text('Review expiring'),
                ),
              if (hasPending)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: brown,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.go(
                    stats.expiredCustomersDueCount > 0
                        ? RoutePaths.customers
                        : RoutePaths.payments,
                  ),
                  child: Text(
                    stats.expiredCustomersDueCount > 0
                        ? 'Renew expired'
                        : 'Collect payment',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ===== NET PROFIT (shows the sum; installations and expenses live here) =====
  Widget _buildNetProfit(DashboardStatsModel stats) {
    const soft = Color(0xFFC9D1E3);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _kInk,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Net profit this month',
            style: GoogleFonts.inter(fontSize: 14, color: soft),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _rs(stats.netProfit),
                style: GoogleFonts.inter(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '= margin ${_rs(stats.subscriberRunRateMargin)}'
                ' + installations ${_rs(stats.monthlyInstallationProfit)}'
                ' + product sales ${_rs(stats.monthlyProductSalesProfit)}'
                ' − expenses ${_rs(stats.monthlyExpenses)}',
                style: GoogleFonts.inter(fontSize: 14, color: soft),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===== RENEW SOON TABLE =====
  Widget _buildExpiringTable(List<CustomerModel> customers) {
    if (customers.isEmpty) {
      return _emptyCard('No expiring contracts in the next 7 days.');
    }

    final now = DateTime.now();
    DateTime dueOf(CustomerModel c) =>
        c.nextDueDate ??
        (c.createdAt != null
            ? DateTime(
                c.createdAt!.year,
                c.createdAt!.month + 1,
                c.createdAt!.day,
              )
            : now);

    return ResponsiveTable(
      columns: [
        PremiumDataColumn(label: 'Customer'),
        PremiumDataColumn(label: 'Due Date'),
        PremiumDataColumn(label: 'Days Left'),
        PremiumDataColumn(label: 'Action', width: 0.8),
      ],
      rows: customers.map((customer) {
        final due = dueOf(customer);
        final daysLeft = due.difference(now).inDays;
        return PremiumDataRow(
          cells: [
            Text(
              customer.name,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                color: AppColors.charcoal,
              ),
            ),
            Text('${due.day}/${due.month}/${due.year}'),
            Text(
              daysLeft <= 0 ? 'Today' : '$daysLeft days',
              style: GoogleFonts.inter(
                color: daysLeft <= 3
                    ? AppColors.errorRed
                    : AppColors.warningOrange,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.go(RoutePaths.customers),
              style: TextButton.styleFrom(
                foregroundColor: _kAccent,
                minimumSize: const Size(64, 44),
              ),
              child: Text(
                'Renew',
                style: GoogleFonts.inter(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      }).toList(),
      mobileItemBuilder: (context, index) {
        final customer = customers[index];
        final due = dueOf(customer);
        final daysLeft = due.difference(now).inDays;
        return MobileDashboardCard(
          title: customer.name,
          subtitle: customer.connectionType == 'fiber' ? 'Fiber' : 'Wireless',
          statusBadge: const StatusBadge(
            status: StatusType.expiring,
            label: 'Expiring Soon',
          ),
          details: {
            'Due Date': '${due.day}/${due.month}/${due.year}',
            'Days Left': daysLeft <= 0 ? 'Today' : '$daysLeft days',
          },
          actionButton: TextButton(
            onPressed: () => context.go(RoutePaths.customers),
            style: TextButton.styleFrom(
              backgroundColor: _kAccent.withOpacity(0.08),
              foregroundColor: _kAccent,
              minimumSize: const Size(64, 44),
            ),
            child: const Text('Renew'),
          ),
        );
      },
    );
  }

  // ===== RECENT PAYMENTS TABLE =====
  Widget _buildRecentPaymentsTable(List<PaymentModel> payments) {
    if (payments.isEmpty) return _emptyCard('No recent payments found.');

    String dateOf(PaymentModel p) {
      final d = p.completedDate ?? p.createdAt;
      return d != null ? '${d.day}/${d.month}/${d.year}' : '—';
    }

    return ResponsiveTable(
      columns: [
        PremiumDataColumn(label: 'Customer'),
        PremiumDataColumn(label: 'Method'),
        PremiumDataColumn(label: 'Amount'),
        PremiumDataColumn(label: 'Status', width: 0.8),
        PremiumDataColumn(label: 'Date'),
      ],
      rows: payments.map((payment) {
        final statusType = payment.status == 'paid'
            ? StatusType.completed
            : StatusType.pending;
        return PremiumDataRow(
          cells: [
            Text(
              payment.customerName.isNotEmpty
                  ? payment.customerName
                  : payment.customerId,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                color: AppColors.charcoal,
              ),
            ),
            Text(
              (payment.method != null && payment.method!.isNotEmpty)
                  ? payment.method!
                  : '—',
            ),
            Text(
              _rs(payment.paidAmount > 0 ? payment.paidAmount : payment.amount),
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                color: statusType == StatusType.completed
                    ? AppColors.successGreen
                    : AppColors.warningOrange,
              ),
            ),
            StatusBadge(status: statusType),
            Text(dateOf(payment)),
          ],
        );
      }).toList(),
      mobileItemBuilder: (context, index) {
        final payment = payments[index];
        final statusType = payment.status == 'paid'
            ? StatusType.completed
            : StatusType.pending;
        return MobileDashboardCard(
          title: payment.customerName.isNotEmpty
              ? payment.customerName
              : payment.customerId,
          subtitle: (payment.method != null && payment.method!.isNotEmpty)
              ? payment.method!
              : '—',
          statusBadge: StatusBadge(status: statusType),
          details: {
            'Amount': _rs(
              payment.paidAmount > 0 ? payment.paidAmount : payment.amount,
            ),
            'Date': dateOf(payment),
          },
        );
      },
    );
  }

  // ===== MY OPEN COMPLAINTS (employee) =====
  Widget _buildMyComplaints(
    BuildContext context,
    List<ComplaintEntity>? complaints,
  ) {
    if (complaints == null) {
      return _emptyCard('Complaints could not be loaded right now.');
    }
    if (complaints.isEmpty) {
      return _emptyCard('No open complaints assigned to you. Nice work!');
    }

    final open = complaints
        .where((c) => c.status == ComplaintStatus.open)
        .length;
    final inProgress = complaints.length - open;
    final urgent = complaints
        .where((c) => c.priority == ComplaintPriority.urgent)
        .length;

    Color priorityColor(ComplaintPriority p) {
      switch (p.name) {
        case 'urgent':
          return AppColors.errorRed;
        case 'high':
          return AppColors.warningOrange;
        default:
          return _kMuted;
      }
    }

    String age(DateTime created) {
      final days = DateTime.now().difference(created).inDays;
      if (days <= 0) return 'Today';
      return days == 1 ? '1 day ago' : '$days days ago';
    }

    final shown = complaints.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cardGrid([
          _StatCard(
            label: 'Open',
            value: open.toString(),
            valueColor: _kAccent,
            note: 'Not started yet',
          ),
          _StatCard(
            label: 'In progress',
            value: inProgress.toString(),
            valueColor: AppColors.warningOrange,
          ),
          _StatCard(
            label: 'Urgent',
            value: urgent.toString(),
            valueColor: AppColors.errorRed,
            note: 'Handle these first',
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kBorder),
          ),
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: _kBorder),
                InkWell(
                  onTap: () => context.go(RoutePaths.complaints),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                shown[i].customerName,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  color: _kInk,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${shown[i].type.label} · ${age(shown[i].createdAt)}',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: _kMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          shown[i].priority.label,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: priorityColor(shown[i].priority),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _emptyCard(String text) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            text,
            style: GoogleFonts.inter(color: AppColors.darkGray),
          ),
        ),
      ),
    );
  }
}

// ===== TECH PAY SECTION (non-admin dashboard) =====

class _TechPaySection extends StatefulWidget {
  final UserEntity user;
  const _TechPaySection({required this.user});

  @override
  State<_TechPaySection> createState() => _TechPaySectionState();
}

class _TechPaySectionState extends State<_TechPaySection> {
  late DateTime _month;
  bool _loading = true;
  String? _error;
  double _baseSalary = 0;
  List<EmployeeEarningModel> _earnings = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _load();
  }

  String get _monthKey => BillingCycle.monthKey(_month);

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _loading = true;
      _error = null;
    });
    _load();
  }

  Future<void> _load() async {
    final employeeId = widget.user.employeeId;
    if (employeeId == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait([
        GetIt.I<GetEmployeeBaseSalary>()(employeeId),
        GetIt.I<GetEarningsByEmployeeMonth>()(employeeId, _monthKey),
      ]);
      if (!mounted) return;
      setState(() {
        _baseSalary = results[0] as double;
        _earnings = results[1] as List<EmployeeEarningModel>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _rs(double amount) {
    final digits = amount.round().toString();
    final withCommas = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (m) => ',',
    );
    return 'Rs $withCommas';
  }

  @override
  Widget build(BuildContext context) {
    final employeeId = widget.user.employeeId;

    // ── Not linked ──
    if (employeeId == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.link_off, color: _kMuted, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Your account is not linked to an employee record. '
                'Contact an admin to link it.',
                style: GoogleFonts.inter(fontSize: 14, color: _kMuted),
              ),
            ),
          ],
        ),
      );
    }

    // ── Month selector header ──
    final header = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _shiftMonth(-1),
          tooltip: 'Previous month',
        ),
        Text(
          BillingCycle.formatMonthKey(_monthKey),
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: _kInk,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => _shiftMonth(1),
          tooltip: 'Next month',
        ),
      ],
    );

    if (_loading) {
      return Column(
        children: [
          header,
          const SizedBox(height: 20),
          const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ],
      );
    }

    if (_error != null) {
      return Column(
        children: [
          header,
          const SizedBox(height: 12),
          Text(_error!, style: GoogleFonts.inter(color: AppColors.errorRed)),
        ],
      );
    }

    final earnedEntries = _earnings
        .where((e) => e.status == EarningStatus.earned)
        .toList();
    final installationEarnings =
        earnedEntries.fold<double>(0, (sum, e) => sum + e.amount);
    final total = _baseSalary + installationEarnings;

    // ── Summary cards ──
    final summaryRow = LayoutBuilder(
      builder: (context, c) {
        const gap = 12.0;
        final cols = c.maxWidth >= 560 ? 3 : 1;
        final width = (c.maxWidth - gap * (cols - 1)) / cols;
        final cards = [
          _PayCard(label: 'Base salary', value: _rs(_baseSalary)),
          _PayCard(
            label: 'Installation earnings',
            value: _rs(installationEarnings),
            note: '${earnedEntries.length} installation(s)',
          ),
          _PayCard(
            label: 'Total pay',
            value: _rs(total),
            highlight: true,
          ),
        ];
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((c) => SizedBox(width: width, child: c))
              .toList(),
        );
      },
    );

    // ── Earnings list ──
    Widget earningsList;
    if (earnedEntries.isEmpty) {
      earningsList = Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No installation earnings for this month.',
          style: GoogleFonts.inter(fontSize: 13, color: _kMuted),
        ),
      );
    } else {
      earningsList = Container(
        margin: const EdgeInsets.only(top: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _kBorder),
        ),
        child: Column(
          children: [
            for (var i = 0; i < earnedEntries.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: _kBorder),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            earnedEntries[i].customerName,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              color: _kInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${earnedEntries[i].createdAt.day}/'
                            '${earnedEntries[i].createdAt.month}/'
                            '${earnedEntries[i].createdAt.year}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: _kMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _rs(earnedEntries[i].amount),
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: _kAccent,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 12),
        summaryRow,
        earningsList,
      ],
    );
  }
}

class _PayCard extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final bool highlight;
  const _PayCard({
    required this.label,
    required this.value,
    this.note,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: highlight ? _kAccent : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? _kAccent : _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: highlight ? Colors.white70 : _kMuted,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: highlight ? Colors.white : _kInk,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(
              note!,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: highlight ? Colors.white60 : _kMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ===== small private widgets =====

class _SectionTitle extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SectionTitle(this.text, {this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _kInk,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: _kAccent,
                minimumSize: const Size(0, 44),
              ),
              child: Text(
                actionLabel!,
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final Color? valueColor;
  final double? progress;
  const _StatCard({
    required this.label,
    required this.value,
    this.note,
    this.valueColor,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: 13, color: _kMuted)),
          const SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: valueColor ?? _kInk,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: _kBorder,
                valueColor: const AlwaysStoppedAnimation<Color>(_kAccent),
              ),
            ),
          ],
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note!, style: GoogleFonts.inter(fontSize: 12, color: _kMuted)),
          ],
        ],
      ),
    );
  }
}

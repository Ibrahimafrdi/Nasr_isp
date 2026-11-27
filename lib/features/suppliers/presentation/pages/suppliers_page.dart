import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/core/theme/app_colors.dart';
import 'package:nasr_isp/core/theme/app_theme.dart';
import 'package:nasr_isp/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:nasr_isp/features/suppliers/presentation/bloc/supplier_bloc.dart';
import 'package:nasr_isp/features/suppliers/presentation/bloc/supplier_event.dart';
import 'package:nasr_isp/features/suppliers/presentation/bloc/supplier_state.dart';
import 'package:nasr_isp/features/suppliers/presentation/widgets/add_edit_supplier_dialog.dart';
import 'package:nasr_isp/features/suppliers/presentation/widgets/supplier_card.dart';
import 'package:nasr_isp/shared/utils/responsive.dart';

class SuppliersPage extends StatefulWidget {
  const SuppliersPage({super.key});

  @override
  State<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends State<SuppliersPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _onlyPending = false;

  Color _kTeal = Color(0xFF0F766E);

  final NumberFormat _currency = NumberFormat('#,##0', 'en_US');

  @override
  void initState() {
    super.initState();
    context.read<SupplierBloc>().add(const LoadSuppliersEvent());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final bloc = context.read<SupplierBloc>();
    bloc.add(const LoadSuppliersEvent());
    await bloc.stream
        .firstWhere((s) => s is! SupplierLoading)
        .timeout(const Duration(seconds: 15), onTimeout: () => bloc.state);
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGray),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.mediumGray,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(List<SupplierEntity> suppliers, double width) {
    final purchased = suppliers.fold<double>(
      0,
      (sum, s) => sum + s.totalPurchased,
    );
    final paid = suppliers.fold<double>(0, (sum, s) => sum + s.totalPaid);
    final pending = suppliers.fold<double>(
      0,
      (sum, s) => sum + s.pendingBalance,
    );

    final columns = width >= 1000 ? 4 : 2;
    const gap = 12.0;
    final cardWidth = (width - gap * (columns - 1)) / columns;

    final cards = [
      _buildStatCard(
        title: 'Total Suppliers',
        value: '${suppliers.length}',
        icon: Icons.storefront_outlined,
        color: AppColors.primaryBlue,
      ),
      _buildStatCard(
        title: 'Total Purchased',
        value: 'Rs. ${_currency.format(purchased)}',
        icon: Icons.shopping_bag_outlined,
        color: AppColors.charcoal,
      ),
      _buildStatCard(
        title: 'Total Paid',
        value: 'Rs. ${_currency.format(paid)}',
        icon: Icons.check_circle_outline,
        color: AppTheme.successColor,
      ),
      _buildStatCard(
        title: 'Outstanding Dues',
        value: 'Rs. ${_currency.format(pending)}',
        icon: Icons.pending_actions_outlined,
        color: pending > 0 ? AppTheme.errorColor : AppTheme.successColor,
      ),
    ];

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: cards
          .map((card) => SizedBox(width: cardWidth, child: card))
          .toList(),
    );
  }

  Widget _buildHeader(double width) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Suppliers',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Manage equipment suppliers, purchases and payments.',
          style: TextStyle(
            fontSize: 13,
            height: 1.4,
            color: AppTheme.mediumGray,
          ),
        ),
      ],
    );

    final addButton = ElevatedButton.icon(
      onPressed: () async {
        final newId = await AddEditSupplierDialog.show(context);
        if (newId != null && mounted) {
          context.read<SupplierBloc>().add(const LoadSuppliersEvent());
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: _kTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      icon: const Icon(Icons.add, size: 19),
      label: const Text(
        'Add Supplier',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (width >= 560) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: title),
          const SizedBox(width: 16),
          addButton,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: addButton),
      ],
    );
  }

  Widget _buildSearchAndFilter(double width) {
    final search = TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value.trim()),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search supplier name or phone',
        hintStyle: const TextStyle(fontSize: 13, color: AppTheme.mediumGray),
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                icon: const Icon(Icons.close, size: 18),
              ),
        filled: true,
        fillColor: AppTheme.veryLightGray,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.lightGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: AppTheme.primaryColor, width: 1.3),
        ),
      ),
    );

    final filter = FilterChip(
      avatar: Icon(
        Icons.filter_list,
        size: 17,
        color: _onlyPending ? AppTheme.errorColor : AppTheme.darkGray,
      ),
      label: const Text('Pending only'),
      selected: _onlyPending,
      onSelected: (value) => setState(() => _onlyPending = value),
      showCheckmark: false,
      selectedColor: AppTheme.errorColor.withValues(alpha: 0.10),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: _onlyPending
            ? AppTheme.errorColor.withValues(alpha: 0.45)
            : AppColors.lightGray,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _onlyPending ? AppTheme.errorColor : AppTheme.darkGray,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGray),
      ),
      child: width >= 560
          ? Row(
              children: [
                Expanded(child: search),
                const SizedBox(width: 12),
                filter,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                search,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerLeft, child: filter),
              ],
            ),
    );
  }

  Widget _buildEmptyState({required bool searching}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGray),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              searching ? Icons.search_off : Icons.storefront_outlined,
              color: AppTheme.primaryColor,
              size: 27,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            searching ? 'No matching suppliers' : 'No suppliers yet',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            searching
                ? 'Try another name or phone number, or clear the filters.'
                : 'Add your first supplier to start recording purchases and payments.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppTheme.mediumGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lightGray),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 36, color: AppTheme.errorColor),
          const SizedBox(height: 12),
          const Text(
            'Could not load suppliers',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppTheme.mediumGray),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () =>
                context.read<SupplierBloc>().add(const LoadSuppliersEvent()),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pagePadding = Responsive.pagePaddingFor(
      Responsive.deviceTypeOf(context),
    );

    return Scaffold(
      backgroundColor: AppTheme.veryLightGray,
      body: BlocConsumer<SupplierBloc, SupplierState>(
        listener: (context, state) {
          // If this page is sitting underneath the detail page, let the
          // visible page show the snackbar so it doesn't appear twice.
          if (ModalRoute.of(context)?.isCurrent == false) return;

          if (state is SupplierActionSuccess) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppTheme.successColor,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          } else if (state is SupplierError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppTheme.errorColor,
                  behavior: SnackBarBehavior.floating,
                ),
              );
          }
        },
        builder: (context, state) {
          // The list is cached on every state, so it never goes blank
          // after visiting a detail page.
          final suppliers = state.suppliers;
          final isFirstLoad =
              (state is SupplierLoading || state is SupplierInitial) &&
              suppliers.isEmpty;

          final filtered = suppliers.where((supplier) {
            final query = _searchQuery.toLowerCase();
            final matchesSearch =
                query.isEmpty ||
                supplier.name.toLowerCase().contains(query) ||
                supplier.phone.toLowerCase().contains(query);
            final matchesPending =
                !_onlyPending || supplier.pendingBalance > 0.0001;
            return matchesSearch && matchesPending;
          }).toList();

          return LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth =
                  constraints.maxWidth - pagePadding.horizontal;
              final isDesktop = Responsive.isDesktop(context);

              return RefreshIndicator(
                onRefresh: _refresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: pagePadding,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(contentWidth),
                          const SizedBox(height: 22),
                          _buildStats(suppliers, contentWidth),
                          const SizedBox(height: 20),
                          _buildSearchAndFilter(contentWidth),
                          const SizedBox(height: 16),
                          // Thin bar while refreshing with data on screen.
                          if (state is SupplierLoading && suppliers.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: LinearProgressIndicator(minHeight: 2),
                            ),
                          if (isFirstLoad)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (state is SupplierError && suppliers.isEmpty)
                            _buildErrorState(state.message)
                          else if (filtered.isEmpty)
                            _buildEmptyState(
                              searching:
                                  _searchQuery.isNotEmpty || _onlyPending,
                            )
                          else if (isDesktop && contentWidth >= 760)
                            LayoutBuilder(
                              builder: (context, cardConstraints) {
                                const gap = 16.0;
                                final cardWidth =
                                    (cardConstraints.maxWidth - gap) / 2;
                                return Wrap(
                                  spacing: gap,
                                  runSpacing: gap,
                                  children: filtered
                                      .map(
                                        (supplier) => SizedBox(
                                          width: cardWidth,
                                          child: SupplierCard(
                                            supplier: supplier,
                                            onTap: () => context.go(
                                              '${RoutePaths.suppliers}/${supplier.id}',
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                );
                              },
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final supplier = filtered[index];
                                return SupplierCard(
                                  supplier: supplier,
                                  onTap: () => context.go(
                                    '${RoutePaths.suppliers}/${supplier.id}',
                                  ),
                                );
                              },
                            ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

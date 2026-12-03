import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:nasr_isp/config/service_locator.dart';
import 'package:nasr_isp/core/constants/app_constants.dart';
import 'package:nasr_isp/core/theme/app_colors.dart';
import 'package:nasr_isp/core/utils/utils.dart';
import 'package:nasr_isp/core/utils/input_formatters.dart';
import 'package:nasr_isp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:nasr_isp/features/employees/domain/entities/employee_entity.dart';
import 'package:nasr_isp/features/employees/domain/usecases/get_employees.dart';
import 'package:nasr_isp/features/settings/domain/entities/app_settings_entity.dart';
import 'package:nasr_isp/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:nasr_isp/features/settings/presentation/bloc/user_management_bloc.dart';
import 'package:nasr_isp/features/settings/presentation/widgets/user_table.dart';
import 'package:nasr_isp/features/auth/data/models/user_model.dart';
import 'package:nasr_isp/shared/utils/responsive.dart';
import 'package:nasr_isp/shared/widgets/shared_widgets.dart';
import 'dart:async';

// Colours for the redesigned screen, private to this file.
const Color _kPageBg = Color(0xFFF6F7F9);
const Color _kInk = Color(0xFF14213D);
const Color _kMuted = Color(0xFF5B6472);
const Color _kBorder = Color(0xFFE3E6EB);
const Color _kTeal = Color(0xFF0F766E);

class SettingsPage extends StatelessWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsBloc>(
          create: (context) =>
              getIt<SettingsBloc>()..add(const LoadSettingsEvent()),
        ),
        BlocProvider<UserManagementBloc>(
          create: (context) =>
              getIt<UserManagementBloc>()..add(const LoadUsersEvent()),
        ),
      ],
      child: const SettingsPageContent(),
    );
  }
}

class SettingsPageContent extends StatefulWidget {
  const SettingsPageContent({Key? key}) : super(key: key);

  @override
  State<SettingsPageContent> createState() => _SettingsPageContentState();
}

class _SettingsPageContentState extends State<SettingsPageContent>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _generalFormKey = GlobalKey<FormState>();

  // Text Controllers for App Settings
  final _companyNameController = TextEditingController();
  final _companyAddressController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _companyEmailController = TextEditingController();
  final _currencySymbolController = TextEditingController();
  final _dueReminderDaysController = TextEditingController();
  final _lateFeeAmountController = TextEditingController();
  final _invoicePrefixController = TextEditingController();

  bool _isSettingsInitialized = false;
  List<EmployeeEntity> _employees = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    try {
      final list = await getIt<GetEmployees>()();
      if (mounted) setState(() => _employees = list);
    } catch (_) {}
  }

  String _getEmployeeName(String? employeeId) {
    if (employeeId == null || employeeId.isEmpty) return 'Not linked';
    for (final e in _employees) {
      if (e.id == employeeId) return e.name;
    }
    return employeeId;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _companyNameController.dispose();
    _companyAddressController.dispose();
    _companyPhoneController.dispose();
    _companyEmailController.dispose();
    _currencySymbolController.dispose();
    _dueReminderDaysController.dispose();
    _lateFeeAmountController.dispose();
    _invoicePrefixController.dispose();
    super.dispose();
  }

  void _initSettingsFields(AppSettingsEntity settings) {
    if (_isSettingsInitialized) return;
    _companyNameController.text = settings.companyName;
    _companyAddressController.text = settings.companyAddress;
    _companyPhoneController.text = settings.companyPhone;
    _companyEmailController.text = settings.companyEmail;
    _currencySymbolController.text = settings.currencySymbol;
    _dueReminderDaysController.text = settings.dueReminderDays.toString();
    _lateFeeAmountController.text = settings.lateFeeAmount.toString();
    _invoicePrefixController.text = settings.invoicePrefix;
    _isSettingsInitialized = true;
  }

  void _saveSettings(BuildContext context) {
    if (!(_generalFormKey.currentState?.validate() ?? false)) return;

    final updatedSettings = AppSettingsEntity(
      companyName: _companyNameController.text.trim(),
      companyAddress: _companyAddressController.text.trim(),
      companyPhone: _companyPhoneController.text.trim(),
      companyEmail: _companyEmailController.text.trim(),
      currencySymbol: _currencySymbolController.text.trim(),
      dueReminderDays:
          int.tryParse(_dueReminderDaysController.text.trim()) ?? 5,
      lateFeeAmount:
          double.tryParse(_lateFeeAmountController.text.trim()) ?? 0.0,
      invoicePrefix: _invoicePrefixController.text.trim(),
    );

    context.read<SettingsBloc>().add(SaveSettingsEvent(updatedSettings));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      body: MultiBlocListener(
        listeners: [
          BlocListener<SettingsBloc, SettingsState>(
            listener: (context, state) {
              if (state is SettingsLoaded) {
                _initSettingsFields(state.settings);
              } else if (state is SettingsSaved) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('App Settings saved successfully.'),
                    backgroundColor: AppColors.successGreen,
                  ),
                );
              } else if (state is SettingsError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.errorRed,
                  ),
                );
              }
            },
          ),
          BlocListener<UserManagementBloc, UserManagementState>(
            listener: (context, state) {
              if (state is UserManagementSuccess) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.successGreen,
                  ),
                );
              } else if (state is UserManagementError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: AppColors.errorRed,
                  ),
                );
              } else if (state is UserManagementUserCreatedNeedsReauth) {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (dCtx) => AlertDialog(
                    title: const Text('User Created'),
                    content: Text(state.message),
                    actions: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(dCtx);
                          context.read<AuthBloc>().add(const LogoutEvent());
                          context.go(RoutePaths.login);
                        },
                        child: const Text('Log In Again'),
                      ),
                    ],
                  ),
                );
              }
            },
          ),
        ],
        child: SingleChildScrollView(
          padding: Responsive.pagePaddingFor(Responsive.deviceTypeOf(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Settings',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: _kInk,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Company details, billing rules, and who can sign in.',
                style: TextStyle(fontSize: 14, color: _kMuted),
              ),
              const SizedBox(height: 20),
              // Text-only tabs
              Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: _kBorder)),
                ),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  indicatorColor: _kTeal,
                  indicatorWeight: 3,
                  labelColor: _kTeal,
                  unselectedLabelColor: _kMuted,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                  ),
                  tabs: const [
                    Tab(text: 'General'),
                    Tab(text: 'Users'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Tab Body Area
              AnimatedBuilder(
                animation: _tabController,
                builder: (context, _) {
                  return IndexedStack(
                    index: _tabController.index,
                    children: [_buildGeneralTab(), _buildUserManagementTab()],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// White card with a title, used for both groups of settings.
  Widget _sectionCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _kInk,
            ),
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    );
  }

  /// Two fields side by side on wide screens, stacked on narrow ones.
  Widget _pair(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 700) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 24),
              Expanded(child: second),
            ],
          );
        }
        return Column(children: [first, const SizedBox(height: 20), second]);
      },
    );
  }

  Widget _buildGeneralTab() {
    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        if (state is SettingsLoading || state is SettingsInitial) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(48.0),
              child: LoadingWidget(message: 'Loading App Settings...'),
            ),
          );
        }

        final isSaving = state is SettingsSaving;

        return Form(
          key: _generalFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionCard('Company information', [
                _pair(
                  AppFormField(
                    label: 'Company Name',
                    controller: _companyNameController,
                    isRequired: true,
                    validator: (val) =>
                        ValidationUtils.validateRequired(val, 'Company Name'),
                  ),
                  AppFormField(
                    label: 'Helpline / Phone',
                    controller: _companyPhoneController,
                    isRequired: true,
                    keyboardType: TextInputType.phone,
                    validator: (val) =>
                        ValidationUtils.validateRequired(val, 'Helpline'),
                  ),
                ),
                const SizedBox(height: 20),
                _pair(
                  AppFormField(
                    label: 'Support Email',
                    controller: _companyEmailController,
                    isRequired: true,
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) => ValidationUtils.validateEmail(val),
                  ),
                  AppFormField(
                    label: 'Company Address',
                    controller: _companyAddressController,
                    isRequired: true,
                    validator: (val) =>
                        ValidationUtils.validateRequired(val, 'Address'),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              _sectionCard('Billing rules', [
                _pair(
                  AppFormField(
                    label: 'Currency Symbol',
                    controller: _currencySymbolController,
                    isRequired: true,
                    validator: (val) =>
                        ValidationUtils.validateRequired(val, 'Currency'),
                  ),
                  AppFormField(
                    label: 'Due Reminder (Days before)',
                    controller: _dueReminderDaysController,
                    isRequired: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: AppInputFormatters.integer,
                    validator: (val) => ValidationUtils.validateInteger(
                      val,
                      fieldName: 'Reminder Days',
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _pair(
                  AppFormField(
                    label: 'Late Fee Amount',
                    controller: _lateFeeAmountController,
                    isRequired: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: AppInputFormatters.decimal,
                    validator: (val) => ValidationUtils.validateAmount(
                      val,
                      fieldName: 'Late Fee',
                      allowZero: true,
                    ),
                  ),
                  AppFormField(
                    label: 'Invoice Number Prefix',
                    controller: _invoicePrefixController,
                    isRequired: true,
                    validator: (val) =>
                        ValidationUtils.validateRequired(val, 'Invoice Prefix'),
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              // Save button — full-width on mobile, right-aligned on desktop
              Padding(
                padding: const EdgeInsets.only(bottom: 24.0),
                child: ResponsiveBuilder(
                  builder: (context, deviceType) {
                    final button = ElevatedButton.icon(
                      onPressed: isSaving ? null : () => _saveSettings(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kTeal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.save_rounded, size: 18),
                      label: Text(
                        isSaving ? 'Saving settings...' : 'Save settings',
                      ),
                    );
                    if (deviceType == DeviceType.mobile) {
                      return SizedBox(width: double.infinity, child: button);
                    }
                    return Align(
                      alignment: Alignment.centerRight,
                      child: button,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUserManagementTab() {
    return BlocBuilder<UserManagementBloc, UserManagementState>(
      builder: (context, state) {
        if (state is UserManagementLoading || state is UserManagementInitial) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(48.0),
              child: LoadingWidget(message: 'Loading Users...'),
            ),
          );
        }

        final authState = context.watch<AuthBloc>().state;
        final currentUser = authState is AuthAuthenticated
            ? authState.user
            : null;

        List<UserModel> users = [];
        if (state is UserManagementLoaded) {
          users = state.users;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Who can sign in',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: _kInk,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () => _showAddUserDialog(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kTeal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add user'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (users.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(48),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _kBorder),
                ),
                child: const Center(
                  child: Text('No auth users found in system.'),
                ),
              )
            else
              ResponsiveSwitcher(
                mobile: _buildUserCardList(context, users, currentUser),
                desktop: UserTable(
                  users: users,
                  currentUserId: currentUser?.id,
                  getEmployeeName: _getEmployeeName,
                  onRoleChanged: (user, newRole) =>
                      _confirmRoleChange(context, user, newRole),
                  onEditEmployee: (user) =>
                      _showEditUserEmployeeDialog(context, user),
                  onStatusChanged: (user, newActive) =>
                      _confirmStatusToggle(context, user, newActive),
                ),
              ),
            const SizedBox(height: 12),
            const Text(
              'You cannot change your own role or switch yourself off.',
              style: TextStyle(fontSize: 13, color: _kMuted),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUserCardList(
    BuildContext context,
    List<UserModel> users,
    UserModel? currentUser,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: users.map((user) {
        final isSelf = currentUser?.id == user.id;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.lightGray),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          user.email,
                          style: const TextStyle(
                            color: AppColors.darkGray,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: user.isActive
                              ? AppColors.successGreen
                              : AppColors.errorRed,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        user.isActive ? 'Active' : 'Inactive',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: user.role == 'admin' ? 'admin' : 'employee',
                        items: const [
                          DropdownMenuItem(
                            value: 'admin',
                            child: Text('Admin'),
                          ),
                          DropdownMenuItem(
                            value: 'employee',
                            child: Text('Employee'),
                          ),
                        ],
                        onChanged: isSelf
                            ? null // Disable changing your own role
                            : (newRole) {
                                if (newRole != null && newRole != user.role) {
                                  _confirmRoleChange(context, user, newRole);
                                }
                              },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: user.isActive,
                    activeThumbColor: AppColors.successGreen,
                    onChanged: isSelf
                        ? null // Disable self deactivation
                        : (value) => _confirmStatusToggle(context, user, value),
                  ),
                ],
              ),
              if (user.role == 'employee') ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Employee: ${_getEmployeeName(user.employeeId)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: user.employeeId == null ? _kMuted : _kInk,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          _showEditUserEmployeeDialog(context, user),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Link'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _confirmRoleChange(
    BuildContext context,
    UserModel user,
    String newRole,
  ) async {
    final roleLabel = newRole == 'admin' ? 'Admin' : 'Employee';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => ConfirmationDialog(
        title: 'Change Role',
        message: 'Change ${user.name}\'s role to $roleLabel?',
        confirmLabel: 'Change Role',
        onConfirm: () => Navigator.pop(dCtx, true),
        onCancel: () => Navigator.pop(dCtx, false),
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<UserManagementBloc>().add(
        UpdateUserRoleEvent(uid: user.id, role: newRole),
      );
    }
  }

  Future<void> _confirmStatusToggle(
    BuildContext context,
    UserModel user,
    bool newActive,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dCtx) => ConfirmationDialog(
        title: newActive ? 'Activate User' : 'Deactivate User',
        message: newActive
            ? 'Reactivate ${user.name}\'s account? They will regain access to the system.'
            : 'Deactivate ${user.name}\'s account? They will immediately lose access to the system.',
        confirmLabel: newActive ? 'Activate' : 'Deactivate',
        isDestructive: !newActive,
        onConfirm: () => Navigator.pop(dCtx, true),
        onCancel: () => Navigator.pop(dCtx, false),
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<UserManagementBloc>().add(
        ToggleUserStatusEvent(uid: user.id, isActive: newActive),
      );
    }
  }

  void _showEditUserEmployeeDialog(BuildContext context, UserModel user) {
    String? selectedEmployeeId = user.employeeId;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (stContext, setState) {
            Future<void> submit() async {
              setState(() => isSaving = true);
              final bloc = context.read<UserManagementBloc>();
              bloc.add(
                UpdateUserEmployeeEvent(
                  uid: user.id,
                  employeeId: selectedEmployeeId,
                ),
              );
              try {
                await bloc.stream
                    .firstWhere(
                      (s) =>
                          s is UserManagementSuccess ||
                          s is UserManagementError,
                    )
                    .timeout(const Duration(seconds: 20));
              } catch (_) {}
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
            }

            return AlertDialog(
              title: Text('Link Employee · ${user.name}'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: SizedBox(
                  width: double.maxFinite,
                  child: DropdownButtonFormField<String?>(
                  value: _employees.any((e) => e.id == selectedEmployeeId)
                      ? selectedEmployeeId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Technician / Employee',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Not linked'),
                    ),
                    ..._employees.map(
                      (e) => DropdownMenuItem<String?>(
                        value: e.id,
                        child: Text(e.name),
                      ),
                    ),
                  ],
                  onChanged: isSaving
                      ? null
                      : (val) => setState(() => selectedEmployeeId = val),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kTeal,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSaving ? null : submit,
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddUserDialog(BuildContext context) {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'employee';
    String? selectedEmployeeId;
    final formKey = GlobalKey<FormState>();
    final isMobileDialog = Responsive.isMobile(context);
    bool isSaving = false;

    showDialog(
      context: context,
      useSafeArea: !isMobileDialog,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (stContext, setState) {
            Future<void> submit() async {
              if (formKey.currentState?.validate() ?? false) {
                setState(() => isSaving = true);
                final bloc = context.read<UserManagementBloc>();
                bloc.add(
                  CreateUserEvent(
                    name: nameController.text.trim(),
                    email: emailController.text.trim(),
                    password: passwordController.text,
                    role: selectedRole,
                    employeeId:
                        selectedRole == 'employee' ? selectedEmployeeId : null,
                  ),
                );

                final UserManagementState result;
                try {
                  result = await bloc.stream
                      .firstWhere(
                        (s) =>
                            s is UserManagementSuccess ||
                            s is UserManagementError,
                      )
                      .timeout(const Duration(seconds: 40));
                } on TimeoutException {
                  if (!dialogContext.mounted) return;
                  setState(() => isSaving = false);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Timed out creating the user. Please try again.',
                      ),
                    ),
                  );
                  return;
                }

                if (!dialogContext.mounted) return;

                if (result is UserManagementError) {
                  // Page-level listener already surfaces the error via a
                  // SnackBar; keep this dialog open so the admin can retry.
                  setState(() => isSaving = false);
                  return;
                }

                // Success — the page-level listener will show the "log back
                // in" dialog, so just close this one.
                Navigator.pop(dialogContext);
              }
            }

            final formContent = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppFormField(
                  label: 'Name',
                  controller: nameController,
                  isRequired: true,
                  validator: (val) =>
                      ValidationUtils.validateRequired(val, 'Name'),
                ),
                const SizedBox(height: 16),
                AppFormField(
                  label: 'Email',
                  controller: emailController,
                  isRequired: true,
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) => ValidationUtils.validateEmail(val),
                ),
                const SizedBox(height: 16),
                AppFormField(
                  label: 'Password',
                  controller: passwordController,
                  isRequired: true,
                  isPassword: true,
                  validator: (val) => ValidationUtils.validatePassword(val),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Role',
                    style: Theme.of(dialogContext).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    DropdownMenuItem(
                      value: 'employee',
                      child: Text('Employee'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        selectedRole = val;
                        if (val != 'employee') selectedEmployeeId = null;
                      });
                    }
                  },
                ),
                if (selectedRole == 'employee') ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Link Employee',
                      style: Theme.of(dialogContext).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    value: selectedEmployeeId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Not linked'),
                      ),
                      ..._employees.map(
                        (e) => DropdownMenuItem<String?>(
                          value: e.id,
                          child: Text(e.name),
                        ),
                      ),
                    ],
                    onChanged: (val) =>
                        setState(() => selectedEmployeeId = val),
                  ),
                ],
              ],
            );

            final createButtonChild = isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.white,
                      ),
                    ),
                  )
                : const Text('Create User');

            if (isMobileDialog) {
              return Dialog.fullscreen(
                child: Scaffold(
                  appBar: AppBar(
                    title: const Text('Add User Account'),
                    leading: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: isSaving
                          ? null
                          : () => Navigator.pop(dialogContext),
                    ),
                  ),
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(key: formKey, child: formContent),
                  ),
                  bottomNavigationBar: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ElevatedButton(
                        onPressed: isSaving ? null : submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: AppColors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: createButtonChild,
                      ),
                    ),
                  ),
                ),
              );
            }

            return AlertDialog(
              title: const Text('Add User Account'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SizedBox(
                  width: double.maxFinite,
                  child: Form(
                    key: formKey,
                    child: SingleChildScrollView(child: formContent),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: AppColors.white,
                  ),
                  onPressed: isSaving ? null : submit,
                  child: createButtonChild,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

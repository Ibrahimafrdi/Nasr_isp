import 'package:nasr_isp/features/suppliers/presentation/bloc/supplier_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:nasr_isp/firebase_options.dart';
import 'package:nasr_isp/config/router.dart';
import 'package:nasr_isp/config/service_locator.dart';
import 'package:nasr_isp/core/theme/app_theme.dart';
import 'package:nasr_isp/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:nasr_isp/features/customers/presentation/bloc/customers_bloc.dart';
import 'package:nasr_isp/features/packages/presentation/bloc/packages_bloc.dart';
import 'package:nasr_isp/features/packages/presentation/bloc/packages_event.dart';
import 'package:nasr_isp/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:nasr_isp/features/employees/presentation/bloc/employees_bloc.dart';
import 'package:nasr_isp/features/expenses/presentation/bloc/expenses_bloc.dart';
import 'package:nasr_isp/features/installations/presentation/bloc/installations_bloc.dart';
import 'package:nasr_isp/features/complaints/presentation/bloc/complaint_bloc.dart';
import 'package:nasr_isp/features/payments/presentation/bloc/payments_bloc.dart';
import 'package:nasr_isp/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:nasr_isp/features/settings/presentation/bloc/settings_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  setupServiceLocator();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthBloc _authBloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = getIt<AuthBloc>();
    _router = createAppRouter(_authBloc);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: _authBloc),
        BlocProvider<DashboardBloc>.value(value: getIt<DashboardBloc>()),
        BlocProvider<CustomersBloc>.value(value: getIt<CustomersBloc>()),
        BlocProvider<PackagesBloc>.value(value: getIt<PackagesBloc>()),
        BlocProvider<PaymentsBloc>.value(value: getIt<PaymentsBloc>()),
        BlocProvider<ExpensesBloc>.value(value: getIt<ExpensesBloc>()),
        BlocProvider<ReportsBloc>.value(value: getIt<ReportsBloc>()),
        BlocProvider<EmployeeBloc>(create: (_) => getIt<EmployeeBloc>()),
        BlocProvider<InstallationBloc>(
          create: (_) => getIt<InstallationBloc>(),
        ),
        BlocProvider<ComplaintBloc>(
          create: (_) => getIt<ComplaintBloc>(),
        ),
        BlocProvider<SettingsBloc>(create: (_) => getIt<SettingsBloc>()),
        BlocProvider<SupplierBloc>(create: (_) => getIt<SupplierBloc>()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (prev, curr) =>
            prev is! AuthAuthenticated && curr is AuthAuthenticated,
        listener: (context, state) {
          if (state is AuthAuthenticated && state.user.isActive) {
            context.read<PackagesBloc>().add(const LoadPackagesEvent());
          }
        },
        child: MaterialApp.router(
          title: 'NASR ISP Management',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,

          themeMode: ThemeMode.light,
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
          // Caps the layout on ultra-wide displays. Breakpoint decisions
          // live in `shared/utils/responsive.dart`, not here.
          builder: (context, child) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1920),
              child: child!,
            ),
          ),
        ),
      ),
    );
  }
}

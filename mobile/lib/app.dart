import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'blocs/auth_cubit.dart';
import 'blocs/building_cubit.dart';
import 'blocs/settings_cubit.dart';
import 'data/api_service.dart';
import 'data/mqtt_service.dart';
import 'data/storage_service.dart';
import 'features/alerts/alerts_page.dart';
import 'features/login/login_page.dart';
import 'features/login/verify_email_page.dart';
import 'services/auth_service.dart';
import 'features/maintenance/maintenance_reports_page.dart';
import 'features/schedules/schedules_page.dart';
import 'features/shell/app_shell.dart';
import 'models/app_settings.dart';
import 'theme.dart';
import 'widgets/success_dialog.dart';

/// Root widget: owns services + cubits, switches between Login
/// and the app shell based on [AuthCubit] state, and applies
/// drawer settings (mode / broker / API / refresh / density /
/// motion) at runtime whenever [SettingsCubit] changes.
class CampusIqApp extends StatefulWidget {
  const CampusIqApp({super.key, required this.storage, this.authService});

  final StorageService storage;
  final AuthService? authService;

  @override
  State<CampusIqApp> createState() => _CampusIqAppState();
}

class _CampusIqAppState extends State<CampusIqApp> {
  late final ApiService _api;
  late final SettingsCubit _settingsCubit;
  late final AuthCubit _authCubit;
  late final BuildingCubit _buildingCubit;

  @override
  void initState() {
    super.initState();
    _settingsCubit = SettingsCubit(widget.storage);
    _api = ApiService(tokenProvider: () => widget.storage.token)
      ..setBaseUrl(_settingsCubit.state.apiBaseUrl);
    _authCubit = AuthCubit(
      widget.storage,
      _api,
      modeProvider: () => _settingsCubit.state.mode,
      authService: widget.authService,
    )..restoreSession();
    _buildingCubit = BuildingCubit(
      widget.storage,
      _api,
      MqttService(),
      _settingsCubit.state,
    )..start();
  }

  @override
  void dispose() {
    _buildingCubit.close();
    _authCubit.close();
    _settingsCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<StorageService>.value(value: widget.storage),
        RepositoryProvider<ApiService>.value(value: _api),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: _settingsCubit),
          BlocProvider<AuthCubit>.value(value: _authCubit),
          BlocProvider<BuildingCubit>.value(value: _buildingCubit),
        ],
        child: BlocConsumer<SettingsCubit, AppSettings>(
          // Reconfigure the data layer only when data-related
          // settings change (not for density/motion toggles).
          listenWhen: (a, b) =>
              a.mode != b.mode ||
              a.brokerUrl != b.brokerUrl ||
              a.brokerUsername != b.brokerUsername ||
              a.brokerPassword != b.brokerPassword ||
              a.apiBaseUrl != b.apiBaseUrl ||
              a.refreshSeconds != b.refreshSeconds,
          listener: (context, settings) =>
              _buildingCubit.applySettings(settings),
          builder: (context, settings) {
            return MaterialApp(
              title: 'CampusIQ',
              locale: Locale(settings.language),
              supportedLocales: const [
                Locale('en'),
                Locale('ar'),
                Locale('fr'),
                Locale('de'),
                Locale('es'),
                Locale('tr'),
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              debugShowCheckedModeBanner: false,
              // Named routes table, like the sections example.
              routes: {
                '/alerts': (_) => const AlertsPage(),
                '/schedules': (_) => const SchedulesPage(),
                '/maintenance': (_) => const MaintenanceReportsPage(),
              },
              theme: buildAppTheme(compact: settings.compactDensity),
              builder: (context, child) {
                // Reduce-motion setting: kill animations app-wide.
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(
                    disableAnimations:
                        settings.reduceMotion || media.disableAnimations,
                  ),
                  // Direction follows the language: Arabic RTL,
                  // English/French/German/Spanish/Turkish LTR.
                  child: Directionality(
                    textDirection: settings.language == 'ar'
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: child ?? const SizedBox.shrink(),
                  ),
                );
              },
              home: BlocListener<AuthCubit, AuthState>(
                // Centered success dialog ('Sign up
                // successfully' / 'Login successful') in the
                // middle of the login / OTP screen, BEFORE
                // entering the account. Continue enters.
                listenWhen: (a, b) =>
                    b.successMessage != null &&
                    a.successMessage != b.successMessage,
                listener: (context, state) {
                  showSuccessDialog(
                    context,
                    message: state.successMessage!,
                    onContinue: () =>
                        context.read<AuthCubit>().confirmSuccess(),
                  );
                },
                child: BlocBuilder<AuthCubit, AuthState>(
                  buildWhen: (a, b) => a.status != b.status,
                  builder: (context, state) {
                    return switch (state.status) {
                      AuthStatus.unknown => const Scaffold(
                          body: Center(child: CircularProgressIndicator()),
                        ),
                      AuthStatus.signedIn => const AppShell(),
                      AuthStatus.needsOtpVerification ||
                      AuthStatus.verifyingOtp =>
                        const VerifyEmailPage(),
                      _ => const LoginPage(),
                    };
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

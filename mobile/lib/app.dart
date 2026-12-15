import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'blocs/auth_cubit.dart';
import 'blocs/building_cubit.dart';
import 'data/api_service.dart';
import 'data/mqtt_service.dart';
import 'data/storage_service.dart';
import 'features/login/login_page.dart';
import 'features/shell/app_shell.dart';
import 'theme.dart';

/// Root widget: provides services + cubits, switches between
/// Login and the app shell based on [AuthCubit] state.
class CampusIqApp extends StatelessWidget {
  const CampusIqApp({super.key, required this.storage});

  final StorageService storage;

  @override
  Widget build(BuildContext context) {
    final api = ApiService(tokenProvider: () => storage.token);
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<StorageService>.value(value: storage),
        RepositoryProvider<ApiService>.value(value: api),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => AuthCubit(storage, api)..restoreSession(),
          ),
          BlocProvider(
            create: (_) =>
                BuildingCubit(storage, api, MqttService())..start(),
          ),
        ],
        child: MaterialApp(
          title: 'CampusIQ',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (a, b) => a.status != b.status,
            builder: (context, state) {
              return switch (state.status) {
                AuthStatus.unknown => const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  ),
                AuthStatus.signedIn => const AppShell(),
                _ => const LoginPage(),
              };
            },
          ),
        ),
      ),
    );
  }
}

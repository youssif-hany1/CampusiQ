import 'package:campusiq_mobile/blocs/auth_cubit.dart';
import 'package:campusiq_mobile/data/api_service.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/features/login/create_account_page.dart';
import 'package:campusiq_mobile/features/login/verify_email_page.dart';
import 'package:campusiq_mobile/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Fake Supabase: sign-up succeeds and needs the OTP code.
class _FakeAuthService extends AuthService {
  @override
  bool get isAvailable => true;

  @override
  Stream<AppUser?> get authChanges => const Stream.empty();

  @override
  AppUser? get currentUser => null;

  @override
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      RegisterResult(email: email.trim());
}

void main() {
  late AuthCubit cubit;

  setUpAll(() async {
    Hive.init('build/test_hive_create_account');
    for (final box in ['session', 'settings', 'schedules', 'cache']) {
      if (!Hive.isBoxOpen(box)) await Hive.openBox(box);
    }
  });

  setUp(() {
    cubit = AuthCubit(
      StorageService(),
      ApiService(tokenProvider: () => null),
      authService: _FakeAuthService(),
    )..restoreSession();
  });

  tearDown(() => cubit.close());

  testWidgets(
      'Create Account tap reveals the OTP screen (not hidden '
      'under the pushed page)', (tester) async {
    // Mirror lib/app.dart: the root swaps home by auth status,
    // and Create Account is pushed on top of the login page.
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthCubit>.value(
          value: cubit,
          child: BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (a, b) => a.status != b.status,
            builder: (context, state) {
              if (state.status == AuthStatus.needsOtpVerification) {
                return const VerifyEmailPage();
              }
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => BlocProvider<AuthCubit>.value(
                          value: cubit,
                          child: const CreateAccountPage(),
                        ),
                      ),
                    ),
                    child: const Text('New here? Create Account'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('New here? Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account.'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test User');
    await tester.enterText(fields.at(1), 'test@example.com');
    await tester.enterText(fields.at(2), 'secret1');
    await tester.enterText(fields.at(3), 'secret1');

    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    // OTP screen visible: code field, verify button, resend
    // with the countdown already running.
    expect(find.text('Create your account.'), findsNothing);
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.text('Verify code'), findsOneWidget);
    expect(find.textContaining('Resend code ('), findsOneWidget);
  });
}

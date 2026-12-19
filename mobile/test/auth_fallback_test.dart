import 'package:campusiq_mobile/blocs/auth_cubit.dart';
import 'package:campusiq_mobile/data/api_service.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/features/login/verify_email_page.dart';
import 'package:campusiq_mobile/services/auth_service.dart';
import 'package:campusiq_mobile/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AuthService without Supabase config', () {
    test('default config is wired but unavailable before init', () {
      final service = AuthService();
      expect(service.isConfigured, isTrue);
      expect(service.isAvailable, isFalse);
      expect(service.currentUser, isNull);
    });

    test('init with empty config falls back instead of crashing', () async {
      final service = AuthService(url: '', anonKey: '');
      expect(await service.init(), isFalse);
      expect(service.isAvailable, isFalse);
    });

    test('a filled config counts as configured (not initialized)', () {
      final service =
          AuthService(url: 'https://example.supabase.co', anonKey: 'anon');
      expect(service.isConfigured, isTrue);
      expect(service.isAvailable, isFalse);
    });

    test('friendlyError maps unknown errors to a safe message', () {
      expect(AuthService.friendlyError(Exception('boom')),
          'Sign-in failed. Please try again.');
    });

    test('friendlyError maps Supabase auth errors', () {
      expect(
        AuthService.friendlyError(
            const AuthException('Invalid login credentials')),
        'Wrong email or password.',
      );
      expect(
        AuthService.friendlyError(
            const AuthException('User already registered')),
        'This email already has an account. Sign in instead.',
      );
      expect(
        AuthService.friendlyError(
            const AuthException('Token has expired or is invalid')),
        'Invalid or expired code. Try again.',
      );
      expect(
        AuthService.isEmailNotConfirmed(
            const AuthException('Email not confirmed')),
        isTrue,
      );
    });
  });

  group('OTP code validator', () {
    test('accepts exactly 6 digits', () {
      expect(Validators.otp('123456'), isNull);
      expect(Validators.otp(' 123456 '), isNull);
    });

    test('rejects empty, short, long and non-digit codes', () {
      expect(Validators.otp(''), isNotNull);
      expect(Validators.otp(null), isNotNull);
      expect(Validators.otp('12345'), isNotNull);
      expect(Validators.otp('1234567'), isNotNull);
      expect(Validators.otp('12a456'), isNotNull);
    });
  });

  group('AuthCubit demo fallback (no Supabase)', () {
    late StorageService storage;
    late AuthCubit cubit;

    setUpAll(() async {
      Hive.init('build/test_hive_auth');
      for (final box in ['session', 'settings', 'schedules', 'cache']) {
        if (!Hive.isBoxOpen(box)) await Hive.openBox(box);
      }
      storage = StorageService();
    });

    setUp(() {
      cubit = AuthCubit(storage, ApiService(tokenProvider: () => null));
    });

    tearDown(() => cubit.close());

    test('register explains Supabase is not set up', () async {
      await cubit.register(
          name: 'Test User', email: 'a@b.com', password: 'secret1');
      expect(cubit.state.status, AuthStatus.error);
      expect(cubit.state.errorMessage, contains('Supabase is not set up'));
    });

    test('google sign-in explains Supabase is not set up', () async {
      await cubit.loginWithGoogle();
      expect(cubit.state.status, AuthStatus.error);
      expect(cubit.state.errorMessage, contains('Supabase is not set up'));
    });

    test('demo login still works and keeps AD identity', () async {
      await cubit.login(
          email: 'admin@banha.edu.eg', password: 'secret1', remember: true);
      // Centered success dialog first; Continue enters.
      expect(cubit.state.successMessage, 'Login successful');
      cubit.confirmSuccess();
      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.name, 'Administrator');
      expect(cubit.state.photoUrl, isNull);
      expect(cubit.state.supabaseAvailable, isFalse);
    });

    testWidgets('OTP screen validates the code before submitting',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AuthCubit>.value(
            value: cubit,
            child: const VerifyEmailPage(),
          ),
        ),
      );
      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text('Verify code'), findsOneWidget);
      // Resend starts on its 30-second countdown.
      expect(find.textContaining('Resend code ('), findsOneWidget);

      // Empty code: validation error, no submit.
      await tester.tap(find.text('Verify code'));
      await tester.pump();
      expect(find.text('Enter the 6-digit code'), findsOneWidget);

      // Letters are filtered out; only digits stay.
      await tester.enterText(find.byType(TextFormField), '12a45');
      await tester.pump();
      expect(find.text('1245'), findsOneWidget);
    });
  });

  group('UserAvatar', () {
    testWidgets('shows AD initials without a photo', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: UserAvatar()),
      ));
      expect(find.text('AD'), findsOneWidget);
    });

    testWidgets('shows initials from a real name', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: UserAvatar(name: 'Mona Ali')),
      ));
      expect(find.text('MA'), findsOneWidget);
    });

    testWidgets('shows the Google photo instead of initials', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: UserAvatar(
            name: 'Mona Ali',
            photoUrl: 'https://example.com/photo.png',
          ),
        ),
      ));
      expect(find.text('MA'), findsNothing);
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
      expect(avatar.backgroundImage, isA<NetworkImage>());
    });
  });
}

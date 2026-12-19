import 'package:campusiq_mobile/blocs/auth_cubit.dart';
import 'package:campusiq_mobile/data/api_service.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/services/auth_service.dart';
import 'package:campusiq_mobile/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  group('AuthService without Firebase config', () {
    test('is unavailable and has no current user', () {
      final service = AuthService();
      expect(service.isAvailable, isFalse);
      expect(service.currentUser, isNull);
    });

    test('friendlyError maps unknown errors to a safe message', () {
      expect(AuthService.friendlyError(Exception('boom')),
          'Sign-in failed. Please try again.');
    });
  });

  group('AuthCubit demo fallback (no Firebase)', () {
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

    test('register explains Firebase is not set up', () async {
      await cubit.register(
          name: 'Test User', email: 'a@b.com', password: 'secret1');
      expect(cubit.state.status, AuthStatus.error);
      expect(cubit.state.errorMessage, contains('Firebase is not set up'));
    });

    test('google sign-in explains Firebase is not set up', () async {
      await cubit.loginWithGoogle();
      expect(cubit.state.status, AuthStatus.error);
      expect(cubit.state.errorMessage, contains('Firebase is not set up'));
    });

    test('demo login still works and keeps AD identity', () async {
      await cubit.login(
          email: 'admin@banha.edu.eg', password: 'secret1', remember: true);
      expect(cubit.state.status, AuthStatus.signedIn);
      expect(cubit.state.name, 'Administrator');
      expect(cubit.state.photoUrl, isNull);
      expect(cubit.state.firebaseAvailable, isFalse);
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
  });
}

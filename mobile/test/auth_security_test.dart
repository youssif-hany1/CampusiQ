import 'dart:async';

import 'package:campusiq_mobile/blocs/auth_cubit.dart';
import 'package:campusiq_mobile/data/api_service.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fake Supabase auth: only the right password / right OTP
/// code succeed, everything else throws like Supabase does.
class FakeAuthService extends AuthService {
  final _changes = StreamController<AppUser?>.broadcast();
  bool signedOut = false;

  @override
  bool get isAvailable => true;

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> get authChanges => _changes.stream;

  void emitSession() =>
      _changes.add(const AppUser(email: 'a@b.com', name: 'Test User'));

  @override
  Future<AppUser> loginWithEmail({
    required String email,
    required String password,
  }) async {
    if (password != 'correct1') {
      throw const AuthException('Invalid login credentials');
    }
    return const AppUser(email: 'a@b.com', name: 'Test User');
  }

  @override
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      const RegisterResult(email: 'a@b.com');

  @override
  Future<AppUser> verifyOtp({
    required String email,
    required String code,
  }) async {
    if (code != '123456') {
      throw const AuthException('Token has expired or is invalid');
    }
    return const AppUser(email: 'a@b.com', name: 'Test User');
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

void main() {
  late StorageService storage;
  late FakeAuthService fake;
  late AuthCubit cubit;

  setUpAll(() async {
    Hive.init('build/test_hive_auth_security');
    for (final box in ['session', 'settings', 'schedules', 'cache']) {
      if (!Hive.isBoxOpen(box)) await Hive.openBox(box);
    }
    storage = StorageService();
  });

  setUp(() {
    fake = FakeAuthService();
    cubit = AuthCubit(
      storage,
      ApiService(tokenProvider: () => null),
      authService: fake,
    );
  });

  tearDown(() => cubit.close());

  test('wrong password rejected; correct one waits on success dialog', () async {
    await cubit.login(email: 'a@b.com', password: 'wrong123', remember: true);
    expect(cubit.state.status, AuthStatus.error);
    expect(cubit.state.errorMessage, 'Wrong email or password.');
    expect(cubit.state.isSignedIn, isFalse);

    await cubit.login(email: 'a@b.com', password: 'correct1', remember: true);
    // Stays on the login screen with the centered success
    // dialog until Continue is tapped.
    expect(cubit.state.status, AuthStatus.signedOut);
    expect(cubit.state.successMessage, 'Login successful');
    expect(cubit.state.isSignedIn, isFalse);
    cubit.confirmSuccess();
    expect(cubit.state.status, AuthStatus.signedIn);
    expect(cubit.state.successMessage, isNull);
  });

  test('leftover session event after sign out cannot sign back in', () async {
    await cubit.login(email: 'a@b.com', password: 'correct1', remember: true);
    cubit.confirmSuccess();
    expect(cubit.state.isSignedIn, isTrue);

    await cubit.logout();
    expect(fake.signedOut, isTrue);
    expect(cubit.state.status, AuthStatus.signedOut);

    // A stale token-refresh/session event arriving now must
    // not reopen the app on its own.
    fake.emitSession();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.status, AuthStatus.signedOut);

    // And any password still does not work after sign out.
    await cubit.login(email: 'a@b.com', password: 'whatever1', remember: true);
    expect(cubit.state.status, AuthStatus.error);
    expect(cubit.state.isSignedIn, isFalse);
  });

  test('wrong OTP rejected; correct OTP waits on OTP screen dialog', () async {
    await cubit.register(name: 'Test User', email: 'a@b.com', password: 'x');
    expect(cubit.state.status, AuthStatus.needsOtpVerification);

    await cubit.verifyOtp('000000');
    expect(cubit.state.status, AuthStatus.needsOtpVerification);
    expect(cubit.state.isSignedIn, isFalse);

    await cubit.verifyOtp('123456');
    // Stays on the OTP screen with the centered success
    // dialog until Continue is tapped.
    expect(cubit.state.status, AuthStatus.needsOtpVerification);
    expect(cubit.state.successMessage, 'Sign up successfully');
    expect(cubit.state.isSignedIn, isFalse);
    cubit.confirmSuccess();
    expect(cubit.state.status, AuthStatus.signedIn);
  });
}

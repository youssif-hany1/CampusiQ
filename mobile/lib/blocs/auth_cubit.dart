import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config.dart';
import '../data/api_service.dart';
import '../data/storage_service.dart';
import '../services/auth_service.dart';

/// Form validators (Flutter course requirement: validation).
/// Kept as pure functions so they are unit-testable.
class Validators {
  Validators._();

  static final _emailRe =
      RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_emailRe.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  /// The 6-digit code Supabase emails on sign-up.
  static String? otp(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter the 6-digit code';
    if (!RegExp(r'^\d{6}$').hasMatch(v)) {
      return 'The code is 6 digits';
    }
    return null;
  }

  static String? required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? '$label is required' : null;
}

enum AuthStatus {
  unknown,
  signedOut,
  signingIn,
  signedIn,
  error,

  /// Account created, but the 6-digit OTP code from the email
  /// has not been entered yet.
  needsOtpVerification,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.email,
    this.name = 'Administrator',
    this.role = 'System Administrator',
    this.errorMessage,
    this.photoUrl,
    this.supabaseAvailable = false,
    this.noticeMessage,
  });

  final AuthStatus status;
  final String? email;
  final String name;
  final String role;
  final String? errorMessage;

  /// Google account photo, when signed in with Google.
  final String? photoUrl;

  /// True when Supabase config exists and real login is active;
  /// false means the demo-login fallback is in use.
  final bool supabaseAvailable;

  /// One-off success message ('Login successful' /
  /// 'Sign up successfully') shown when entering the app.
  final String? noticeMessage;

  bool get isSignedIn => status == AuthStatus.signedIn;

  AuthState copyWith({
    AuthStatus? status,
    String? email,
    String? name,
    String? role,
    String? errorMessage,
    String? photoUrl,
    bool? supabaseAvailable,
    String? noticeMessage,
  }) =>
      AuthState(
        status: status ?? this.status,
        email: email ?? this.email,
        name: name ?? this.name,
        role: role ?? this.role,
        errorMessage: errorMessage,
        photoUrl: photoUrl ?? this.photoUrl,
        supabaseAvailable: supabaseAvailable ?? this.supabaseAvailable,
        noticeMessage: noticeMessage,
      );

  @override
  List<Object?> get props => [
        status,
        email,
        name,
        role,
        errorMessage,
        photoUrl,
        supabaseAvailable,
        noticeMessage
      ];
}

/// Authentication Cubit (BLoC pattern, course requirement).
/// demo/live: any valid-format credentials sign in.
/// api: POST /auth/login via Dio, JWT stored in Hive.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._storage, this._api,
      {DataMode Function()? modeProvider, AuthService? authService})
      : _modeProvider = modeProvider ?? (() => AppConfig.mode),
        _authService = authService ?? AuthService(),
        super(const AuthState()) {
    // Google sign-in returns through a deep link; when the
    // Supabase session appears, this moves the app inside.
    _authSubscription = _authService.authChanges.listen((user) {
      // Session events (token refresh, cached session) must
      // never sign the user in by themselves: after an
      // explicit sign-out, or while a password login is in
      // flight, only that login's own result decides. This
      // was the 'any password works after sign out' bug: a
      // leftover session event raced the password check.
      if (_signedOutExplicitly || state.status == AuthStatus.signingIn) {
        return;
      }
      if (user != null && state.status != AuthStatus.signedIn) {
        _storage.saveSession(email: user.email, remember: true);
        emit(_stateForUser(user));
      }
    });
  }

  StreamSubscription<AppUser?>? _authSubscription;

  bool _signedOutExplicitly = false;

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    return super.close();
  }

  final StorageService _storage;
  final ApiService _api;
  final AuthService _authService;

  bool get supabaseAvailable => _authService.isAvailable;

  /// Current data mode from Settings, so switching to api mode in
  /// the drawer also switches login to the real backend.
  final DataMode Function() _modeProvider;

  void restoreSession() {
    // Real Supabase session survives app restarts on its own
    // (the SDK stores it on the phone).
    final user = _authService.currentUser;
    if (user != null) {
      emit(_stateForUser(user));
      return;
    }
    if (_storage.isSignedIn && !_authService.isAvailable) {
      emit(AuthState(status: AuthStatus.signedIn, email: _storage.email));
    } else {
      emit(AuthState(
        status: AuthStatus.signedOut,
        supabaseAvailable: _authService.isAvailable,
      ));
    }
  }

  AuthState _stateForUser(AppUser user, {String? notice}) => AuthState(
        status: AuthStatus.signedIn,
        email: user.email,
        name: (user.name == null || user.name!.isEmpty)
            ? 'Administrator'
            : user.name!,
        photoUrl: user.photoUrl,
        supabaseAvailable: true,
        noticeMessage: notice,
      );

  Future<void> login({
    required String email,
    required String password,
    required bool remember,
  }) async {
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
      if (_authService.isAvailable) {
        final user = await _authService.loginWithEmail(
          email: email,
          password: password,
        );
        await _storage.saveSession(
          email: user.email,
          remember: remember,
        );
        _signedOutExplicitly = false;
        emit(_stateForUser(user, notice: 'Login successful'));
        return;
      }
      String? token;
      var name = 'Administrator';
      var role = 'System Administrator';
      if (_modeProvider() == DataMode.api) {
        final result = await _api.login(email.trim(), password);
        token = result.token;
        name = result.name;
        role = result.role;
      } else {
        // Small delay so the loading state is visible in the demo.
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      await _storage.saveSession(
        email: email.trim(),
        token: token,
        remember: remember,
      );
      emit(AuthState(
        status: AuthStatus.signedIn,
        email: email.trim(),
        name: name,
        role: role,
      ));
    } catch (e) {
      if (_authService.isAvailable && AuthService.isEmailNotConfirmed(e)) {
        // Account exists but the OTP code was never entered:
        // send a fresh code and show the OTP screen.
        try {
          await _authService.resendOtp(email);
        } catch (_) {
          // The OTP screen has its own resend button.
        }
        emit(AuthState(
          status: AuthStatus.needsOtpVerification,
          email: email.trim(),
          supabaseAvailable: true,
        ));
        return;
      }
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: _authService.isAvailable
            ? AuthService.friendlyError(e)
            : _modeProvider() == DataMode.api
                ? 'Could not reach the server. Check the backend and try again.'
                : 'Sign-in failed. Please try again.',
      ));
    }
  }

  /// Create a real account (Supabase). Supabase emails a
  /// 6-digit OTP code; the user lands on the OTP screen and
  /// enters the code to finish and enter the app.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_authService.isAvailable) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Supabase is not set up yet, so real accounts are off. '
            'Use the demo sign-in for now.',
      ));
      return;
    }
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
      final result = await _authService.register(
        name: name,
        email: email,
        password: password,
      );
      final user = result.user;
      if (user != null) {
        // Email confirmation off in the dashboard: straight in.
        await _storage.saveSession(email: user.email, remember: true);
        _signedOutExplicitly = false;
        emit(_stateForUser(user, notice: 'Sign up successfully'));
      } else {
        emit(AuthState(
          status: AuthStatus.needsOtpVerification,
          email: result.email,
          name: name.trim().isEmpty ? 'Administrator' : name.trim(),
          supabaseAvailable: true,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
    }
  }

  /// Check the 6-digit code typed on the OTP screen.
  Future<void> verifyOtp(String code) async {
    if (!_authService.isAvailable) return;
    final email = state.email ?? '';
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
      final user = await _authService.verifyOtp(email: email, code: code);
      await _storage.saveSession(email: user.email, remember: true);
      _signedOutExplicitly = false;
      emit(_stateForUser(user, notice: 'Sign up successfully'));
    } catch (e) {
      // Stay on the OTP screen so the code can be retyped.
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
      emit(state.copyWith(status: AuthStatus.needsOtpVerification));
    }
  }

  /// Send a fresh OTP code. Returns true when it was sent.
  Future<bool> resendOtp() async {
    if (!_authService.isAvailable) return false;
    try {
      await _authService.resendOtp(state.email ?? '');
      return true;
    } catch (e) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
      emit(state.copyWith(status: AuthStatus.needsOtpVerification));
      return false;
    }
  }

  /// Google sign-in through Supabase OAuth: opens the browser,
  /// and the session (with the Google photo) arrives through
  /// the authChanges listener in the constructor when the
  /// deep link returns to the app.
  Future<void> loginWithGoogle() async {
    if (!_authService.isAvailable) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Supabase is not set up yet, so Google sign-in is off. '
            'Use the demo sign-in for now.',
      ));
      return;
    }
    _signedOutExplicitly = false;
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
      final opened = await _authService.loginWithGoogle();
      if (!opened) {
        emit(state.copyWith(
          status: AuthStatus.error,
          errorMessage: 'Sign-in failed. Please try again.',
        ));
      }
      if (opened) {
        // Back to signedOut so cancelling in the browser does
        // not leave a stuck spinner; when the deep link
        // returns, authChanges moves the app inside.
        emit(state.copyWith(status: AuthStatus.signedOut));
      }
    } catch (e) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    if (!_authService.isAvailable) return false;
    try {
      await _authService.sendPasswordReset(email);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    _signedOutExplicitly = true;
    try {
      await _authService.signOut();
    } catch (_) {
      // Even if revoking fails, the local session is cleared
      // below and session events stay ignored until the next
      // explicit successful login.
    }
    await _storage.clearSession();
    emit(AuthState(
      status: AuthStatus.signedOut,
      supabaseAvailable: _authService.isAvailable,
    ));
  }
}

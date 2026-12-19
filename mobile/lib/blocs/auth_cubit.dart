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

  static String? required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? '$label is required' : null;
}

enum AuthStatus {
  unknown,
  signedOut,
  signingIn,
  signedIn,
  error,

  /// Account created / signed in, but the email verification
  /// link has not been clicked yet.
  needsVerification,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.email,
    this.name = 'Administrator',
    this.role = 'System Administrator',
    this.errorMessage,
    this.photoUrl,
    this.firebaseAvailable = false,
  });

  final AuthStatus status;
  final String? email;
  final String name;
  final String role;
  final String? errorMessage;

  /// Google account photo, when signed in with Google.
  final String? photoUrl;

  /// True when Firebase config exists and real login is active;
  /// false means the demo-login fallback is in use.
  final bool firebaseAvailable;

  bool get isSignedIn => status == AuthStatus.signedIn;

  AuthState copyWith({
    AuthStatus? status,
    String? email,
    String? name,
    String? role,
    String? errorMessage,
    String? photoUrl,
    bool? firebaseAvailable,
  }) =>
      AuthState(
        status: status ?? this.status,
        email: email ?? this.email,
        name: name ?? this.name,
        role: role ?? this.role,
        errorMessage: errorMessage,
        photoUrl: photoUrl ?? this.photoUrl,
        firebaseAvailable: firebaseAvailable ?? this.firebaseAvailable,
      );

  @override
  List<Object?> get props =>
      [status, email, name, role, errorMessage, photoUrl, firebaseAvailable];
}

/// Authentication Cubit (BLoC pattern, course requirement).
/// demo/live: any valid-format credentials sign in.
/// api: POST /auth/login via Dio, JWT stored in Hive.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._storage, this._api,
      {DataMode Function()? modeProvider, AuthService? authService})
      : _modeProvider = modeProvider ?? (() => AppConfig.mode),
        _authService = authService ?? AuthService(),
        super(const AuthState());

  final StorageService _storage;
  final ApiService _api;
  final AuthService _authService;

  bool get firebaseAvailable => _authService.isAvailable;

  /// Current data mode from Settings, so switching to api mode in
  /// the drawer also switches login to the real backend.
  final DataMode Function() _modeProvider;

  void restoreSession() {
    // Real Firebase session survives app restarts on its own.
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
        firebaseAvailable: _authService.isAvailable,
      ));
    }
  }

  AuthState _stateForUser(AppUser user) => AuthState(
        status: user.emailVerified
            ? AuthStatus.signedIn
            : AuthStatus.needsVerification,
        email: user.email,
        name: (user.name == null || user.name!.isEmpty)
            ? 'Administrator'
            : user.name!,
        photoUrl: user.photoUrl,
        firebaseAvailable: true,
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
        emit(_stateForUser(user));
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

  /// Create a real account (Firebase). Sends the verification
  /// email link; the user lands on the verify screen.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_authService.isAvailable) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Firebase is not set up yet, so real accounts are off. '
            'Use the demo sign-in for now.',
      ));
      return;
    }
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
      final user = await _authService.register(
        name: name,
        email: email,
        password: password,
      );
      await _storage.saveSession(email: user.email, remember: true);
      emit(_stateForUser(user));
    } catch (e) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
    }
  }

  Future<void> loginWithGoogle() async {
    if (!_authService.isAvailable) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Firebase is not set up yet, so Google sign-in is off. '
            'Use the demo sign-in for now.',
      ));
      return;
    }
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
      final user = await _authService.loginWithGoogle();
      if (user == null) {
        // Cancelled the Google picker: back to signed out.
        emit(state.copyWith(status: AuthStatus.signedOut));
        return;
      }
      await _storage.saveSession(email: user.email, remember: true);
      emit(_stateForUser(user));
    } catch (e) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
    }
  }

  Future<void> resendVerification() async {
    try {
      await _authService.resendVerificationEmail();
    } catch (e) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: AuthService.friendlyError(e),
      ));
    }
  }

  /// Called from the verify screen after the user clicks the
  /// link in the email.
  Future<void> checkEmailVerified() async {
    final verified = await _authService.refreshEmailVerified();
    final user = _authService.currentUser;
    if (verified && user != null) {
      emit(_stateForUser(user));
    } else {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage:
            'Email not verified yet. Open the link we sent, then try again.',
      ));
      // Stay on the verify screen.
      emit(state.copyWith(status: AuthStatus.needsVerification));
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
    await _authService.signOut();
    await _storage.clearSession();
    emit(AuthState(
      status: AuthStatus.signedOut,
      firebaseAvailable: _authService.isAvailable,
    ));
  }
}

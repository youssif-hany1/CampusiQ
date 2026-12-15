import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config.dart';
import '../data/api_service.dart';
import '../data/storage_service.dart';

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

enum AuthStatus { unknown, signedOut, signingIn, signedIn, error }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.email,
    this.name = 'Administrator',
    this.role = 'System Administrator',
    this.errorMessage,
  });

  final AuthStatus status;
  final String? email;
  final String name;
  final String role;
  final String? errorMessage;

  bool get isSignedIn => status == AuthStatus.signedIn;

  AuthState copyWith({
    AuthStatus? status,
    String? email,
    String? name,
    String? role,
    String? errorMessage,
  }) =>
      AuthState(
        status: status ?? this.status,
        email: email ?? this.email,
        name: name ?? this.name,
        role: role ?? this.role,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, email, name, role, errorMessage];
}

/// Authentication Cubit (BLoC pattern, course requirement).
/// demo/live: any valid-format credentials sign in.
/// api: POST /auth/login via Dio, JWT stored in Hive.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._storage, this._api, {DataMode Function()? modeProvider})
      : _modeProvider = modeProvider ?? (() => AppConfig.mode),
        super(const AuthState());

  final StorageService _storage;
  final ApiService _api;

  /// Current data mode from Settings, so switching to api mode in
  /// the drawer also switches login to the real backend.
  final DataMode Function() _modeProvider;

  void restoreSession() {
    if (_storage.isSignedIn) {
      emit(AuthState(status: AuthStatus.signedIn, email: _storage.email));
    } else {
      emit(const AuthState(status: AuthStatus.signedOut));
    }
  }

  Future<void> login({
    required String email,
    required String password,
    required bool remember,
  }) async {
    emit(state.copyWith(status: AuthStatus.signingIn));
    try {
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
    } catch (_) {
      emit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: _modeProvider() == DataMode.api
            ? 'Could not reach the server. Check the backend and try again.'
            : 'Sign-in failed. Please try again.',
      ));
    }
  }

  Future<void> logout() async {
    await _storage.clearSession();
    emit(const AuthState(status: AuthStatus.signedOut));
  }
}

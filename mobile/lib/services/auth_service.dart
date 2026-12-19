import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// Simple user info the UI needs, whatever the sign-in method was.
class AppUser {
  const AppUser({
    required this.email,
    this.name,
    this.photoUrl,
    this.emailVerified = true,
  });

  final String email;
  final String? name;
  final String? photoUrl;
  final bool emailVerified;
}

/// Result of creating an account. When the Supabase project has
/// "Confirm email" on (the default), sign-up returns no session
/// yet: Supabase emails a 6-digit OTP code and the user must
/// enter it on the OTP screen ([needsOtp] true). If confirmation
/// is off, a session comes back immediately and [user] is set.
class RegisterResult {
  const RegisterResult({required this.email, this.user});

  final String email;
  final AppUser? user;

  bool get needsOtp => user == null;
}

/// Real authentication with Supabase Auth.
///
/// - Create account: email + password + name, then a 6-digit
///   OTP code is emailed and verified with verifyOTP.
/// - Login: email/password, or Google via Supabase OAuth.
/// - The Google profile photo comes back in the user metadata
///   (avatar_url / picture) and is shown in the header circle.
///
/// Supabase needs the team's own project URL + anon public key
/// in lib/config.dart (see docs/SUPABASE-SETUP-AR.md). Until
/// they are pasted there, [init] does nothing, [isAvailable]
/// stays false, and the app falls back to the demo login with
/// an on-screen notice instead of crashing.
class AuthService {
  AuthService({String? url, String? anonKey})
      : _url = url ?? AppConfig.supabaseUrl,
        _anonKey = anonKey ?? AppConfig.supabaseAnonKey;

  final String _url;
  final String _anonKey;
  bool _available = false;

  bool get isAvailable => _available;

  /// True when a URL + anon key are present in the config.
  bool get isConfigured => _url.startsWith('https://') && _anonKey.isNotEmpty;

  GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Start Supabase when configured. Returns true when real
  /// login is active. Never throws: a bad config just leaves
  /// the demo-login fallback in place.
  Future<bool> init() async {
    if (!isConfigured) {
      _available = false;
      return false;
    }
    try {
      await Supabase.initialize(
        url: _url,
        // The anon public key (public by design). Newer SDKs
        // call this parameter publishableKey; anonKey works in
        // every supabase_flutter 2.x version.
        // ignore: deprecated_member_use
        anonKey: _anonKey,
      );
      _available = true;
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  AppUser? get currentUser {
    if (!_available) return null;
    final user = _auth.currentUser;
    return user == null ? null : _toAppUser(user);
  }

  /// Emits the signed-in user whenever the session changes.
  /// This is how the Google OAuth deep-link return reaches the
  /// UI: the browser comes back, Supabase stores the session,
  /// and this stream fires with the Google user (photo included).
  Stream<AppUser?> get authChanges {
    if (!_available) return const Stream.empty();
    return _auth.onAuthStateChange.map((state) {
      final user = state.session?.user;
      return user == null ? null : _toAppUser(user);
    });
  }

  AppUser _toAppUser(User user) {
    final meta = user.userMetadata ?? const {};
    // Email sign-up stores full_name (we send it in register).
    // Google OAuth stores name + avatar_url (and picture).
    final name = (meta['full_name'] ?? meta['name']) as String?;
    final photo = (meta['avatar_url'] ?? meta['picture']) as String?;
    return AppUser(
      email: user.email ?? '',
      name: name,
      photoUrl: (photo == null || photo.isEmpty) ? null : photo,
      emailVerified: user.emailConfirmedAt != null,
    );
  }

  /// Create account. Supabase emails a 6-digit OTP code to the
  /// address (the email template must contain {{ .Token }},
  /// see docs/SUPABASE-SETUP-AR.md), then [verifyOtp] finishes
  /// the sign-up and starts the session.
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim()},
    ).timeout(const Duration(seconds: 25));
    final user = response.user;
    // Supabase hides whether an email is already registered by
    // returning a user with no identities and sending no email.
    // Surface that instead of waiting for a code that never comes.
    if (response.session == null &&
        user != null &&
        (user.identities == null || user.identities!.isEmpty)) {
      throw const AuthException('User already registered');
    }
    if (response.session != null && user != null) {
      // Email confirmation is off in the dashboard: signed in.
      return RegisterResult(email: email.trim(), user: _toAppUser(user));
    }
    return RegisterResult(email: email.trim());
  }

  /// Check the 6-digit code from the email. On success Supabase
  /// creates the session and the user enters the app.
  Future<AppUser> verifyOtp({
    required String email,
    required String code,
  }) async {
    final response = await _auth
        .verifyOTP(
          email: email.trim(),
          token: code.trim(),
          type: OtpType.signup,
        )
        .timeout(const Duration(seconds: 25));
    final user = response.user;
    // A wrong code must never enter the app: only a real
    // session returned by verifyOTP counts as verified.
    if (user == null || response.session == null) {
      throw const AuthException('Invalid or expired code. Try again.');
    }
    return _toAppUser(user);
  }

  /// Send a fresh OTP code to the same email.
  Future<void> resendOtp(String email) => _auth
      .resend(type: OtpType.signup, email: email.trim())
      .timeout(const Duration(seconds: 25));

  Future<AppUser> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _auth
        .signInWithPassword(
          email: email.trim(),
          password: password,
        )
        .timeout(const Duration(seconds: 25));
    // Wrong password: Supabase throws above. If it ever
    // returns without a session, treat it as rejected too —
    // never fall back to any cached user.
    if (response.user == null || response.session == null) {
      throw const AuthException('Invalid login credentials');
    }
    return _toAppUser(response.user!);
  }

  /// Google sign-in through Supabase OAuth. This opens the
  /// browser; after picking the Google account it returns to
  /// the app through [AppConfig.authRedirectUrl] and the
  /// session arrives on [authChanges]. Returns false when the
  /// browser could not be opened.
  Future<bool> loginWithGoogle() => _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.authRedirectUrl,
      );

  Future<void> sendPasswordReset(String email) =>
      _auth.resetPasswordForEmail(email.trim());

  Future<void> signOut() async {
    if (!_available) return;
    // Local scope clears the session stored on this phone
    // even if the network call to revoke it would fail.
    await _auth.signOut(scope: SignOutScope.local);
  }

  /// True when login failed only because the email was never
  /// confirmed with the OTP code.
  static bool isEmailNotConfirmed(Object error) =>
      error is AuthException &&
      error.message.toLowerCase().contains('not confirmed');

  /// Friendly message for the common Supabase error texts.
  /// Returned in English; the screens translate it through
  /// context.t(...) like every other string.
  static String friendlyError(Object error) {
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('already registered') ||
          message.contains('already exists')) {
        return 'This email already has an account. Sign in instead.';
      }
      if (message.contains('invalid login credentials')) {
        return 'Wrong email or password.';
      }
      if (message.contains('not confirmed')) {
        return 'Confirm your email with the code we sent first.';
      }
      if (message.contains('expired') ||
          (message.contains('invalid') && message.contains('token')) ||
          message.contains('otp')) {
        return 'Invalid or expired code. Try again.';
      }
      if (message.contains('password')) {
        return 'Password must be at least 6 characters.';
      }
      if (message.contains('valid email') ||
          message.contains('invalid email')) {
        return 'Enter a valid email address.';
      }
      if (message.contains('rate limit') ||
          message.contains('too many') ||
          error.statusCode == '429') {
        return 'Too many attempts. Try again later.';
      }
      if (message.contains('network') || message.contains('socket')) {
        return 'No connection. Check the internet and try again.';
      }
      if (message.contains('sending') && message.contains('email')) {
        return 'Could not send the code email. Try again in a minute.';
      }
    }
    if (error is TimeoutException) {
      return 'No connection. Check the internet and try again.';
    }
    return 'Sign-in failed. Please try again.';
  }
}

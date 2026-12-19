import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

/// Real authentication with Firebase Auth + Google Sign-In.
///
/// Firebase needs the team's own project config
/// (android/app/google-services.json, see docs/FIREBASE-SETUP-AR.md).
/// Until that file exists, [init] fails quietly, [isAvailable]
/// stays false, and the app falls back to the demo login instead
/// of crashing.
class AuthService {
  AuthService({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
      : _authOverride = auth,
        _googleOverride = googleSignIn;

  final FirebaseAuth? _authOverride;
  final GoogleSignIn? _googleOverride;
  bool _available = false;

  bool get isAvailable => _available;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  GoogleSignIn get _google => _googleOverride ?? GoogleSignIn();

  /// Try to start Firebase. Returns true when config exists.
  Future<bool> init() async {
    try {
      await Firebase.initializeApp();
      _available = true;
    } catch (_) {
      // No google-services.json yet: demo login fallback.
      _available = false;
    }
    return _available;
  }

  AppUser? get currentUser {
    if (!_available) return null;
    final user = _auth.currentUser;
    return user == null ? null : _toAppUser(user);
  }

  AppUser _toAppUser(User user) => AppUser(
        email: user.email ?? '',
        name: user.displayName,
        photoUrl: user.photoURL,
        emailVerified: user.emailVerified,
      );

  /// Create account, set the name, and send the verification
  /// email. Firebase sends a verification LINK to the inbox
  /// (a 6-digit code would need a custom backend).
  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name.trim());
    await user.sendEmailVerification();
    await user.reload();
    return _toAppUser(_auth.currentUser ?? user);
  }

  Future<AppUser> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _toAppUser(credential.user!);
  }

  /// Google Sign-In, then exchange the Google tokens for a
  /// Firebase session. Returns null if the user cancels.
  Future<AppUser?> loginWithGoogle() async {
    final googleUser = await _google.signIn();
    if (googleUser == null) return null; // user cancelled
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    final result = await _auth.signInWithCredential(credential);
    return _toAppUser(result.user!);
  }

  Future<void> resendVerificationEmail() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Reload the user from Firebase; true once the email link
  /// has been clicked.
  Future<bool> refreshEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    if (!_available) return;
    try {
      await _google.signOut();
    } catch (_) {
      // Not signed in with Google; ignore.
    }
    await _auth.signOut();
  }

  /// Friendly message for the common Firebase error codes.
  static String friendlyError(Object error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'email-already-in-use' =>
          'This email already has an account. Sign in instead.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Password must be at least 6 characters.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Wrong email or password.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'network-request-failed' =>
          'No connection. Check the internet and try again.',
        _ => 'Sign-in failed. Please try again.',
      };
    }
    return 'Sign-in failed. Please try again.';
  }
}

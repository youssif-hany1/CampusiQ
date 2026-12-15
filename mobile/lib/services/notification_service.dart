/// Push notifications (FCM) — STUB, intentionally not faked.
///
/// The graduation-project documentation includes Firebase Cloud
/// Messaging for alerts, but it needs team setup first:
///   1. Create a Firebase project, add the Android app
///      (package name from android/app/build.gradle).
///   2. Download google-services.json into android/app/.
///   3. Add firebase_core + firebase_messaging to pubspec.yaml,
///      run `flutterfire configure`.
///   4. Backend (or a cloud function) sends a push when an alert
///      is created; the app registers its FCM token with the API.
/// Until then, in-app alerts (bell badge + Alerts screen) work
/// fully without FCM, which is what the defense demo uses.
class NotificationService {
  Future<void> init() async {
    // TODO(team): initialise FirebaseMessaging here after the
    // setup steps above, request permission, and forward
    // foreground messages to the alerts list.
  }

  Future<String?> deviceToken() async => null; // TODO: FCM token
}

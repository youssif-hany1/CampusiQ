/// ============================================================
/// CampusIQ — THE ONE CONFIG FILE (mirrors web `src/config.js`)
/// Everything needed to switch modes lives here. No screen code
/// needs editing to go demo -> live -> api.
/// ============================================================
library;

enum DataMode { demo, live, api }

class AppConfig {
  AppConfig._();

  /// DATA MODE — pick one:
  ///  demo : full simulation (48 rooms). No hardware, no backend,
  ///         works offline. Use for presentations.
  ///  live : the physical prototype (4 real rooms, one ESP32 each)
  ///         connects through an MQTT broker. The other 44 rooms
  ///         stay simulated. Live rooms get a LIVE badge.
  ///  api  : future ASP.NET Core backend (REST + JWT via Dio).
  ///         Set [apiBaseUrl] when the backend is ready.
  static const DataMode mode = DataMode.demo;

  /// How often readings refresh on screen (design says 2 seconds).
  static const Duration pollInterval = Duration(seconds: 2);

  /// How long the UI waits for a device to confirm a command
  /// before showing "device did not confirm" and reverting.
  static const Duration commandTimeout = Duration(seconds: 10);

  // ----------------------------------------------------------
  // LIVE MODE — MQTT broker (HiveMQ Cloud free tier default)
  // TODO (hardware team): create a free HiveMQ Cloud cluster,
  // then paste its host + credentials here, and put the same
  // values in each ESP32 sketch (see the web project folder
  // hardware/esp32-room-node/). ESP32 nodes use MQTT/TLS 8883;
  // this app can use secure WebSockets 8884 or TLS 8883.
  // ----------------------------------------------------------
  static const String mqttBrokerUrl =
      'wss://YOUR-CLUSTER.s1.eu.hivemq.cloud:8884/mqtt'; // TODO
  static const String mqttUsername = 'YOUR_MQTT_USERNAME'; // TODO
  static const String mqttPassword = 'YOUR_MQTT_PASSWORD'; // TODO

  /// Which physical ESP32 node is which room. `deviceId` must
  /// match DEVICE_ID in each ESP32 sketch.
  /// Topics: college/{deviceId}/telemetry|status|commands|ack|availability
  static const Map<String, String> prototypeRooms = {
    'esp32-room1': 'C-101',
    'esp32-room2': 'C-102',
    'esp32-room3': 'L-201',
    'esp32-room4': 'O-301',
  };

  // ----------------------------------------------------------
  // API MODE — ASP.NET Core backend base URL.
  // TODO (backend team): implement docs/API-CONTRACT.md, then
  // set this. On a real phone use the laptop's LAN IP, e.g.
  // 'http://192.168.1.5:5000/api' (localhost = the phone).
  // ----------------------------------------------------------
  static const String apiBaseUrl = 'http://localhost:5000/api';

  // ----------------------------------------------------------
  // REAL LOGIN — Supabase Auth (email OTP code + Google).
  // The team's Supabase project (wired 19 Dec 2026). The
  // publishable key is public by design and safe in the app;
  // NEVER paste the secret/service_role key into the app.
  // Email OTP needs the Confirm signup template to contain
  // {{ .Token }} in the Supabase dashboard (see
  // docs/SUPABASE-SETUP-AR.md).
  // ----------------------------------------------------------
  static const String supabaseUrl =
      'https://ommfpwtzrrzmmudmsvjb.supabase.co';
  static const String supabaseAnonKey =
      'sb_publishable_XaYS9Mp-uXIVNZ-MPj610Q_9ZWuipoj';

  /// Deep link Google sign-in returns to. The same value must
  /// be added in Supabase Dashboard -> Authentication ->
  /// URL Configuration -> Redirect URLs, and the scheme is
  /// declared in android/app/src/main/AndroidManifest.xml.
  static const String authRedirectUrl = 'edu.banha.campusiq://login-callback/';

  /// True once the Supabase placeholders above are filled in.
  static bool get supabaseConfigured =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  // Branding
  static const String appVersion = '1.0.0';
  static const String university = 'Banha University';
  static const String teamName = 'Top 10';
  static const String buildingName = 'Main Academic Building';

  /// True while the broker placeholders above are not replaced.
  static bool get brokerConfigured =>
      !mqttBrokerUrl.contains('YOUR-CLUSTER') &&
      !mqttUsername.startsWith('YOUR_');
}

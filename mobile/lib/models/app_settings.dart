import '../config.dart';

/// User-adjustable app settings, edited from the side drawer and
/// persisted in Hive (see StorageService). Defaults come from
/// [AppConfig], so a fresh install behaves exactly like the
/// config file says; drawer changes override them at runtime.
class AppSettings {
  const AppSettings({
    this.mode = AppConfig.mode,
    this.brokerUrl = AppConfig.mqttBrokerUrl,
    this.brokerUsername = AppConfig.mqttUsername,
    this.brokerPassword = AppConfig.mqttPassword,
    this.apiBaseUrl = AppConfig.apiBaseUrl,
    this.refreshSeconds = 2,
    this.notifications = true,
    this.compactDensity = false,
    this.reduceMotion = false,
    this.language = 'en',
  });

  /// demo (simulation) / live (MQTT prototype) / api (REST backend).
  final DataMode mode;

  /// Live mode broker (HiveMQ Cloud). Stored only on this phone.
  final String brokerUrl;
  final String brokerUsername;
  final String brokerPassword;

  /// API mode backend base URL.
  final String apiBaseUrl;

  /// How often readings refresh: 1, 2 or 5 seconds.
  final int refreshSeconds;

  /// Show a snackbar when a new alert arrives.
  final bool notifications;

  /// Tighter padding / density across the app.
  final bool compactDensity;

  /// Turn off drawer and page animations.
  final bool reduceMotion;

  /// UI language: en (default), ar, fr, de, es, tr. Direction
  /// follows the language (Arabic RTL, others LTR).
  final String language;

  Duration get refreshInterval => Duration(seconds: refreshSeconds);

  /// True once real broker values replace the config placeholders.
  bool get brokerConfigured =>
      brokerUrl.trim().isNotEmpty &&
      !brokerUrl.contains('YOUR-CLUSTER') &&
      brokerUsername.trim().isNotEmpty &&
      !brokerUsername.startsWith('YOUR_');

  AppSettings copyWith({
    DataMode? mode,
    String? brokerUrl,
    String? brokerUsername,
    String? brokerPassword,
    String? apiBaseUrl,
    int? refreshSeconds,
    bool? notifications,
    bool? compactDensity,
    bool? reduceMotion,
    String? language,
  }) =>
      AppSettings(
        mode: mode ?? this.mode,
        brokerUrl: brokerUrl ?? this.brokerUrl,
        brokerUsername: brokerUsername ?? this.brokerUsername,
        brokerPassword: brokerPassword ?? this.brokerPassword,
        apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
        refreshSeconds: refreshSeconds ?? this.refreshSeconds,
        notifications: notifications ?? this.notifications,
        compactDensity: compactDensity ?? this.compactDensity,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        language: language ?? this.language,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'brokerUrl': brokerUrl,
        'brokerUsername': brokerUsername,
        'brokerPassword': brokerPassword,
        'apiBaseUrl': apiBaseUrl,
        'refreshSeconds': refreshSeconds,
        'notifications': notifications,
        'compactDensity': compactDensity,
        'reduceMotion': reduceMotion,
        'language': language,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();
    final seconds = (json['refreshSeconds'] as num?)?.toInt();
    return AppSettings(
      mode: DataMode.values.firstWhere(
        (m) => m.name == json['mode'],
        orElse: () => defaults.mode,
      ),
      brokerUrl: json['brokerUrl']?.toString() ?? defaults.brokerUrl,
      brokerUsername:
          json['brokerUsername']?.toString() ?? defaults.brokerUsername,
      brokerPassword:
          json['brokerPassword']?.toString() ?? defaults.brokerPassword,
      apiBaseUrl: json['apiBaseUrl']?.toString() ?? defaults.apiBaseUrl,
      // Only the three offered intervals are accepted back.
      refreshSeconds: const [1, 2, 5].contains(seconds)
          ? seconds!
          : defaults.refreshSeconds,
      notifications: json['notifications'] as bool? ?? defaults.notifications,
      compactDensity:
          json['compactDensity'] as bool? ?? defaults.compactDensity,
      reduceMotion: json['reduceMotion'] as bool? ?? defaults.reduceMotion,
      language:
          const ['en', 'ar', 'fr', 'de', 'es', 'tr'].contains(json['language'])
              ? json['language'] as String
              : 'en',
    );
  }
}

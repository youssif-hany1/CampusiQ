import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/app_settings.dart';
import '../features/maintenance/maintenance_report.dart';
import '../models/models.dart';

/// Local storage with Hive (Flutter course requirement).
/// Boxes:
///  - session   : signed-in user + JWT (api mode)
///  - settings  : remember-me, preferences
///  - schedules : schedule CRUD, persisted as JSON strings
///  - cache     : last known readings (shown instantly on launch)
///  - savedReports : maintenance reports saved by the user,
///    stored as objects with a Hive TypeAdapter
///    (@HiveType on MaintenanceReport)
class StorageService {
  static const _sessionBox = 'session';
  static const _settingsBox = 'settings';
  static const _schedulesBox = 'schedules';
  static const _cacheBox = 'cache';
  static const savedReportsBox = 'savedReports';

  Future<void> init() async {
    await Hive.initFlutter();
    // Register the generated TypeAdapter before opening its box.
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(MaintenanceReportAdapter());
    }
    await Future.wait([
      Hive.openBox(_sessionBox),
      Hive.openBox(_settingsBox),
      Hive.openBox(_schedulesBox),
      Hive.openBox(_cacheBox),
      Hive.openBox<MaintenanceReport>(savedReportsBox),
    ]);
  }

  Box get _session => Hive.box(_sessionBox);
  Box get _settings => Hive.box(_settingsBox);
  Box get _schedules => Hive.box(_schedulesBox);
  Box get _cache => Hive.box(_cacheBox);

  // ---- session ----
  bool get isSignedIn => _session.get('email') != null;
  String? get email => _session.get('email') as String?;
  String? get token => _session.get('token') as String?;

  Future<void> saveSession({
    required String email,
    String? token,
    required bool remember,
  }) async {
    await _session.put('email', email);
    if (token != null) await _session.put('token', token);
    await _settings.put('rememberMe', remember);
    if (remember) {
      await _settings.put('rememberedEmail', email);
    } else {
      await _settings.delete('rememberedEmail');
    }
  }

  Future<void> clearSession() async {
    await _session.delete('email');
    await _session.delete('token');
  }

  bool get rememberMe =>
      _settings.get('rememberMe', defaultValue: true) as bool;
  String? get rememberedEmail => _settings.get('rememberedEmail') as String?;

  // ---- app settings (side drawer) ----
  AppSettings loadSettings() {
    final raw = _settings.get('appSettings') as String?;
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) =>
      _settings.put('appSettings', jsonEncode(settings.toJson()));

  // ---- schedules (CRUD) ----
  List<ScheduleItem>? loadSchedules() {
    final raw = _schedules.get('items') as String?;
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map(
              (e) => ScheduleItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSchedules(List<ScheduleItem> items) => _schedules.put(
      'items', jsonEncode(items.map((s) => s.toJson()).toList()));

  // ---- cached readings ----
  Future<void> cacheRooms(List<Room> rooms) =>
      _cache.put('rooms', jsonEncode(rooms.map((r) => r.toJson()).toList()));

  List<Room>? cachedRooms() {
    final raw = _cache.get('rooms') as String?;
    if (raw == null) return null;
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Room.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }
}

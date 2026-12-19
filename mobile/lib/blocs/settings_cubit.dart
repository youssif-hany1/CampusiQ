import 'package:flutter_bloc/flutter_bloc.dart';

import '../config.dart';
import '../data/storage_service.dart';
import '../models/app_settings.dart';

/// Settings Cubit (BLoC pattern): owns [AppSettings], persists
/// every change to Hive immediately, and the app root listens to
/// it to reconfigure the data layer / theme at runtime.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._storage) : super(_storage.loadSettings());

  final StorageService _storage;

  Future<void> _update(AppSettings next) async {
    emit(next);
    await _storage.saveSettings(next);
  }

  Future<void> setMode(DataMode mode) => _update(state.copyWith(mode: mode));

  Future<void> setLanguage(String language) =>
      _update(state.copyWith(language: language));

  /// Broker fields are saved together from the drawer form.
  Future<void> saveBroker({
    required String url,
    required String username,
    required String password,
  }) =>
      _update(state.copyWith(
        brokerUrl: url.trim(),
        brokerUsername: username.trim(),
        brokerPassword: password,
      ));

  Future<void> saveApiBaseUrl(String url) =>
      _update(state.copyWith(apiBaseUrl: url.trim()));

  Future<void> setRefreshSeconds(int seconds) =>
      _update(state.copyWith(refreshSeconds: seconds));

  Future<void> setNotifications(bool value) =>
      _update(state.copyWith(notifications: value));

  Future<void> setCompactDensity(bool value) =>
      _update(state.copyWith(compactDensity: value));

  Future<void> setReduceMotion(bool value) =>
      _update(state.copyWith(reduceMotion: value));
}

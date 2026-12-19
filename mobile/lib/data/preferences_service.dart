import 'package:shared_preferences/shared_preferences.dart';

/// Simple key-value settings with SharedPreferences, like the
/// sections example. We remember the last opened tab so the app
/// reopens where the user left it. (Bigger data stays in Hive
/// and SQLite.)
class PreferencesService {
  static const _lastTabKey = 'last_tab';

  Future<int> readLastTab() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_lastTabKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> saveLastTab(int tab) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastTabKey, tab);
    } catch (_) {
      // Remembering the tab is a nicety, never block the app.
    }
  }
}

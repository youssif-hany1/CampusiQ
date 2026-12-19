import 'package:flutter/material.dart';

import 'app.dart';
import 'data/storage_service.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local storage first (session, schedules, cache) — Hive.
  final storage = StorageService();
  await storage.init();

  // Push notifications stub (FCM needs team Firebase setup,
  // see services/notification_service.dart).
  await NotificationService().init();

  // Real login (Supabase Auth, email OTP + Google). Without
  // the Supabase URL + anon key in lib/config.dart this
  // returns false and the app uses the demo login fallback
  // instead of crashing. See docs/SUPABASE-SETUP-AR.md.
  final authService = AuthService();
  await authService.init();

  runApp(CampusIqApp(storage: storage, authService: authService));
}

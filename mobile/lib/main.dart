import 'package:flutter/material.dart';

import 'app.dart';
import 'data/storage_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local storage first (session, schedules, cache) — Hive.
  final storage = StorageService();
  await storage.init();

  // Push notifications stub (FCM needs team Firebase setup,
  // see services/notification_service.dart).
  await NotificationService().init();

  runApp(CampusIqApp(storage: storage));
}

import 'dart:io';

import 'package:campusiq_mobile/app.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  testWidgets('swiping left/right moves between tabs and syncs bottom bar',
      (tester) async {
    // Real file/Hive IO must run outside the fake-async zone.
    late Directory dir;
    late StorageService storage;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('campusiq_swipe');
      Hive.init(dir.path);
      await Hive.openBox('session');
      await Hive.openBox('settings');
      await Hive.openBox('schedules');
      await Hive.openBox('cache');
      storage = StorageService();
      await storage.saveSession(
        email: 'admin@banha.edu.eg',
        remember: true,
      );
    });

    await tester.pumpWidget(CampusIqApp(storage: storage));
    await tester.pump();

    NavigationBar bar() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar().selectedIndex, 0);

    // One fixed header, outside the PageView (it must not slide
    // with the page swipe), showing the Home greeting title.
    expect(find.byType(CampusHeader), findsOneWidget);
    expect(
      find.descendant(
          of: find.byType(PageView), matching: find.byType(CampusHeader)),
      findsNothing,
    );
    final headerTopLeft = tester.getTopLeft(find.byType(CampusHeader));
    expect(find.textContaining('Administrator'), findsWidgets);

    // Swipe left on the page content -> next tab (Rooms).
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(bar().selectedIndex, 1);
    // Header stayed in place; only its title text changed.
    expect(tester.getTopLeft(find.byType(CampusHeader)), headerTopLeft);
    expect(
      find.descendant(
          of: find.byType(CampusHeader), matching: find.text('Rooms')),
      findsOneWidget,
    );

    // Swipe right -> back to Home.
    await tester.fling(find.byType(PageView), const Offset(400, 0), 1200);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(bar().selectedIndex, 0);

    // Tapping a bottom-bar destination animates to that page.
    await tester.tap(find.text('Energy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(bar().selectedIndex, 4);

    // Dispose so simulation timers are cancelled before teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
  });
}

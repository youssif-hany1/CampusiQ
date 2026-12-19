import 'dart:io';

import 'package:campusiq_mobile/blocs/building_cubit.dart';
import 'package:campusiq_mobile/config.dart';
import 'package:campusiq_mobile/data/api_service.dart';
import 'package:campusiq_mobile/data/mqtt_service.dart';
import 'package:campusiq_mobile/data/storage_service.dart';
import 'package:campusiq_mobile/features/energy/energy_page.dart';
import 'package:campusiq_mobile/models/app_settings.dart';
import 'package:campusiq_mobile/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  testWidgets('month selector opens picker and updates label + figures',
      (tester) async {
    late BuildingCubit cubit;
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('campusiq_energy');
      Hive.init(dir.path);
      await Hive.openBox('session');
      await Hive.openBox('settings');
      await Hive.openBox('schedules');
      await Hive.openBox('cache');
      cubit = BuildingCubit(
        StorageService(),
        ApiService(),
        MqttService(),
        const AppSettings(mode: DataMode.demo),
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: BlocProvider.value(value: cubit, child: const EnergyPage()),
        ),
      ),
    );
    await tester.pump();

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final now = DateTime.now();
    expect(find.text('${months[now.month - 1]} ${now.year}'), findsOneWidget);
    expect(find.text('9826.4 kWh'), findsOneWidget);

    // Tap the selector -> picker sheet appears.
    await tester.tap(find.byKey(const ValueKey('energy-month-selector')));
    await tester.pumpAndSettle();
    expect(find.text('Select month'), findsOneWidget);

    // Pick January of the shown year (or previous year if January now).
    if (now.month == 1) {
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dec'));
      await tester.pumpAndSettle();
      expect(find.text('December ${now.year - 1}'), findsOneWidget);
    } else {
      await tester.tap(find.text('Jan'));
      await tester.pumpAndSettle();
      expect(find.text('January ${now.year}'), findsOneWidget);
    }
    // Figures changed away from the current-month seed total.
    expect(find.text('9826.4 kWh'), findsNothing);
    expect(find.text('Daily average'), findsOneWidget);
  });
}

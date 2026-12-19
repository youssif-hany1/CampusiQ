import 'package:campusiq_mobile/data/preferences_service.dart';
import 'package:campusiq_mobile/features/maintenance/maintenance_report.dart';
import 'package:campusiq_mobile/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Label with ReportLabel {}

void main() {
  test('SharedPreferences remembers the last tab', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = PreferencesService();
    expect(await prefs.readLastTab(), 0);
    await prefs.saveLastTab(3);
    expect(await prefs.readLastTab(), 3);
  });

  test('MaintenanceReport implements Comparable (sort by id)', () {
    final reports = [
      const MaintenanceReport(id: 3, userId: 1, title: 'c', body: ''),
      const MaintenanceReport(id: 1, userId: 1, title: 'a', body: ''),
    ]..sort();
    expect(reports.first.id, 1);
  });

  test('ReportLabel mixin formats the label', () {
    expect(_Label().reportLabel(7), 'Report #7');
  });

  testWidgets('LiveClock shows a time (Stream.periodic)', (tester) async {
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: LiveClock())));
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('named routes table navigates by name', (tester) async {
    await tester.pumpWidget(MaterialApp(
      routes: {
        '/': (_) => Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.pushNamed(context, '/second'),
                child: const Text('go'),
              ),
            ),
        '/second': (_) => const Scaffold(body: Text('second screen')),
      },
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('second screen'), findsOneWidget);
  });
}

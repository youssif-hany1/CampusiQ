import 'package:campusiq_mobile/l10n.dart';
import 'package:campusiq_mobile/models/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(String lang) => MaterialApp(
      locale: Locale(lang),
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
        Locale('fr'),
        Locale('de'),
        Locale('es'),
        Locale('tr'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Column(children: [
            Text(context.t('Home')),
            Text(context.t('Energy')),
            Text(Directionality.of(context).name),
          ]),
        ),
      ),
    );

void main() {
  test('language persists in settings json, defaults English', () {
    expect(const AppSettings().language, 'en');
    for (final code in ['ar', 'fr', 'de', 'es', 'tr']) {
      final s = AppSettings.fromJson(AppSettings(language: code).toJson());
      expect(s.language, code);
    }
    expect(AppSettings.fromJson({'language': 'xx'}).language, 'en');
  });

  testWidgets('Arabic translates and is RTL', (tester) async {
    await tester.pumpWidget(app('ar'));
    await tester.pump();
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('الطاقة'), findsOneWidget);
    expect(find.text('rtl'), findsOneWidget);
  });

  testWidgets('French translates and stays LTR', (tester) async {
    await tester.pumpWidget(app('fr'));
    await tester.pump();
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Énergie'), findsOneWidget);
    expect(find.text('ltr'), findsOneWidget);
  });

  test('all 6 languages cover main-screen keys', () {
    const keys = [
      'Home',
      'Rooms',
      'Sensors',
      'Devices',
      'Energy',
      'Settings',
      'Sign In',
      'TOTAL CONSUMPTION',
      'Select month',
      'Language',
    ];
    for (final map in [
      arabicStrings,
      frenchStrings,
      germanStrings,
      spanishStrings,
      turkishStrings,
    ]) {
      for (final k in keys) {
        expect(map[k], isNotNull, reason: 'missing $k');
        expect(map[k], isNotEmpty);
      }
    }
  });
}

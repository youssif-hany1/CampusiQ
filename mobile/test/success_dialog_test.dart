import 'package:campusiq_mobile/widgets/success_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('centered success dialog: green check, message, Continue',
      (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => showSuccessDialog(
                context,
                message: 'Sign up successfully',
                onContinue: () => continued = true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('Sign up successfully'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    // Not a bottom snackbar.
    expect(find.byType(SnackBar), findsNothing);

    // Tapping outside does not dismiss it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(continued, isFalse);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(continued, isTrue);
  });
}

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emi_calculator/main.dart';

void main() {
  testWidgets('page responds to the up and down arrow keys',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EmiApp());

    final title = find.text('Loan details');
    final initialTop = tester.getTopLeft(title).dy;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, lessThan(initialTop));

    final scrolledTop = tester.getTopLeft(title).dy;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title).dy, greaterThan(scrolledTop));
  });

  testWidgets('page scrolls when dragging its content with a mouse',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EmiApp());

    final title = find.text('Loan details');
    final initialTop = tester.getTopLeft(title).dy;
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(title).dy, lessThan(initialTop));
  });

  testWidgets('calculator updates the estimate for valid loan details',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EmiApp());

    expect(find.text('Loan details'), findsOneWidget);
    expect(find.text('Your EMI will appear here'), findsOneWidget);

    final fields = find.byType(EditableText);
    await tester.enterText(fields.at(0), '1000000');
    await tester.enterText(fields.at(1), '10');
    await tester.enterText(fields.at(2), '5');
    await tester.pumpAndSettle();

    expect(find.text('Monthly EMI'), findsOneWidget);
    expect(find.text('Payment breakdown'), findsOneWidget);
    expect(find.text('Total payment'), findsOneWidget);
    expect(find.text('Repayment schedule'), findsOneWidget);
  });
}

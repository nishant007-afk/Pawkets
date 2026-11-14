import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habit_pet/ui/widgets/otp_digit_input.dart';

void main() {
  testWidgets('OtpDigitInput renders 6 distinct text fields', (tester) async {
    final controller = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: OtpDigitInput(controller: controller),
          ),
        ),
      ),
    );

    // Verify 6 TextFields are rendered
    final textFields = find.byType(TextField);
    expect(textFields, findsNWidgets(6));

    // Verify entering digits updates controller
    await tester.enterText(textFields.first, '5');
    await tester.pump();
    expect(controller.text, '5');

    // Test pasting 6 digits
    String? completedCode;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: OtpDigitInput(
              controller: controller,
              onCompleted: (code) => completedCode = code,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(textFields.first, '849201');
    await tester.pump();

    expect(controller.text, '849201');
    expect(completedCode, '849201');
  });

  testWidgets('OtpDigitInput displays error text when provided', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: OtpDigitInput(errorText: 'Invalid verification code'),
        ),
      ),
    );

    expect(find.text('Invalid verification code'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });
}

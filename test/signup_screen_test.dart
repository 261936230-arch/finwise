import 'package:finwise_app/screens/signup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('SignUpScreen', () {
    // Set up a mock for SharedPreferences
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('should show validation errors for empty fields', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));

      // Tap the create account button without filling in any fields
      final buttonFinder = find.byType(ElevatedButton);
      await tester.ensureVisible(buttonFinder);
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Expect to find validation error messages
      // There are 6 text fields + 2 dropdowns with required validators
      expect(find.text('This field is required'), findsNWidgets(8));
    });

    testWidgets('should show password mismatch error', (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));

      // Enter valid data into all fields except for the password confirmation
      await tester.enterText(find.bySemanticsLabel('Email Address'), 'test@example.com');
      await tester.enterText(find.bySemanticsLabel('Password'), 'password123');
      await tester.enterText(find.bySemanticsLabel('Repeat Password'), 'password456');
      await tester.enterText(find.bySemanticsLabel('Phone Number'), '1234567890');
      await tester.tap(find.bySemanticsLabel('Select Country'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pakistan').last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Select Currency'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PKR').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.bySemanticsLabel('Monthly Expenditure Limit'), '50000');
      await tester.enterText(find.bySemanticsLabel('Month Start Date'), '1');

      // Tap the create account button
      final buttonFinder = find.byType(ElevatedButton);
      await tester.ensureVisible(buttonFinder);
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      // Expect to find a password mismatch error message
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('should navigate to home screen after successful registration', (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: SignUpScreen(
          registerCallback: (context, email, password, extra) async {
            // Simulate successful signup navigation without Firebase.
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const _FakeHome(),
              ),
            );
          },
        ),
      ));

      // Enter valid data into all fields
      await tester.enterText(find.bySemanticsLabel('Email Address'), 'test@example.com');
      await tester.enterText(find.bySemanticsLabel('Password'), 'password123');
      await tester.enterText(find.bySemanticsLabel('Repeat Password'), 'password123');
      await tester.enterText(find.bySemanticsLabel('Phone Number'), '1234567890');
      await tester.tap(find.bySemanticsLabel('Select Country'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pakistan').last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Select Currency'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PKR').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.bySemanticsLabel('Monthly Expenditure Limit'), '50000');
      await tester.enterText(find.bySemanticsLabel('Month Start Date'), '1');

      // Tap the create account button
      final buttonFinder = find.byType(ElevatedButton);
      await tester.ensureVisible(buttonFinder);
      await tester.tap(buttonFinder);
      await tester.pumpAndSettle(); // Wait for navigation to complete

      // Expect to find a home screen indicator text
      expect(find.text('Fake Home'), findsOneWidget);
    });
  });
}

class _FakeHome extends StatelessWidget {
  const _FakeHome();
  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Fake Home')));
  }
}

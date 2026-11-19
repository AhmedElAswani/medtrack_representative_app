import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medtrack_representative_app/main.dart';
import 'package:medtrack_representative_app/views/screens/forgot_password_screen.dart';
import 'package:medtrack_representative_app/views/screens/login_screen.dart';
import 'package:medtrack_representative_app/views/screens/onboarding_screen.dart';
import 'package:medtrack_representative_app/views/screens/splash_screen.dart';

void main() {
  testWidgets('splash advances to onboarding and then login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MedTrackApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('login validates required and malformed email values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Email address is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
    await tester.enterText(find.byType(TextFormField).last, 'password');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('login succeeds locally with valid form values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.enterText(find.byType(TextFormField).first, 'rep@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'password');
    await tester.tap(find.text('Login'));
    await tester.pump();

    expect(find.text('Welcome, Ahmed Mohamed'), findsOneWidget);
  });

  testWidgets('forgot password validates email and confirms local reset', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));

    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();
    expect(find.text('Email address is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'rep@example.com');
    await tester.tap(find.text('Send Reset Link'));
    await tester.pumpAndSettle();
    expect(find.text('Reset link sent. Check your email.'), findsOneWidget);
  });
}

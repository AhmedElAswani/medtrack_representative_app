import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:medtrack_representative_app/main.dart';
import 'package:medtrack_representative_app/controllers/task_controller.dart';
import 'package:medtrack_representative_app/models/user_model.dart';
import 'package:medtrack_representative_app/views/screens/active_visit_screen.dart';
import 'package:medtrack_representative_app/views/screens/forgot_password_screen.dart';
import 'package:medtrack_representative_app/views/screens/gps_verification_screen.dart';
import 'package:medtrack_representative_app/views/screens/home_dashboard_screen.dart';
import 'package:medtrack_representative_app/views/screens/login_screen.dart';
import 'package:medtrack_representative_app/views/screens/onboarding_screen.dart';
import 'package:medtrack_representative_app/views/screens/splash_screen.dart';
import 'package:medtrack_representative_app/views/screens/tasks_screen.dart';
import 'package:medtrack_representative_app/views/screens/visit_completed_screen.dart';
import 'package:medtrack_representative_app/views/screens/visit_details_screen.dart';
import 'package:medtrack_representative_app/views/screens/visit_report_screen.dart';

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

  testWidgets('login opens dashboard with valid form values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.enterText(find.byType(TextFormField).first, 'rep@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'password');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeDashboardScreen), findsOneWidget);
    expect(find.text('Hello Ahmed Mohamed 👋'), findsOneWidget);
    expect(find.text('Today’s Tasks'), findsOneWidget);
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

  testWidgets('task filters and completion update mock data', (
    WidgetTester tester,
  ) async {
    final controller = TaskController();
    await tester.pumpWidget(
      MaterialApp(home: TasksScreen(taskController: controller)),
    );

    expect(controller.todayTaskCount, 5);
    expect(controller.completedTodayCount, 3);
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Visit Pharma Plus'), findsOneWidget);
    expect(find.text('Visit ABC Pharma'), findsNothing);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(controller.completedTodayCount, 4);
  });

  testWidgets('dashboard opens the task list and returns home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeDashboardScreen(
          user: const UserModel(
            name: 'Ahmed Mohamed',
            email: 'rep@example.com',
            role: 'Sales Representative',
          ),
          taskController: TaskController(),
        ),
      ),
    );

    await tester.ensureVisible(find.text('View My Tasks'));
    await tester.tap(find.text('View My Tasks'));
    await tester.pumpAndSettle();
    expect(find.byType(TasksScreen), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeDashboardScreen), findsOneWidget);
  });

  testWidgets('add task requires a title and adds it to the task list', (
    WidgetTester tester,
  ) async {
    final controller = TaskController();
    await tester.pumpWidget(
      MaterialApp(home: TasksScreen(taskController: controller)),
    );

    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Task name is required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Prepare samples');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Prepare samples'), findsOneWidget);
    expect(controller.todayTaskCount, 6);
  });

  testWidgets('visit workflow verifies, reports, and returns home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeDashboardScreen(
          user: const UserModel(
            name: 'Ahmed Mohamed',
            email: 'rep@example.com',
            role: 'Sales Representative',
          ),
          taskController: TaskController(),
        ),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('upcoming-visit-card')));
    await tester.tap(find.byKey(const Key('upcoming-visit-card')));
    await tester.pumpAndSettle();
    expect(find.byType(VisitDetailsScreen), findsOneWidget);

    await tester.tap(find.text('View on Map'));
    await tester.pumpAndSettle();
    expect(find.byType(GPSVerificationScreen), findsOneWidget);
    expect(find.text('Location Verified'), findsOneWidget);

    await tester.tap(find.text('Start Visit'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveVisitScreen), findsOneWidget);

    await tester.tap(find.text('End Visit'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitReportScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Submit Report'));
    await tester.tap(find.text('Submit Report'));
    await tester.pumpAndSettle();
    expect(find.text('Select at least one product'), findsOneWidget);
    expect(find.text('Select a feedback rating'), findsOneWidget);

    await tester.ensureVisible(find.text('Pain Relief'));
    await tester.tap(find.text('Pain Relief'));
    await tester.ensureVisible(find.byTooltip('Rate 4 stars'));
    await tester.tap(find.byTooltip('Rate 4 stars'));
    await tester.ensureVisible(find.text('Submit Report'));
    await tester.tap(find.text('Submit Report'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitCompletedScreen), findsOneWidget);

    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeDashboardScreen), findsOneWidget);
  });
}

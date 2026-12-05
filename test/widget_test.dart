import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:medtrack_representative_app/main.dart';
import 'package:medtrack_representative_app/blocs/auth/auth_bloc.dart';
import 'package:medtrack_representative_app/blocs/tasks/task_bloc.dart';
import 'package:medtrack_representative_app/blocs/visits/visit_bloc.dart';
import 'package:medtrack_representative_app/controllers/report_controller.dart';
import 'package:medtrack_representative_app/models/task_model.dart';
import 'package:medtrack_representative_app/models/user_model.dart';
import 'package:medtrack_representative_app/models/visit_model.dart';
import 'package:medtrack_representative_app/repositories/auth_repository.dart';
import 'package:medtrack_representative_app/repositories/task_repository.dart';
import 'package:medtrack_representative_app/repositories/visit_repository.dart';
import 'package:medtrack_representative_app/services/location_service.dart';
import 'package:medtrack_representative_app/theme/app_theme.dart';
import 'package:medtrack_representative_app/views/screens/active_visit_screen.dart';
import 'package:medtrack_representative_app/views/screens/forgot_password_screen.dart';
import 'package:medtrack_representative_app/views/screens/gps_verification_screen.dart';
import 'package:medtrack_representative_app/views/screens/home_dashboard_screen.dart';
import 'package:medtrack_representative_app/views/screens/login_screen.dart';
import 'package:medtrack_representative_app/views/screens/onboarding_screen.dart';
import 'package:medtrack_representative_app/views/screens/notifications_screen.dart';
import 'package:medtrack_representative_app/views/screens/performance_dashboard_screen.dart';
import 'package:medtrack_representative_app/views/screens/profile_screen.dart';
import 'package:medtrack_representative_app/views/screens/reports_history_screen.dart';
import 'package:medtrack_representative_app/views/screens/splash_screen.dart';
import 'package:medtrack_representative_app/views/screens/settings_screen.dart';
import 'package:medtrack_representative_app/views/screens/tasks_screen.dart';
import 'package:medtrack_representative_app/views/screens/visit_completed_screen.dart';
import 'package:medtrack_representative_app/views/screens/visit_details_screen.dart';
import 'package:medtrack_representative_app/views/screens/visit_report_screen.dart';
import 'package:medtrack_representative_app/views/widgets/representative_illustration.dart';

void main() {
  testWidgets('splash advances to onboarding and then login', (
    WidgetTester tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(const MedTrackApp());
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.byType(RepresentativeIllustration), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('login validates required and malformed email values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_loginScreenApp());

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
    await tester.pumpWidget(_loginScreenApp());
    await tester.enterText(find.byType(TextFormField).first, 'rep@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'password');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeDashboardScreen), findsOneWidget);
    expect(find.text('Hello Ahmed Mohamed 👋'), findsOneWidget);
    expect(find.text('Today’s Tasks'), findsOneWidget);
  });

  testWidgets('login displays backend authentication errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _loginScreenApp(
        _FakeAuthGateway(
          error: const AuthException('Invalid email or password.'),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField).first, 'rep@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'wrong-password');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid email or password.'), findsOneWidget);
  });

  testWidgets('forgot password clearly reports the unavailable backend flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));

    expect(
      find.text(
        'Password reset is not available in this app. Contact your manager for help.',
      ),
      findsOneWidget,
    );
    expect(find.text('Send Reset Link'), findsNothing);
  });

  testWidgets('task filters use assigned data and load task details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _withAppBlocs(
        MaterialApp(
          home: TasksScreen(
            reportController: ReportController(),
            user: const UserModel(
              name: 'Ahmed Mohamed',
              email: 'rep@example.com',
              role: 'Sales Representative',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Visit ABC Pharma'), findsOneWidget);
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('Visit Pharma Plus'), findsOneWidget);
    expect(find.text('Visit ABC Pharma'), findsNothing);

    await tester.tap(find.text('Visit Pharma Plus'));
    await tester.pumpAndSettle();
    expect(find.text('Assigned products'), findsOneWidget);
    expect(find.text('Sample Medicine'), findsOneWidget);
  });

  testWidgets(
    'dashboard navigation opens tasks, reports, profile, and alerts',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _withAppBlocs(
          MaterialApp(
            home: HomeDashboardScreen(
              user: const UserModel(
                name: 'Ahmed Mohamed',
                email: 'rep@example.com',
                role: 'Sales Representative',
              ),
              reportController: ReportController(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Quick Actions'), findsNothing);
      await tester.ensureVisible(find.byType(BottomNavigationBar));
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(find.byType(TasksScreen), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeDashboardScreen), findsOneWidget);

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportsHistoryScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
    },
  );

  testWidgets('dashboard picks up an assignment while the app stays open', (
    tester,
  ) async {
    final gateway = _PollingTaskGateway(_sampleTasks().take(1).toList());
    await tester.pumpWidget(
      _withAppBlocs(
        MaterialApp(
          home: HomeDashboardScreen(
            user: const UserModel(
              name: 'Ahmed Mohamed',
              email: 'rep@example.com',
              role: 'Sales Representative',
            ),
            reportController: ReportController(),
          ),
        ),
        taskGateway: gateway,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ABC Pharma'), findsOneWidget);
    expect(gateway.fetchCount, 1);

    gateway.tasks = [_assignedTask('55', 'Newly Assigned Pharma')];
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();

    expect(gateway.fetchCount, 2);
    expect(find.text('Newly Assigned Pharma'), findsOneWidget);
  });

  testWidgets(
    'opening tasks refreshes loaded data and polling keeps it current',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = _PollingTaskGateway(_sampleTasks().take(1).toList());
      await tester.pumpWidget(
        _withAppBlocs(
          MaterialApp(
            home: HomeDashboardScreen(
              user: const UserModel(
                name: 'Ahmed Mohamed',
                email: 'rep@example.com',
                role: 'Sales Representative',
              ),
              reportController: ReportController(),
            ),
          ),
          taskGateway: gateway,
        ),
      );
      await tester.pumpAndSettle();
      expect(gateway.fetchCount, 1);

      gateway.tasks = [_assignedTask('56', 'Fresh Assigned Pharma')];
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();

      expect(gateway.fetchCount, 2);
      expect(find.text('Visit Fresh Assigned Pharma'), findsOneWidget);

      gateway.tasks = [_assignedTask('56', 'Fresh Assigned Pharma')];
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();

      expect(gateway.fetchCount, 3);
      expect(find.text('Visit Fresh Assigned Pharma'), findsOneWidget);
    },
  );

  testWidgets(
    'assigned task list has no local creation or completion controls',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _withAppBlocs(
          MaterialApp(
            home: TasksScreen(
              reportController: ReportController(),
              user: const UserModel(
                name: 'Ahmed Mohamed',
                email: 'rep@example.com',
                role: 'Sales Representative',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      expect(
        find.text('Tasks are assigned by your organization.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('visit workflow verifies, reports, and returns home', (
    WidgetTester tester,
  ) async {
    final visitGateway = _FakeVisitGateway();
    await tester.pumpWidget(
      _withAppBlocs(
        MaterialApp(
          home: HomeDashboardScreen(
            user: const UserModel(
              name: 'Ahmed Mohamed',
              email: 'rep@example.com',
              role: 'Sales Representative',
            ),
            reportController: ReportController(),
          ),
        ),
        visitGateway: visitGateway,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('upcoming-visit-card')));
    await tester.tap(find.byKey(const Key('upcoming-visit-card')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Visit ABC Pharma'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitDetailsScreen), findsOneWidget);

    await tester.tap(find.text('Verify Location'));
    await tester.pumpAndSettle();
    expect(find.byType(GPSVerificationScreen), findsOneWidget);
    expect(find.text('Location verified with device GPS'), findsOneWidget);

    await tester.tap(find.text('Start Visit'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveVisitScreen), findsOneWidget);

    await tester.tap(find.text('End Visit'));
    await tester.pumpAndSettle();
    expect(
      find.text('Are you sure you want to end this visit?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveVisitScreen), findsOneWidget);

    await tester.tap(find.text('End Visit'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('End Visit'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(VisitReportScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Submit Report'));
    await tester.tap(find.text('Submit Report'));
    await tester.pumpAndSettle();
    expect(
      find.text('Select at least one product for the report summary.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Sample Medicine'));
    await tester.tap(find.text('Sample Medicine'));
    await tester.tap(find.byTooltip('Rate 4 stars'));
    await tester.ensureVisible(find.text('Submit Report'));
    await tester.tap(find.text('Submit Report'));
    await tester.pumpAndSettle();
    expect(find.byType(VisitCompletedScreen), findsOneWidget);
    expect(find.text('Report status: PendingReview'), findsOneWidget);
    expect(
      visitGateway.submittedSummary,
      'Products discussed: Sample Medicine',
    );

    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeDashboardScreen), findsOneWidget);
  });

  testWidgets('abandon requires a reason and submits it', (
    WidgetTester tester,
  ) async {
    final visit = _sampleVisit();
    final gateway = _FakeVisitGateway(activeVisit: visit);
    await tester.pumpWidget(
      _withAppBlocs(
        MaterialApp(home: ActiveVisitScreen(visit: visit)),
        visitGateway: gateway,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abandon Visit'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Abandon Visit'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A reason is required'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField),
      'Client was unavailable',
    );
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Abandon Visit'),
      ),
    );
    await tester.pumpAndSettle();
    expect(gateway.abandonedReason, 'Client was unavailable');
    expect(find.byType(ActiveVisitScreen), findsOneWidget);
  });

  testWidgets('report and performance screens surface configuration errors', (
    WidgetTester tester,
  ) async {
    final controller = ReportController();
    await tester.pumpWidget(
      MaterialApp(home: ReportsHistoryScreen(reportController: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Report history is not configured.'), findsOneWidget);

    await tester.tap(find.byTooltip('Performance'));
    await tester.pumpAndSettle();
    expect(find.byType(PerformanceDashboardScreen), findsOneWidget);
    expect(find.text('Performance data is not configured.'), findsOneWidget);
  });

  testWidgets('notifications screen reports unavailable API support', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NotificationsScreen()));

    expect(
      find.text('Notifications are not available in the Representative API.'),
      findsOneWidget,
    );
  });

  testWidgets('profile opens settings and unsupported options are disabled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          user: const UserModel(
            name: 'Ahmed Mohamed',
            email: 'rep@example.com',
            role: 'Sales Representative',
          ),
          reportController: ReportController(),
        ),
      ),
    );

    expect(find.text('Ahmed Mohamed'), findsOneWidget);
    expect(find.byType(RepresentativeAvatar), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Performance'), findsOneWidget);
    expect(find.text('Help & Support'), findsOneWidget);

    await tester.tap(find.text('Personal Information'));
    await tester.pumpAndSettle();
    expect(find.text('rep@example.com'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Performance'));
    await tester.pumpAndSettle();
    expect(find.byType(PerformanceDashboardScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Location Services'), findsOneWidget);
    expect(find.text('Dark Mode'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('About App'), findsOneWidget);

    final notificationsSwitch = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Notifications'),
    );
    expect(notificationsSwitch.value, isFalse);
    expect(notificationsSwitch.onChanged, isNull);
  });

  testWidgets('all screens fit a 390 by 844 mobile viewport', (
    WidgetTester tester,
  ) async {
    const user = UserModel(
      name: 'Ahmed Mohamed',
      email: 'rep@example.com',
      role: 'Sales Representative',
    );
    final reports = ReportController();
    final visit = _sampleVisit();
    final screens = <String, Widget>{
      'Splash': _loginScreenApp(),
      'Onboarding': const OnboardingScreen(),
      'Login': _loginScreenApp(),
      'Forgot Password': const ForgotPasswordScreen(),
      'Home Dashboard': _withAppBlocs(
        HomeDashboardScreen(user: user, reportController: reports),
      ),
      'Tasks': _withAppBlocs(
        TasksScreen(reportController: reports, user: user),
      ),
      'Visit Details': _withAppBlocs(
        VisitDetailsScreen(task: _sampleTasks().first),
      ),
      'GPS Verification': _withAppBlocs(
        GPSVerificationScreen(task: _sampleTaskDetails()),
      ),
      'Active Visit': _withAppBlocs(
        ActiveVisitScreen(visit: visit),
        visitGateway: _FakeVisitGateway(activeVisit: visit),
      ),
      'Visit Report': _withAppBlocs(
        VisitReportScreen(visit: visit),
        visitGateway: _FakeVisitGateway(activeVisit: visit),
      ),
      'Visit Completed': VisitCompletedScreen(
        visit: visit,
        receipt: _sampleReceipt(visit.visitId),
      ),
      'Reports History': ReportsHistoryScreen(reportController: reports),
      'Performance Dashboard': PerformanceDashboardScreen(
        reportController: reports,
      ),
      'Notifications': const NotificationsScreen(),
      'Profile': ProfileScreen(user: user, reportController: reports),
      'Settings': const SettingsScreen(),
    };

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    for (final screen in screens.entries) {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: screen.value),
      );
      await tester.pump();
      final layoutException = tester.takeException();
      expect(
        layoutException,
        isNull,
        reason:
            '${screen.key} should not overflow at 390 by 844: '
            '${layoutException?.toString()}',
      );
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _loginScreenApp([AuthGateway? authGateway]) {
  return ChangeNotifierProvider<ReportController>(
    create: (_) => ReportController(),
    child: MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) =>
              AuthBloc(authGateway: authGateway ?? _FakeAuthGateway()),
        ),
        BlocProvider<TaskBloc>(
          create: (_) => TaskBloc(taskGateway: _FakeTaskGateway()),
        ),
        BlocProvider<VisitBloc>(
          create: (_) => VisitBloc(
            visitGateway: _FakeVisitGateway(),
            locationGateway: _FakeLocationGateway(),
          )..add(ActiveVisitRequested()),
        ),
      ],
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
}

Widget _withAppBlocs(
  Widget child, {
  TaskGateway? taskGateway,
  VisitGateway? visitGateway,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<TaskBloc>(
        create: (_) => TaskBloc(taskGateway: taskGateway ?? _FakeTaskGateway()),
      ),
      BlocProvider<VisitBloc>(
        create: (_) => VisitBloc(
          visitGateway: visitGateway ?? _FakeVisitGateway(),
          locationGateway: _FakeLocationGateway(),
        )..add(ActiveVisitRequested()),
      ),
    ],
    child: child,
  );
}

class _FakeTaskGateway implements TaskGateway {
  @override
  Future<List<TaskModel>> fetchTasks() async => _sampleTasks();

  @override
  Future<TaskModel> fetchTaskDetails(TaskModel task) async {
    return TaskModel(
      id: task.id,
      apiId: task.apiId,
      title: task.title,
      customerName: task.customerName,
      schedule: task.schedule,
      scheduledDate: task.scheduledDate,
      isToday: task.isToday,
      status: task.status,
      customerAddress: task.customerAddress,
      customerPhone: task.customerPhone,
      customerLatitude: 30.0444,
      customerLongitude: 31.2357,
      medicines: const [
        TaskMedicine(id: 5, name: 'Sample Medicine', strength: '500 mg'),
      ],
    );
  }
}

class _PollingTaskGateway implements TaskGateway {
  _PollingTaskGateway(this.tasks);

  List<TaskModel> tasks;
  int fetchCount = 0;

  @override
  Future<List<TaskModel>> fetchTasks() async {
    fetchCount++;
    return List.of(tasks);
  }

  @override
  Future<TaskModel> fetchTaskDetails(TaskModel task) async => task;
}

TaskModel _assignedTask(String id, String customerName) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return TaskModel(
    id: id,
    apiId: int.parse(id),
    title: 'Visit $customerName',
    customerName: customerName,
    schedule: 'Today',
    scheduledDate: today,
    isToday: true,
    status: 'Scheduled',
  );
}

List<TaskModel> _sampleTasks() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  return [
    TaskModel(
      id: '42',
      apiId: 42,
      title: 'Visit ABC Pharma',
      customerName: 'ABC Pharma',
      schedule: 'Today • ${today.month}/${today.day}',
      scheduledDate: today,
      isToday: true,
      status: 'Scheduled',
      customerAddress: '1 Main Street',
    ),
    TaskModel(
      id: '43',
      apiId: 43,
      title: 'Visit XYZ Medical',
      customerName: 'XYZ Medical',
      schedule: 'Today • ${today.month}/${today.day}',
      scheduledDate: today,
      isToday: true,
      status: 'Scheduled',
    ),
    TaskModel(
      id: '44',
      apiId: 44,
      title: 'Visit Pharma Plus',
      customerName: 'Pharma Plus',
      schedule: 'Tomorrow • ${tomorrow.month}/${tomorrow.day}',
      scheduledDate: tomorrow,
      isToday: false,
      status: 'Scheduled',
    ),
  ];
}

TaskModel _sampleTaskDetails() {
  final task = _sampleTasks().first;
  return TaskModel(
    id: task.id,
    apiId: task.apiId,
    title: task.title,
    customerName: task.customerName,
    schedule: task.schedule,
    scheduledDate: task.scheduledDate,
    isToday: task.isToday,
    status: task.status,
    customerAddress: task.customerAddress,
    customerLatitude: 30.0444,
    customerLongitude: 31.2357,
    medicines: const [
      TaskMedicine(id: 5, name: 'Sample Medicine', strength: '500 mg'),
    ],
  );
}

VisitModel _sampleVisit([TaskModel? task]) {
  final visitTask = task ?? _sampleTaskDetails();
  return VisitModel(
    visitId: 90,
    taskId: visitTask.apiId!,
    status: 'InProgress',
    startedAtUtc: DateTime.now().toUtc(),
    scheduledDate: visitTask.scheduledDate,
    checkInLatitude: 30.0444,
    checkInLongitude: 31.2357,
    checkInAccuracyMeters: 12.5,
    customerName: visitTask.customerName,
    customerAddress: visitTask.customerAddress,
    customerPhone: visitTask.customerPhone,
    customerLatitude: visitTask.customerLatitude,
    customerLongitude: visitTask.customerLongitude,
    medicines: visitTask.medicines,
  );
}

ReportReceipt _sampleReceipt(int visitId) {
  return ReportReceipt(
    reportId: 123,
    visitId: visitId,
    status: 'PendingReview',
    submittedAtUtc: DateTime.now().toUtc(),
  );
}

class _FakeLocationGateway implements LocationGateway {
  @override
  Future<DeviceLocation> currentLocation() async {
    return const DeviceLocation(
      latitude: 30.0444,
      longitude: 31.2357,
      accuracyMeters: 12.5,
    );
  }
}

class _FakeVisitGateway implements VisitGateway {
  _FakeVisitGateway({this.activeVisit});

  final VisitModel? activeVisit;
  String? submittedSummary;
  String? submittedNotes;
  String? submittedNextStep;
  String? abandonedReason;

  @override
  Future<VisitModel?> fetchActiveVisit() async => activeVisit;

  @override
  Future<VisitModel> startVisit(TaskModel task, DeviceLocation location) async {
    return _sampleVisit(task);
  }

  @override
  Future<void> abandonVisit(int visitId, String reason) async {
    abandonedReason = reason;
  }

  @override
  Future<ReportReceipt> submitReport({
    required int visitId,
    required String summary,
    required String? notes,
    required String? nextStep,
  }) async {
    submittedSummary = summary;
    submittedNotes = notes;
    submittedNextStep = nextStep;
    return _sampleReceipt(visitId);
  }
}

class _FakeAuthGateway implements AuthGateway {
  _FakeAuthGateway({this.error});

  final AuthException? error;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    if (error != null) throw error!;
    return UserModel(
      name: 'Ahmed Mohamed',
      email: email,
      role: 'Sales Representative',
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel?> restoreSession() async => null;
}

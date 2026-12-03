import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:medtrack_representative_app/controllers/report_controller.dart';
import 'package:medtrack_representative_app/core/network/api_client.dart';
import 'package:medtrack_representative_app/core/network/api_constants.dart';
import 'package:medtrack_representative_app/core/network/token_storage.dart';
import 'package:medtrack_representative_app/models/representative_insights.dart';
import 'package:medtrack_representative_app/repositories/representative_insights_repository.dart';
import 'package:medtrack_representative_app/theme/app_theme.dart';
import 'package:medtrack_representative_app/views/screens/performance_dashboard_screen.dart';
import 'package:medtrack_representative_app/views/screens/reports_history_screen.dart';
import 'package:material_ui/material_ui.dart';

class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this.responses);

  final List<String> responses;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      responses.removeAt(0),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeInsightsGateway implements RepresentativeInsightsGateway {
  @override
  Future<List<RepresentativeReportHistoryItem>> fetchReportHistory() async => [
    RepresentativeReportHistoryItem(
      reportId: 7,
      visitId: 3,
      versionNumber: 2,
      status: 'Approved',
      submittedAtUtc: DateTime.utc(2026, 12, 1),
      customerName: 'Northstar Clinic',
      summary: 'Discussed product availability.',
      notes: 'Requested updated materials.',
      nextStep: 'Follow up next week.',
      reviewedAtUtc: DateTime.utc(2026, 12, 2),
      reviewComment: 'Good detail.',
      evaluationScore: 4,
      evaluationComment: 'Clear report.',
    ),
  ];

  @override
  Future<RepresentativePerformanceSummary> fetchPerformance() async =>
      const RepresentativePerformanceSummary(
        totalVisits: 15,
        completedVisits: 12,
        abandonedVisits: 3,
        onTimeRate: 80.5,
        averageRating: 4.25,
        pendingReports: 2,
        approvedReports: 8,
      );
}

class _PendingReportsGateway implements RepresentativeInsightsGateway {
  final Completer<List<RepresentativeReportHistoryItem>> reports =
      Completer<List<RepresentativeReportHistoryItem>>();

  @override
  Future<List<RepresentativeReportHistoryItem>> fetchReportHistory() =>
      reports.future;

  @override
  Future<RepresentativePerformanceSummary> fetchPerformance() =>
      throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test(
    'insights repository matches representative endpoint contracts',
    () async {
      final adapter = _QueueAdapter([
        jsonEncode([
          {
            'reportId': 7,
            'visitId': 3,
            'versionNumber': 2,
            'status': 'Approved',
            'submittedAtUtc': '2026-12-01T10:00:00Z',
            'customerName': 'Northstar Clinic',
            'summary': 'Discussed availability.',
            'notes': 'Requested materials.',
            'nextStep': 'Follow up.',
            'reviewedAtUtc': '2026-12-02T10:00:00Z',
            'reviewComment': 'Good detail.',
            'evaluationScore': 4,
            'evaluationComment': 'Clear report.',
          },
        ]),
        jsonEncode({
          'totalVisits': 15,
          'completedVisits': 12,
          'abandonedVisits': 3,
          'onTimeRate': 80.5,
          'averageRating': 4.25,
          'pendingReports': 2,
          'approvedReports': 8,
        }),
      ]);
      final apiClient = ApiClient(
        tokenStorage: TokenStorage(),
        dio: Dio()..httpClientAdapter = adapter,
      );
      final repository = RepresentativeInsightsRepository(apiClient: apiClient);

      final reports = await repository.fetchReportHistory();
      final performance = await repository.fetchPerformance();

      expect(adapter.requests.map((request) => request.path), [
        ReportEndpoints.history,
        ReportEndpoints.performance,
      ]);
      expect(reports.single.reportId, 7);
      expect(reports.single.evaluationScore, 4);
      expect(reports.single.reviewComment, 'Good detail.');
      expect(performance.onTimeRate, 80.5);
      expect(performance.averageRating, 4.25);
    },
  );

  testWidgets('representative sees report history details from the API', (
    tester,
  ) async {
    final controller = ReportController(repository: _FakeInsightsGateway());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ReportsHistoryScreen(reportController: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Northstar Clinic'), findsOneWidget);
    expect(find.textContaining('Approved'), findsOneWidget);
    await tester.tap(find.text('Northstar Clinic'));
    await tester.pumpAndSettle();
    expect(find.text('Requested updated materials.'), findsOneWidget);
    expect(find.text('Evaluation Comment'), findsOneWidget);
    expect(find.text('Clear report.'), findsOneWidget);
    controller.dispose();
  });

  testWidgets('representative sees API performance summary', (tester) async {
    final controller = ReportController(repository: _FakeInsightsGateway());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: PerformanceDashboardScreen(reportController: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('15'), findsOneWidget);
    expect(find.text('80.5%'), findsOneWidget);
    expect(find.text('4.3 / 5'), findsOneWidget);
    expect(find.text('Reports awaiting review'), findsOneWidget);
    controller.dispose();
  });

  test(
    'clearing an account session removes cached representative insights',
    () async {
      final controller = ReportController(repository: _FakeInsightsGateway());
      await controller.loadReports();
      await controller.loadPerformance();
      expect(controller.reports, hasLength(1));
      expect(controller.performance?.totalVisits, 15);

      controller.clear();

      expect(controller.reports, isEmpty);
      expect(controller.performance, isNull);
      controller.dispose();
    },
  );

  test(
    'an in-flight report response cannot repopulate cleared session data',
    () async {
      final gateway = _PendingReportsGateway();
      final controller = ReportController(repository: gateway);
      final loading = controller.loadReports();
      controller.clear();
      gateway.reports.complete(
        await _FakeInsightsGateway().fetchReportHistory(),
      );

      await loading;

      expect(controller.reports, isEmpty);
      expect(controller.reportsLoading, isFalse);
      controller.dispose();
    },
  );
}

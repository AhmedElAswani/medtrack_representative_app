import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtrack_representative_app/core/network/api_client.dart';
import 'package:medtrack_representative_app/core/network/idempotency_storage.dart';
import 'package:medtrack_representative_app/core/network/token_storage.dart';
import 'package:medtrack_representative_app/models/task_model.dart';
import 'package:medtrack_representative_app/models/visit_model.dart';
import 'package:medtrack_representative_app/repositories/visit_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<RequestOptions> requests;
  late Object? Function(RequestOptions options) respond;
  late VisitRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    requests = [];
    respond = (_) => null;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: respond(options),
              ),
            );
          },
        ),
      );
    repository = VisitRepository(
      apiClient: ApiClient(tokenStorage: TokenStorage(), dio: dio),
      idempotencyStorage: IdempotencyStorage(),
    );
  });

  test('active visit accepts the documented null response', () async {
    expect(await repository.fetchActiveVisit(), isNull);
    expect(requests.single.path, endsWith('/api/representative/visits/active'));
  });

  test('active visit parses its customer and frozen medicines', () async {
    respond = (_) => {
      'visitId': 90,
      'taskId': 42,
      'status': 'InProgress',
      'startedAtUtc': '2025-01-02T10:00:00Z',
      'scheduledDate': '2025-01-02',
      'checkInLatitude': 30.0444,
      'checkInLongitude': 31.2357,
      'checkInAccuracyMeters': 12.5,
      'customer': {
        'id': 7,
        'name': 'ABC Pharma',
        'address': '1 Main Street',
        'phone': '123-456',
        'latitude': 30.0444,
        'longitude': 31.2357,
      },
      'medicines': [
        {
          'medicineId': 5,
          'name': 'Sample Medicine',
          'strength': '500 mg',
          'dosageForm': 'Tablet',
          'description': 'Sample description',
        },
      ],
    };

    final visit = await repository.fetchActiveVisit();

    expect(visit?.customerName, 'ABC Pharma');
    expect(visit?.medicines.single.name, 'Sample Medicine');
  });

  test('visit start sends rounded GPS body with an idempotency key', () async {
    respond = (_) => {
      'visitId': 90,
      'taskId': 42,
      'status': 'InProgress',
      'startedAtUtc': '2025-01-02T10:00:00Z',
      'checkInLatitude': 30.044401,
      'checkInLongitude': 31.235702,
      'checkInAccuracyMeters': 12.35,
    };

    final visit = await repository.startVisit(
      _task(),
      const DeviceLocation(
        latitude: 30.0444007,
        longitude: 31.2357018,
        accuracyMeters: 12.345,
      ),
    );

    expect(visit.visitId, 90);
    expect(requests.single.data, {
      'latitude': 30.044401,
      'longitude': 31.235702,
      'accuracyMeters': 12.35,
    });
    expect(requests.single.headers['Idempotency-Key'], isNotEmpty);
  });

  test(
    'report sends only the documented fields with an idempotency key',
    () async {
      respond = (_) => {
        'reportId': 123,
        'visitId': 90,
        'status': 'PendingReview',
        'submittedAtUtc': '2025-01-02T10:15:00Z',
      };

      final receipt = await repository.submitReport(
        visitId: 90,
        summary: '  Discussed Product A  ',
        notes: '  Requested follow-up  ',
        nextStep: '  Call next week  ',
      );

      expect(receipt.reportId, 123);
      expect(requests.single.data, {
        'summary': 'Discussed Product A',
        'notes': 'Requested follow-up',
        'nextStep': 'Call next week',
      });
      expect(requests.single.headers['Idempotency-Key'], isNotEmpty);
    },
  );

  test('abandon trims and sends the required reason', () async {
    respond = (_) => {
      'visitId': 90,
      'status': 'Abandoned',
      'abandonedAtUtc': '2025-01-02T10:15:00Z',
      'abandonReason': 'Client was unavailable',
    };

    await repository.abandonVisit(90, '  Client was unavailable  ');

    expect(requests.single.data, {'reason': 'Client was unavailable'});
    expect(
      requests.single.path,
      endsWith('/api/representative/visits/90/abandon'),
    );
  });

  test('retry reuses its key and rejects changed request data', () async {
    var failedAttempts = 2;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            if (failedAttempts > 0) {
              failedAttempts--;
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.connectionError,
                ),
              );
              return;
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: respond(options),
              ),
            );
          },
        ),
      );
    repository = VisitRepository(
      apiClient: ApiClient(tokenStorage: TokenStorage(), dio: dio),
      idempotencyStorage: IdempotencyStorage(),
    );

    final location = const DeviceLocation(
      latitude: 30.0444,
      longitude: 31.2357,
      accuracyMeters: 12,
    );
    await expectLater(
      repository.startVisit(_task(), location),
      throwsA(isA<VisitApiException>()),
    );
    await expectLater(
      repository.startVisit(_task(), location),
      throwsA(isA<VisitApiException>()),
    );
    final firstKey = requests[0].headers['Idempotency-Key'];
    final retryKey = requests[1].headers['Idempotency-Key'];

    await expectLater(
      repository.startVisit(
        _task(),
        const DeviceLocation(
          latitude: 30.0445,
          longitude: 31.2357,
          accuracyMeters: 12,
        ),
      ),
      throwsA(isA<IdempotencyException>()),
    );
    expect(requests, hasLength(2));
    expect(firstKey, isNotEmpty);
    expect(retryKey, firstKey);
  });

  test(
    'definitive client rejection clears its key for corrected GPS data',
    () async {
      var requestNumber = 0;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              requests.add(options);
              requestNumber++;
              if (requestNumber == 1) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 422,
                      data: {'message': 'GPS accuracy exceeded.'},
                    ),
                  ),
                );
                return;
              }
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'visitId': 90,
                    'taskId': 42,
                    'status': 'InProgress',
                    'startedAtUtc': '2025-01-02T10:00:00Z',
                    'checkInLatitude': 30.0444,
                    'checkInLongitude': 31.2357,
                    'checkInAccuracyMeters': 12,
                  },
                ),
              );
            },
          ),
        );
      repository = VisitRepository(
        apiClient: ApiClient(tokenStorage: TokenStorage(), dio: dio),
        idempotencyStorage: IdempotencyStorage(),
      );

      await expectLater(
        repository.startVisit(
          _task(),
          const DeviceLocation(
            latitude: 30.0444,
            longitude: 31.2357,
            accuracyMeters: 100.1,
          ),
        ),
        throwsA(
          isA<VisitApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            422,
          ),
        ),
      );
      await repository.startVisit(
        _task(),
        const DeviceLocation(
          latitude: 30.0444,
          longitude: 31.2357,
          accuracyMeters: 12,
        ),
      );

      expect(requests, hasLength(2));
      expect(
        requests[0].headers['Idempotency-Key'],
        isNot(requests[1].headers['Idempotency-Key']),
      );
    },
  );
}

TaskModel _task() {
  final today = DateTime.now();
  return TaskModel(
    id: '42',
    apiId: 42,
    title: 'Visit ABC Pharma',
    customerName: 'ABC Pharma',
    schedule: 'Today',
    scheduledDate: DateTime(today.year, today.month, today.day),
    isToday: true,
    status: 'Scheduled',
    customerLatitude: 30.0444,
    customerLongitude: 31.2357,
  );
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medtrack_representative_app/core/network/api_client.dart';
import 'package:medtrack_representative_app/core/network/api_constants.dart';
import 'package:medtrack_representative_app/core/network/token_storage.dart';
import 'package:medtrack_representative_app/models/task_model.dart';
import 'package:medtrack_representative_app/repositories/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'loads all upcoming tasks in one request and uses company-day flags',
    () async {
      final today = DateTime.now();
      final todayString = _formatDate(today);
      final dayEight = _formatDate(today.add(const Duration(days: 8)));
      final dayThirty = _formatDate(today.add(const Duration(days: 30)));
      var requests = 0;
      final repository = TaskRepository(
        apiClient: _apiClient((request) async {
          expect(request.path, TaskEndpoints.list);
          requests++;
          expect(request.queryParameters['date'], isNull);
          return _jsonResponse([
            _taskJson(42, todayString, isToday: true),
            _taskJson(43, dayEight, isToday: false),
            _taskJson(44, dayThirty, isToday: false),
          ]);
        }),
      );

      final tasks = await repository.fetchTasks();

      expect(requests, 1);
      expect(tasks, hasLength(3));
      expect(tasks.map((task) => task.id).toSet(), hasLength(3));
      expect(tasks.first.isToday, isTrue);
      expect(tasks.first.customerName, 'Client Name');
      expect(tasks.skip(1).every((task) => !task.isToday), isTrue);
      expect(tasks.last.scheduledDate, DateTime.parse(dayThirty));
    },
  );

  test(
    'task details parse customer coordinates and assigned medicines',
    () async {
      final repository = TaskRepository(
        apiClient: _apiClient((request) async {
          expect(request.method, 'GET');
          expect(request.path, TaskEndpoints.details(42));
          return _jsonResponse({
            'id': 42,
            'scheduledDate': '2026-12-01',
            'status': 'Scheduled',
            'customer': {
              'id': 7,
              'name': 'Client Name',
              'address': '1 Main Street',
              'phone': '+201000000000',
              'latitude': 30.0444,
              'longitude': 31.2357,
            },
            'medicines': [
              {
                'medicineId': 5,
                'name': 'Medicine Name',
                'strength': '500 mg',
                'dosageForm': 'Tablet',
                'description': null,
              },
            ],
            'createdAtUtc': '2026-11-27T12:00:00Z',
            'updatedAtUtc': '2026-11-27T12:30:00Z',
          });
        }),
      );
      final task = TaskModel(
        id: '42',
        apiId: 42,
        title: 'Visit Client Name',
        customerName: 'Client Name',
        schedule: 'Today',
        scheduledDate: DateTime(2026, 12, 1),
        isToday: true,
        status: 'Scheduled',
      );

      final details = await repository.fetchTaskDetails(task);

      expect(details.customerAddress, '1 Main Street');
      expect(details.customerLatitude, 30.0444);
      expect(details.customerLongitude, 31.2357);
      expect(details.medicines.single.name, 'Medicine Name');
      expect(details.medicines.single.strength, '500 mg');
    },
  );
}

Map<String, Object?> _taskJson(
  int id,
  String date, {
  required bool isToday,
}) => {
  'id': id,
  'scheduledDate': date,
  'isToday': isToday,
  'status': 'Scheduled',
  'customer': {'id': 7, 'name': 'Client Name', 'address': null, 'phone': null},
};

ApiClient _apiClient(
  Future<ResponseBody> Function(RequestOptions request) respond,
) {
  final dio = Dio();
  dio.httpClientAdapter = _CallbackAdapter(respond);
  return ApiClient(tokenStorage: TokenStorage(), dio: dio);
}

ResponseBody _jsonResponse(Object body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

String _formatDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions request) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

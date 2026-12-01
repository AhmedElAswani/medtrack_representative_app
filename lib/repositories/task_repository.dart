import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_constants.dart';
import '../models/task_model.dart';

abstract interface class TaskGateway {
  Future<List<TaskModel>> fetchTasks();

  Future<TaskModel> fetchTaskDetails(TaskModel task);
}

class TaskRepository implements TaskGateway {
  TaskRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<TaskModel>> fetchTasks() async {
    final today = DateTime.now();
    final requests = <Future<List<TaskModel>>>[
      _fetchTasksForDate(isToday: true),
      for (var daysAhead = 1; daysAhead <= 7; daysAhead++)
        _fetchTasksForDate(
          date: DateTime(today.year, today.month, today.day + daysAhead),
          isToday: false,
        ),
    ];

    final taskLists = await Future.wait(requests);
    final tasks = taskLists.expand((tasks) => tasks).toList();
    tasks.sort(
      (left, right) => left.scheduledDate.compareTo(right.scheduledDate),
    );
    return tasks;
  }

  @override
  Future<TaskModel> fetchTaskDetails(TaskModel task) async {
    final taskId = task.apiId;
    if (taskId == null || taskId <= 0) {
      throw const TaskApiException('This task is not available on the server.');
    }

    try {
      final response = await apiClient.dio.get(TaskEndpoints.details(taskId));
      final taskJson = _jsonObject(response.data);
      return TaskModel.fromApiJson(taskJson, isToday: task.isToday);
    } on DioException catch (error) {
      throw _requestError(error);
    } on FormatException {
      throw const TaskApiException(
        'The server returned an invalid task response.',
      );
    }
  }

  Future<List<TaskModel>> _fetchTasksForDate({
    DateTime? date,
    required bool isToday,
  }) async {
    try {
      final response = await apiClient.dio.get(
        TaskEndpoints.list,
        queryParameters: date == null ? null : {'date': _formatDate(date)},
      );
      final data = response.data;
      if (data is! List) {
        throw const FormatException('Expected a task list.');
      }

      return data
          .map((item) {
            if (item is! Map) {
              throw const FormatException('Invalid task list item.');
            }
            return TaskModel.fromApiJson(_jsonObject(item), isToday: isToday);
          })
          .toList(growable: false);
    } on DioException catch (error) {
      throw _requestError(error);
    } on FormatException {
      throw const TaskApiException('The server returned an invalid task list.');
    }
  }

  Map<String, dynamic> _jsonObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const FormatException('Expected a JSON object.');
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  TaskApiException _requestError(DioException error) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return const TaskApiException(
        'Your session has expired. Please sign in again.',
      );
    }
    if (statusCode == 403) {
      return const TaskApiException(
        'Your account is not permitted to access these tasks.',
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const TaskApiException('The connection to MedTrack timed out.');
    }
    if (error.type == DioExceptionType.connectionError) {
      return const TaskApiException(
        'Could not reach MedTrack. Check your network connection.',
      );
    }

    final data = error.response?.data;
    if (data is Map && data['message'] is String) {
      return TaskApiException(data['message'] as String);
    }
    return const TaskApiException('Unable to load tasks. Please try again.');
  }
}

class TaskApiException implements Exception {
  const TaskApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

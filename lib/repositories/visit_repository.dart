import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_constants.dart';
import '../core/network/idempotency_storage.dart';
import '../models/task_model.dart';
import '../models/visit_model.dart';

abstract interface class VisitGateway {
  Future<VisitModel?> fetchActiveVisit();

  Future<VisitModel> startVisit(TaskModel task, DeviceLocation location);

  Future<void> abandonVisit(int visitId, String reason);

  Future<ReportReceipt> submitReport({
    required int visitId,
    required String summary,
    required String? notes,
    required String? nextStep,
  });
}

class VisitRepository implements VisitGateway {
  VisitRepository({required this.apiClient, required this.idempotencyStorage});

  final ApiClient apiClient;
  final IdempotencyStorage idempotencyStorage;

  @override
  Future<VisitModel?> fetchActiveVisit() async {
    try {
      final response = await apiClient.dio.get(VisitEndpoints.active);
      if (response.data == null) return null;
      return VisitModel.fromActiveJson(_jsonObject(response.data));
    } on DioException catch (error) {
      throw _requestError(error);
    } on FormatException {
      throw const VisitApiException(
        'The server returned an invalid active-visit response.',
      );
    }
  }

  @override
  Future<VisitModel> startVisit(TaskModel task, DeviceLocation location) async {
    final taskId = task.apiId;
    if (taskId == null || taskId <= 0) {
      throw const VisitApiException(
        'This task is not available on the server.',
      );
    }

    final body = <String, Object?>{
      'latitude': _round(location.latitude, 6),
      'longitude': _round(location.longitude, 6),
      'accuracyMeters': _round(location.accuracyMeters, 2),
    };
    final operation = 'visit-start-$taskId';
    final idempotencyKey = await idempotencyStorage.getOrCreate(
      operation: operation,
      body: body,
    );

    try {
      final response = await apiClient.dio.post(
        TaskEndpoints.startVisit(taskId),
        data: body,
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );
      final visit = VisitModel.fromStartJson(_jsonObject(response.data), task);
      await idempotencyStorage.clear(operation);
      return visit;
    } on DioException catch (error) {
      await _clearRejectedRequestKey(error, operation);
      throw _requestError(error);
    } on FormatException {
      throw const VisitApiException(
        'The server returned an invalid visit-start response.',
      );
    }
  }

  @override
  Future<void> abandonVisit(int visitId, String reason) async {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty || trimmedReason.length > 500) {
      throw const VisitApiException(
        'Enter an abandonment reason of 1 to 500 characters.',
      );
    }

    try {
      final response = await apiClient.dio.post(
        VisitEndpoints.abandon(visitId),
        data: {'reason': trimmedReason},
      );
      final result = _jsonObject(response.data);
      if (result['visitId'] != visitId || result['status'] != 'Abandoned') {
        throw const FormatException('Invalid visit-abandon response.');
      }
    } on DioException catch (error) {
      throw _requestError(error);
    } on FormatException {
      throw const VisitApiException(
        'The server returned an invalid visit-abandon response.',
      );
    }
  }

  @override
  Future<ReportReceipt> submitReport({
    required int visitId,
    required String summary,
    required String? notes,
    required String? nextStep,
  }) async {
    final trimmedSummary = summary.trim();
    final trimmedNotes = notes?.trim();
    final trimmedNextStep = nextStep?.trim();
    if (trimmedSummary.isEmpty || trimmedSummary.length > 2000) {
      throw const VisitApiException(
        'The visit summary must be between 1 and 2000 characters.',
      );
    }
    if ((trimmedNotes?.length ?? 0) > 4000) {
      throw const VisitApiException('Notes must be 4000 characters or fewer.');
    }
    if ((trimmedNextStep?.length ?? 0) > 1000) {
      throw const VisitApiException(
        'The next step must be 1000 characters or fewer.',
      );
    }

    final body = <String, Object?>{
      'summary': trimmedSummary,
      'notes': trimmedNotes == null || trimmedNotes.isEmpty
          ? null
          : trimmedNotes,
      'nextStep': trimmedNextStep == null || trimmedNextStep.isEmpty
          ? null
          : trimmedNextStep,
    };
    final operation = 'visit-report-$visitId';
    final idempotencyKey = await idempotencyStorage.getOrCreate(
      operation: operation,
      body: body,
    );

    try {
      final response = await apiClient.dio.post(
        ReportEndpoints.submit(visitId),
        data: body,
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );
      final receipt = ReportReceipt.fromJson(_jsonObject(response.data));
      if (receipt.visitId != visitId) {
        throw const FormatException('Report visit ID did not match.');
      }
      await idempotencyStorage.clear(operation);
      return receipt;
    } on DioException catch (error) {
      await _clearRejectedRequestKey(error, operation);
      throw _requestError(error);
    } on FormatException {
      throw const VisitApiException(
        'The server returned an invalid report-submission response.',
      );
    }
  }

  Map<String, dynamic> _jsonObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const FormatException('Expected a JSON object.');
  }

  double _round(double value, int decimalPlaces) {
    final multiplier = decimalPlaces == 6 ? 1000000 : 100;
    return (value * multiplier).roundToDouble() / multiplier;
  }

  Future<void> _clearRejectedRequestKey(
    DioException error,
    String operation,
  ) async {
    final statusCode = error.response?.statusCode;
    if (statusCode != null &&
        statusCode >= 400 &&
        statusCode < 500 &&
        statusCode != 408 &&
        statusCode != 429) {
      await idempotencyStorage.clear(operation);
    }
  }

  VisitApiException _requestError(DioException error) {
    final responseData = error.response?.data;
    if (responseData is Map && responseData['message'] is String) {
      return VisitApiException(
        responseData['message'] as String,
        statusCode: error.response?.statusCode,
      );
    }
    if (error.response?.statusCode == 401) {
      return VisitApiException(
        'Your session has expired. Please sign in again.',
        statusCode: error.response?.statusCode,
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return VisitApiException(
        'The connection to MedTrack timed out.',
        statusCode: error.response?.statusCode,
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const VisitApiException(
        'Could not reach MedTrack. Check your network connection.',
      );
    }
    return VisitApiException(
      'The visit request could not be completed.',
      statusCode: error.response?.statusCode,
    );
  }
}

class VisitApiException implements Exception {
  const VisitApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

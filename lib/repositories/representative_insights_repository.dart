import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/api_constants.dart';
import '../models/representative_insights.dart';

abstract interface class RepresentativeInsightsGateway {
  Future<List<RepresentativeReportHistoryItem>> fetchReportHistory();

  Future<RepresentativePerformanceSummary> fetchPerformance();
}

class RepresentativeInsightsRepository
    implements RepresentativeInsightsGateway {
  const RepresentativeInsightsRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<RepresentativeReportHistoryItem>> fetchReportHistory() async {
    try {
      final response = await apiClient.dio.get(ReportEndpoints.history);
      if (response.data is! List) {
        throw const FormatException('Expected a report history list.');
      }
      return (response.data as List)
          .map((item) {
            if (item is! Map) {
              throw const FormatException('Invalid report history item.');
            }
            return RepresentativeReportHistoryItem.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            );
          })
          .toList(growable: false);
    } on DioException catch (error) {
      throw _requestError(error);
    } on FormatException {
      throw const RepresentativeInsightsException(
        'The server returned an invalid report history response.',
      );
    }
  }

  @override
  Future<RepresentativePerformanceSummary> fetchPerformance() async {
    try {
      final response = await apiClient.dio.get(ReportEndpoints.performance);
      if (response.data is! Map) {
        throw const FormatException('Expected a performance summary.');
      }
      final json = (response.data as Map).map(
        (key, value) => MapEntry(key.toString(), value),
      );
      return RepresentativePerformanceSummary.fromJson(json);
    } on DioException catch (error) {
      throw _requestError(error);
    } on FormatException {
      throw const RepresentativeInsightsException(
        'The server returned an invalid performance response.',
      );
    }
  }

  RepresentativeInsightsException _requestError(DioException error) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return const RepresentativeInsightsException(
        'Your session has expired. Please sign in again.',
        statusCode: 401,
      );
    }
    if (statusCode == 403) {
      return const RepresentativeInsightsException(
        'Your account is not permitted to access this information.',
        statusCode: 403,
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const RepresentativeInsightsException(
        'The connection to MedTrack timed out.',
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const RepresentativeInsightsException(
        'Could not reach MedTrack. Check your network connection.',
      );
    }
    final data = error.response?.data;
    if (data is Map && data['message'] is String) {
      return RepresentativeInsightsException(
        data['message'] as String,
        statusCode: statusCode,
      );
    }
    return RepresentativeInsightsException(
      'Unable to load representative insights.',
      statusCode: statusCode,
    );
  }
}

class RepresentativeInsightsException implements Exception {
  const RepresentativeInsightsException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

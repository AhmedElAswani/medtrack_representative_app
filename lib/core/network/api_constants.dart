import 'package:flutter/foundation.dart';

class ApiConstants {
  const ApiConstants._();

  static const environmentBaseUrl = String.fromEnvironment(
    'MEDTRACK_API_BASE_URL',
  );

  static String get baseUrl {
    if (environmentBaseUrl.isNotEmpty) return environmentBaseUrl;
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:5098'
        : 'http://127.0.0.1:5098';
  }
}

class AuthEndpoints {
  const AuthEndpoints._();

  static const login = '/api/Auth/login';
  static const refresh = '/api/Auth/refresh';
  static const logout = '/api/Auth/logout';
}

class CurrentUserEndpoints {
  const CurrentUserEndpoints._();

  static const me = '/api/me';
}

class TaskEndpoints {
  const TaskEndpoints._();

  static const list = '/api/representative/tasks';

  static String details(int taskId) => '/api/representative/tasks/$taskId';

  static String startVisit(int taskId) =>
      '/api/representative/tasks/$taskId/visits/start';
}

class VisitEndpoints {
  const VisitEndpoints._();

  static const active = '/api/representative/visits/active';

  static String abandon(int visitId) =>
      '/api/representative/visits/$visitId/abandon';
}

class ReportEndpoints {
  const ReportEndpoints._();

  static String submit(int visitId) =>
      '/api/representative/visits/$visitId/reports';

  static const history = '/api/representative/reports';
  static const performance = '/api/representative/performance';
}

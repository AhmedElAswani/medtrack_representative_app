import 'package:flutter/foundation.dart';

import '../models/representative_insights.dart';
import '../repositories/representative_insights_repository.dart';

class ReportController extends ChangeNotifier {
  ReportController({this.repository});

  final RepresentativeInsightsGateway? repository;
  List<RepresentativeReportHistoryItem> _reports = const [];
  RepresentativePerformanceSummary? _performance;
  bool _reportsLoading = false;
  bool _performanceLoading = false;
  String? _reportsError;
  String? _performanceError;
  int _sessionGeneration = 0;

  List<RepresentativeReportHistoryItem> get reports =>
      List.unmodifiable(_reports);
  RepresentativePerformanceSummary? get performance => _performance;
  bool get reportsLoading => _reportsLoading;
  bool get performanceLoading => _performanceLoading;
  String? get reportsError => _reportsError;
  String? get performanceError => _performanceError;

  void clear() {
    _sessionGeneration++;
    _reports = const [];
    _performance = null;
    _reportsLoading = false;
    _performanceLoading = false;
    _reportsError = null;
    _performanceError = null;
    notifyListeners();
  }

  Future<void> loadReports() async {
    final source = repository;
    if (source == null) {
      _reportsError = 'Report history is not configured.';
      notifyListeners();
      return;
    }

    _reportsLoading = true;
    _reportsError = null;
    final generation = _sessionGeneration;
    notifyListeners();
    try {
      final reports = await source.fetchReportHistory();
      if (generation == _sessionGeneration) {
        _reports = reports;
      }
    } on RepresentativeInsightsException catch (error) {
      if (generation == _sessionGeneration) {
        _reportsError = error.message;
      }
    } finally {
      if (generation == _sessionGeneration) {
        _reportsLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadPerformance() async {
    final source = repository;
    if (source == null) {
      _performanceError = 'Performance data is not configured.';
      notifyListeners();
      return;
    }

    _performanceLoading = true;
    _performanceError = null;
    final generation = _sessionGeneration;
    notifyListeners();
    try {
      final performance = await source.fetchPerformance();
      if (generation == _sessionGeneration) {
        _performance = performance;
      }
    } on RepresentativeInsightsException catch (error) {
      if (generation == _sessionGeneration) {
        _performanceError = error.message;
      }
    } finally {
      if (generation == _sessionGeneration) {
        _performanceLoading = false;
        notifyListeners();
      }
    }
  }
}

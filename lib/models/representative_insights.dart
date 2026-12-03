class RepresentativeReportHistoryItem {
  const RepresentativeReportHistoryItem({
    required this.reportId,
    required this.visitId,
    required this.versionNumber,
    required this.status,
    required this.submittedAtUtc,
    required this.customerName,
    required this.summary,
    this.notes,
    this.nextStep,
    this.reviewedAtUtc,
    this.reviewComment,
    this.evaluationScore,
    this.evaluationComment,
  });

  final int reportId;
  final int visitId;
  final int versionNumber;
  final String status;
  final DateTime submittedAtUtc;
  final String customerName;
  final String summary;
  final String? notes;
  final String? nextStep;
  final DateTime? reviewedAtUtc;
  final String? reviewComment;
  final int? evaluationScore;
  final String? evaluationComment;

  factory RepresentativeReportHistoryItem.fromJson(Map<String, dynamic> json) {
    final reportId = json['reportId'];
    final visitId = json['visitId'];
    final versionNumber = json['versionNumber'];
    final status = json['status'];
    final submittedAtUtc = json['submittedAtUtc'];
    final customerName = json['customerName'];
    final summary = json['summary'];
    final evaluationScore = json['evaluationScore'];
    if (reportId is! int ||
        visitId is! int ||
        versionNumber is! int ||
        status is! String ||
        submittedAtUtc is! String ||
        customerName is! String ||
        summary is! String ||
        (evaluationScore != null && evaluationScore is! int)) {
      throw const FormatException('Invalid representative report response.');
    }

    return RepresentativeReportHistoryItem(
      reportId: reportId,
      visitId: visitId,
      versionNumber: versionNumber,
      status: status,
      submittedAtUtc: _date(submittedAtUtc),
      customerName: customerName,
      summary: summary,
      notes: _optionalString(json['notes']),
      nextStep: _optionalString(json['nextStep']),
      reviewedAtUtc: _optionalDate(json['reviewedAtUtc']),
      reviewComment: _optionalString(json['reviewComment']),
      evaluationScore: evaluationScore as int?,
      evaluationComment: _optionalString(json['evaluationComment']),
    );
  }
}

class RepresentativePerformanceSummary {
  const RepresentativePerformanceSummary({
    required this.totalVisits,
    required this.completedVisits,
    required this.abandonedVisits,
    required this.onTimeRate,
    required this.averageRating,
    required this.pendingReports,
    required this.approvedReports,
  });

  final int totalVisits;
  final int completedVisits;
  final int abandonedVisits;
  final double onTimeRate;
  final double averageRating;
  final int pendingReports;
  final int approvedReports;

  factory RepresentativePerformanceSummary.fromJson(Map<String, dynamic> json) {
    final totalVisits = json['totalVisits'];
    final completedVisits = json['completedVisits'];
    final abandonedVisits = json['abandonedVisits'];
    final onTimeRate = json['onTimeRate'];
    final averageRating = json['averageRating'];
    final pendingReports = json['pendingReports'];
    final approvedReports = json['approvedReports'];
    if (totalVisits is! int ||
        completedVisits is! int ||
        abandonedVisits is! int ||
        onTimeRate is! num ||
        averageRating is! num ||
        pendingReports is! int ||
        approvedReports is! int) {
      throw const FormatException(
        'Invalid representative performance response.',
      );
    }

    return RepresentativePerformanceSummary(
      totalVisits: totalVisits,
      completedVisits: completedVisits,
      abandonedVisits: abandonedVisits,
      onTimeRate: onTimeRate.toDouble(),
      averageRating: averageRating.toDouble(),
      pendingReports: pendingReports,
      approvedReports: approvedReports,
    );
  }
}

DateTime _date(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw const FormatException('Invalid representative report date.');
  }
  return parsed;
}

DateTime? _optionalDate(Object? value) {
  if (value == null) return null;
  if (value is! String) {
    throw const FormatException('Invalid representative report review date.');
  }
  return _date(value);
}

String? _optionalString(Object? value) {
  if (value == null) return null;
  if (value is! String) {
    throw const FormatException('Invalid representative report text field.');
  }
  return value;
}

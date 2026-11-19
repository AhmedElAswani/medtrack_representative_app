enum ReportStatus { approved, pending }

class ReportModel {
  const ReportModel({
    required this.customerName,
    required this.dateLabel,
    required this.status,
    required this.isThisMonth,
  });

  final String customerName;
  final String dateLabel;
  final ReportStatus status;
  final bool isThisMonth;
}

enum ReportFilter { all, thisMonth }

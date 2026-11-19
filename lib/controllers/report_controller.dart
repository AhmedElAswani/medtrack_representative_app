import '../models/report_model.dart';

class ReportController {
  final List<ReportModel> _reports = [
    const ReportModel(
      customerName: 'ABC Pharma',
      dateLabel: 'Jan 15, 2025',
      status: ReportStatus.approved,
      isThisMonth: true,
    ),
    const ReportModel(
      customerName: 'XYZ Medical',
      dateLabel: 'Jan 12, 2025',
      status: ReportStatus.pending,
      isThisMonth: true,
    ),
    const ReportModel(
      customerName: 'Health Plus',
      dateLabel: 'Jan 10, 2025',
      status: ReportStatus.approved,
      isThisMonth: false,
    ),
    const ReportModel(
      customerName: 'Pharma Plus',
      dateLabel: 'Jan 8, 2025',
      status: ReportStatus.approved,
      isThisMonth: false,
    ),
  ];

  List<ReportModel> reportsFor(ReportFilter filter) {
    if (filter == ReportFilter.all) {
      return List.unmodifiable(_reports);
    }
    return _reports.where((report) => report.isThisMonth).toList();
  }

  void addPendingReport(String customerName) {
    _reports.insert(
      0,
      ReportModel(
        customerName: customerName,
        dateLabel: 'Today',
        status: ReportStatus.pending,
        isThisMonth: true,
      ),
    );
  }

  int get performancePercent => 92;

  int get totalVisits => 120;

  int get completedVisits => 110;

  List<int> get weeklyVisits => const [3, 5, 4, 7, 5, 8, 6];
}

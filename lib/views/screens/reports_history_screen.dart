import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../models/report_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'performance_dashboard_screen.dart';

class ReportsHistoryScreen extends StatefulWidget {
  const ReportsHistoryScreen({super.key, required this.reportController});

  final ReportController reportController;

  @override
  State<ReportsHistoryScreen> createState() => _ReportsHistoryScreenState();
}

class _ReportsHistoryScreenState extends State<ReportsHistoryScreen> {
  ReportFilter _selectedFilter = ReportFilter.all;

  List<ReportModel> get _reports =>
      widget.reportController.reportsFor(_selectedFilter);

  void _openPerformance() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PerformanceDashboardScreen(
          reportController: widget.reportController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports History'),
        actions: [
          IconButton(
            tooltip: 'Performance',
            onPressed: _openPerformance,
            icon: const Icon(Icons.insights_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: Row(
                    children: [
                      _buildFilterChip(ReportFilter.all, 'All'),
                      const SizedBox(width: 8),
                      _buildFilterChip(ReportFilter.thisMonth, 'This Month'),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Sample data • Not from the server',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    itemCount: _reports.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final report = _reports[index];
                      return _buildReportCard(report);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _openPerformance,
                      icon: const Icon(Icons.bar_chart),
                      label: const Text('View Performance'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(ReportFilter filter, String label) {
    final selected = filter == _selectedFilter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedFilter = filter),
      selectedColor: AppColors.lightGreen,
      labelStyle: TextStyle(
        color: selected ? AppColors.darkGreen : AppColors.secondaryText,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide.none,
      showCheckmark: false,
    );
  }

  Widget _buildReportCard(ReportModel report) {
    final isApproved = report.status == ReportStatus.approved;
    final statusColor = isApproved ? AppColors.primary : AppColors.warning;
    final statusLabel = isApproved ? 'Approved' : 'Pending';

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.apartment,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.customerName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  report.dateLabel,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../models/representative_insights.dart';
import '../../theme/app_colors.dart';
import 'performance_dashboard_screen.dart';

class ReportsHistoryScreen extends StatefulWidget {
  const ReportsHistoryScreen({super.key, required this.reportController});

  final ReportController reportController;

  @override
  State<ReportsHistoryScreen> createState() => _ReportsHistoryScreenState();
}

class _ReportsHistoryScreenState extends State<ReportsHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.reportController.loadReports();
    });
  }

  void _openPerformance(BuildContext context) {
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
    final controller = widget.reportController;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports History'),
        actions: [
          IconButton(
            tooltip: 'Performance',
            onPressed: () => _openPerformance(context),
            icon: const Icon(Icons.insights_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                if (controller.reportsLoading && controller.reports.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.reportsError != null &&
                    controller.reports.isEmpty) {
                  return _LoadError(
                    message: controller.reportsError!,
                    onRetry: controller.loadReports,
                  );
                }
                if (controller.reports.isEmpty) {
                  return const Center(child: Text('No submitted reports yet.'));
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    if (controller.reportsLoading)
                      const LinearProgressIndicator(),
                    if (controller.reportsError != null)
                      _RefreshError(
                        message: controller.reportsError!,
                        onRetry: controller.loadReports,
                      ),
                    for (final report in controller.reports)
                      _ReportCard(
                        report: report,
                        onTap: () => _showDetails(context, report),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _openPerformance(context),
                      icon: const Icon(Icons.bar_chart),
                      label: const Text('View Performance'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDetails(
    BuildContext context,
    RepresentativeReportHistoryItem report,
  ) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(report.customerName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailLine(
                label: 'Submitted',
                value: MaterialLocalizations.of(context)
                    .formatMediumDate(report.submittedAtUtc.toLocal()),
              ),
              _DetailLine(label: 'Status', value: report.status),
              _DetailLine(label: 'Version', value: '${report.versionNumber}'),
              const Divider(height: 24),
              _DetailSection(label: 'Summary', value: report.summary),
              if (report.notes?.isNotEmpty == true)
                _DetailSection(label: 'Notes', value: report.notes!),
              if (report.nextStep?.isNotEmpty == true)
                _DetailSection(label: 'Next Step', value: report.nextStep!),
              if (report.reviewComment?.isNotEmpty == true)
                _DetailSection(
                  label: 'Review Comment',
                  value: report.reviewComment!,
                ),
              if (report.evaluationScore != null)
                _DetailSection(
                  label: 'Evaluation',
                  value: '${report.evaluationScore} / 5',
                ),
              if (report.evaluationComment?.isNotEmpty == true)
                _DetailSection(
                  label: 'Evaluation Comment',
                  value: report.evaluationComment!,
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final RepresentativeReportHistoryItem report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        title: Text(
          report.customerName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${MaterialLocalizations.of(context).formatShortDate(report.submittedAtUtc.toLocal())} · Version ${report.versionNumber}\n${report.summary}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _StatusChip(status: report.status),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final (label, color, background) = switch (normalized) {
      'approved' => ('Approved', AppColors.darkGreen, AppColors.lightGreen),
      'revisionrequested' || 'needsrevision' => (
        'Needs revision',
        const Color(0xFF9A6700),
        const Color(0xFFFFF4D6),
      ),
      _ => ('Pending review', AppColors.primary, AppColors.lightGreen),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text('$label: $value'),
  );
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(value),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

class _RefreshError extends StatelessWidget {
  const _RefreshError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(message),
      trailing: IconButton(
        tooltip: 'Retry loading reports',
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
      ),
    ),
  );
}

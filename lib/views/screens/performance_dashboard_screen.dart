import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';

class PerformanceDashboardScreen extends StatefulWidget {
  const PerformanceDashboardScreen({super.key, required this.reportController});

  final ReportController reportController;

  @override
  State<PerformanceDashboardScreen> createState() =>
      _PerformanceDashboardScreenState();
}

class _PerformanceDashboardScreenState
    extends State<PerformanceDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.reportController.loadPerformance();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.reportController;
    return Scaffold(
      appBar: AppBar(title: const Text('Performance')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Performance',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    if (controller.performanceLoading &&
                        controller.performance == null)
                      const AppCard(
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (controller.performanceError != null &&
                        controller.performance == null)
                      AppCard(
                        child: Column(
                          children: [
                            Text(
                              controller.performanceError!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                              ),
                            ),
                            TextButton(
                              onPressed: controller.loadPerformance,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    else if (controller.performance case final metrics?)
                      Column(
                        children: [
                          if (controller.performanceLoading)
                            const LinearProgressIndicator(),
                          if (controller.performanceError != null)
                            Text(
                              controller.performanceError!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 12,
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: _MetricCard(
                                  label: 'Total Visits',
                                  value: '${metrics.totalVisits}',
                                  icon: Icons.location_on_outlined,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _MetricCard(
                                  label: 'Completed',
                                  value: '${metrics.completedVisits}',
                                  icon: Icons.check_circle_outline,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _MetricCard(
                                  label: 'On-Time Rate',
                                  value:
                                      '${metrics.onTimeRate.toStringAsFixed(1)}%',
                                  icon: Icons.schedule_outlined,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _MetricCard(
                                  label: 'Average Rating',
                                  value:
                                      '${metrics.averageRating.toStringAsFixed(1)} / 5',
                                  icon: Icons.star_outline,
                                ),
                              ),
                            ],
                          ),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _CountRow(
                                  label: 'Abandoned visits',
                                  value: metrics.abandonedVisits,
                                ),
                                _CountRow(
                                  label: 'Reports awaiting review',
                                  value: metrics.pendingReports,
                                ),
                                _CountRow(
                                  label: 'Approved reports',
                                  value: metrics.approvedReports,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      const AppCard(
                        child: Text(
                          'Performance data is not available.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.secondaryText),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        Text(
          label,
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
        ),
      ],
    ),
  );
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

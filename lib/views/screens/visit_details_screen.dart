import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../controllers/visit_controller.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/map_preview.dart';
import '../widgets/primary_button.dart';
import 'gps_verification_screen.dart';
import 'notifications_screen.dart';

class VisitDetailsScreen extends StatelessWidget {
  const VisitDetailsScreen({
    super.key,
    required this.visitController,
    required this.reportController,
  });

  final VisitController visitController;
  final ReportController reportController;

  @override
  Widget build(BuildContext context) {
    final visit = visitController.visit;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Visit Details'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              visit.customerName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          visit.address,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const Divider(height: 24),
                        _buildDetailRow(
                          context,
                          Icons.event_outlined,
                          'Visit Date & Time',
                          visit.visitTime,
                        ),
                        const SizedBox(height: 14),
                        _buildDetailRow(
                          context,
                          Icons.person_outline,
                          'Assigned To',
                          visit.representativeName,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  MapPreview(height: 250),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'View on Map',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GPSVerificationScreen(
                            visitController: visitController,
                            reportController: reportController,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

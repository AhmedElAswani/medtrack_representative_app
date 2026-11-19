import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../controllers/visit_controller.dart';
import '../../theme/app_colors.dart';
import '../widgets/map_preview.dart';
import '../widgets/primary_button.dart';
import 'active_visit_screen.dart';
import 'notifications_screen.dart';

class GPSVerificationScreen extends StatelessWidget {
  const GPSVerificationScreen({
    super.key,
    required this.visitController,
    required this.reportController,
  });

  final VisitController visitController;
  final ReportController reportController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GPS Verification'),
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
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F8F1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'You are within 100 meters',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.darkGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const MapPreview(
                    height: 320,
                    showAccuracyCircle: true,
                    distanceLabel: '100 m',
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F8F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: AppColors.secondary,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Location Verified',
                          style: TextStyle(
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Start Visit',
                    onPressed: visitController.isLocationVerified
                        ? () {
                            visitController.startVisit();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ActiveVisitScreen(
                                  visitController: visitController,
                                  reportController: reportController,
                                ),
                              ),
                            );
                          }
                        : null,
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

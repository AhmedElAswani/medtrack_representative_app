import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../controllers/visit_controller.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import 'visit_report_screen.dart';
import 'notifications_screen.dart';

class ActiveVisitScreen extends StatefulWidget {
  const ActiveVisitScreen({
    super.key,
    required this.visitController,
    required this.reportController,
  });

  final VisitController visitController;
  final ReportController reportController;

  @override
  State<ActiveVisitScreen> createState() => _ActiveVisitScreenState();
}

class _ActiveVisitScreenState extends State<ActiveVisitScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Future<void> _endVisit() async {
    final shouldEndVisit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End visit?'),
        content: const Text('Are you sure you want to end this visit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('End Visit'),
          ),
        ],
      ),
    );
    if (shouldEndVisit != true || !mounted) return;

    widget.visitController.endVisit();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitReportScreen(
          visitController: widget.visitController,
          reportController: widget.reportController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.visitController.visit;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Active Visit'),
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
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Icon(
                    Icons.local_pharmacy_outlined,
                    size: 58,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    visit.customerName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 28),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 22,
                    ),
                    child: Column(
                      children: [
                        Text(
                          _formatDuration(
                            widget.visitController.elapsedDuration,
                          ),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: AppColors.primaryText,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Visit Duration',
                          style: TextStyle(color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  PrimaryButton(
                    label: 'End Visit',
                    onPressed: _endVisit,
                    backgroundColor: AppColors.error,
                    foregroundColor: AppColors.white,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

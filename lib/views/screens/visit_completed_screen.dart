import 'package:material_ui/material_ui.dart';

import '../../models/visit_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/primary_button.dart';

class VisitCompletedScreen extends StatelessWidget {
  const VisitCompletedScreen({
    super.key,
    required this.visit,
    required this.receipt,
  });

  final VisitModel visit;
  final ReportReceipt? receipt;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      color: AppColors.lightGreen,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 56,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Visit Completed!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The report for ${visit.customerName} was submitted for review.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.secondaryText),
                  ),
                  if (receipt != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Report status: ${receipt!.status}',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  PrimaryButton(
                    label: 'Back to Home',
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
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
}

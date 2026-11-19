import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../controllers/visit_controller.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import 'visit_completed_screen.dart';

class VisitReportScreen extends StatefulWidget {
  const VisitReportScreen({
    super.key,
    required this.visitController,
    required this.reportController,
  });

  final VisitController visitController;
  final ReportController reportController;

  @override
  State<VisitReportScreen> createState() => _VisitReportScreenState();
}

class _VisitReportScreenState extends State<VisitReportScreen> {
  static const _products = ['Pain Relief', 'Vitamins', 'Antibiotics'];
  bool _showValidation = false;

  void _submitReport() {
    setState(() {
      _showValidation = true;
    });
    if (!widget.visitController.submitReport()) return;
    widget.reportController.addPendingReport(
      widget.visitController.visit.customerName,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            VisitCompletedScreen(visitController: widget.visitController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.visitController;
    return Scaffold(
      appBar: AppBar(title: const Text('Visit Report')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Products Discussed',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        for (final product in _products)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(product),
                            value: controller.selectedProducts.contains(
                              product,
                            ),
                            activeColor: AppColors.primary,
                            onChanged: (selected) {
                              setState(() {
                                controller.toggleProduct(
                                  product,
                                  selected ?? false,
                                );
                              });
                            },
                          ),
                        if (_showValidation &&
                            controller.selectedProducts.isEmpty)
                          const Text(
                            'Select at least one product',
                            style: TextStyle(color: AppColors.error),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer Feedback',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: List.generate(5, (index) {
                            final rating = index + 1;
                            return IconButton(
                              tooltip: 'Rate $rating stars',
                              onPressed: () {
                                setState(() {
                                  controller.feedbackRating = rating;
                                });
                              },
                              icon: Icon(
                                rating <= controller.feedbackRating
                                    ? Icons.star
                                    : Icons.star_border,
                                color: AppColors.warning,
                                size: 28,
                              ),
                            );
                          }),
                        ),
                        if (_showValidation && controller.feedbackRating == 0)
                          const Text(
                            'Select a feedback rating',
                            style: TextStyle(color: AppColors.error),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notes (Optional)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          minLines: 3,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Add notes here...',
                          ),
                          onChanged: (value) => controller.notes = value,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: 'Submit Report',
                    onPressed: _submitReport,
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

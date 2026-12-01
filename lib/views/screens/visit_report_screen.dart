import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../blocs/visits/visit_bloc.dart';
import '../../models/visit_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import 'visit_completed_screen.dart';

class VisitReportScreen extends StatefulWidget {
  const VisitReportScreen({super.key, required this.visit});

  final VisitModel visit;

  @override
  State<VisitReportScreen> createState() => _VisitReportScreenState();
}

class _VisitReportScreenState extends State<VisitReportScreen> {
  final Set<String> _selectedProducts = {};
  final _summaryController = TextEditingController();
  final _notesController = TextEditingController();
  final _nextStepController = TextEditingController();
  bool _showValidation = false;
  bool _submissionAttempted = false;
  int _feedbackRating = 0;

  @override
  void dispose() {
    _summaryController.dispose();
    _notesController.dispose();
    _nextStepController.dispose();
    super.dispose();
  }

  void _submitReport() {
    setState(() {
      _showValidation = true;
    });

    final noProductsAssigned = widget.visit.medicines.isEmpty;
    if (noProductsAssigned && _summaryController.text.trim().isEmpty) return;
    if (!noProductsAssigned && _selectedProducts.isEmpty) return;

    setState(() {
      _submissionAttempted = true;
    });
    context.read<VisitBloc>().add(
      VisitReportRequested(
        products: _selectedProducts.toList(),
        manualSummary: _summaryController.text,
        notes: _notesController.text,
        nextStep: _nextStepController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VisitBloc, VisitState>(
      listener: (context, state) {
        if (state.operation == VisitOperation.reportSubmitted &&
            state.completedVisit != null) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => VisitCompletedScreen(
                visit: state.completedVisit!,
                receipt: state.reportReceipt,
              ),
            ),
          );
        }
      },
      builder: (context, state) {
        final isSubmitting = state.operation == VisitOperation.submittingReport;
        final submissionError = state.operation == VisitOperation.failure
            ? state.error
            : null;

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
                      if (widget.visit.medicines.isNotEmpty)
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Products Discussed',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              for (final medicine in widget.visit.medicines)
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: Text(medicine.name),
                                  subtitle: Text(
                                    [
                                      medicine.strength,
                                      medicine.dosageForm,
                                    ].whereType<String>().join(' • '),
                                  ),
                                  value: _selectedProducts.contains(
                                    medicine.name,
                                  ),
                                  activeColor: AppColors.primary,
                                  onChanged: _submissionAttempted
                                      ? null
                                      : (selected) {
                                          setState(() {
                                            if (selected == true) {
                                              _selectedProducts.add(
                                                medicine.name,
                                              );
                                            } else {
                                              _selectedProducts.remove(
                                                medicine.name,
                                              );
                                            }
                                          });
                                        },
                                ),
                              if (_showValidation && _selectedProducts.isEmpty)
                                const Text(
                                  'Select at least one product for the report summary.',
                                  style: TextStyle(color: AppColors.error),
                                ),
                            ],
                          ),
                        )
                      else
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Visit Summary',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _summaryController,
                                maxLength: 2000,
                                minLines: 2,
                                maxLines: 4,
                                readOnly: _submissionAttempted,
                                decoration: const InputDecoration(
                                  hintText: 'Describe the visit',
                                ),
                              ),
                              if (_showValidation &&
                                  _summaryController.text.trim().isEmpty)
                                const Text(
                                  'A visit summary is required.',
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
                            const SizedBox(height: 4),
                            const Text(
                              'Optional rating • Not sent to the server',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(5, (index) {
                                final rating = index + 1;
                                return IconButton(
                                  tooltip: 'Rate $rating stars',
                                  onPressed: () {
                                    setState(() => _feedbackRating = rating);
                                  },
                                  icon: Icon(
                                    rating <= _feedbackRating
                                        ? Icons.star
                                        : Icons.star_border,
                                    color: AppColors.warning,
                                    size: 28,
                                  ),
                                );
                              }),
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
                            TextField(
                              controller: _notesController,
                              minLines: 3,
                              maxLines: 4,
                              maxLength: 4000,
                              readOnly: _submissionAttempted,
                              decoration: const InputDecoration(
                                hintText: 'Add notes here...',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Next Step (Optional)',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _nextStepController,
                              minLines: 2,
                              maxLines: 3,
                              maxLength: 1000,
                              readOnly: _submissionAttempted,
                              decoration: const InputDecoration(
                                hintText: 'Add a follow-up action...',
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (submissionError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          submissionError,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ],
                      const SizedBox(height: 20),
                      PrimaryButton(
                        label: isSubmitting
                            ? 'Submitting...'
                            : _submissionAttempted
                            ? 'Retry Submit'
                            : 'Submit Report',
                        onPressed: isSubmitting ? null : _submitReport,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

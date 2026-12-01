import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../blocs/visits/visit_bloc.dart';
import '../../models/visit_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import 'notifications_screen.dart';
import 'visit_report_screen.dart';

class ActiveVisitScreen extends StatefulWidget {
  const ActiveVisitScreen({super.key, required this.visit});

  final VisitModel visit;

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
    final safeDuration = duration.isNegative ? Duration.zero : duration;
    final hours = safeDuration.inHours.toString().padLeft(2, '0');
    final minutes = safeDuration.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = safeDuration.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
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

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitReportScreen(visit: widget.visit),
      ),
    );
  }

  Future<void> _abandonVisit() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _AbandonVisitDialog(),
    );
    if (reason == null || !mounted) return;
    context.read<VisitBloc>().add(VisitAbandonRequested(reason));
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(
      widget.visit.startedAtUtc.toLocal(),
    );
    final visitError = context.select<VisitBloc, String?>(
      (bloc) => bloc.state.error,
    );
    return BlocListener<VisitBloc, VisitState>(
      listener: (context, state) {
        if (state.operation == VisitOperation.idle &&
            state.activeVisit == null) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      },
      child: Scaffold(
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
                      widget.visit.customerName,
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
                            _formatDuration(elapsed),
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
                    if (visitError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          visitError,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    const Spacer(),
                    PrimaryButton(
                      label: 'End Visit',
                      onPressed: _endVisit,
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.white,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _abandonVisit,
                      child: const Text(
                        'Abandon Visit',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                    const SizedBox(height: 8),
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

class _AbandonVisitDialog extends StatefulWidget {
  const _AbandonVisitDialog();

  @override
  State<_AbandonVisitDialog> createState() => _AbandonVisitDialogState();
}

class _AbandonVisitDialogState extends State<_AbandonVisitDialog> {
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Abandon visit?'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _reasonController,
          autofocus: true,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Why can’t this visit be completed?',
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'A reason is required'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(_reasonController.text.trim());
          },
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Abandon Visit'),
        ),
      ],
    );
  }
}

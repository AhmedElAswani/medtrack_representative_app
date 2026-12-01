import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../blocs/visits/visit_bloc.dart';
import '../../models/task_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import 'active_visit_screen.dart';
import 'notifications_screen.dart';

class GPSVerificationScreen extends StatefulWidget {
  const GPSVerificationScreen({super.key, required this.task});

  final TaskModel task;

  @override
  State<GPSVerificationScreen> createState() => _GPSVerificationScreenState();
}

class _GPSVerificationScreenState extends State<GPSVerificationScreen> {
  @override
  void initState() {
    super.initState();
    context.read<VisitBloc>().add(LocationVerificationRequested(widget.task));
  }

  void _verifyAgain() {
    context.read<VisitBloc>().add(LocationVerificationRequested(widget.task));
  }

  String _coordinate(double value) => value.toStringAsFixed(6);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VisitBloc, VisitState>(
      listener: (context, state) {
        final visit = state.activeVisit;
        if (state.operation == VisitOperation.active && visit != null) {
          if (visit.taskId != widget.task.apiId) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            return;
          }
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => ActiveVisitScreen(visit: visit),
            ),
          );
        }
      },
      builder: (context, state) {
        final isVerifying = state.operation == VisitOperation.locationLoading;
        final isStarting = state.operation == VisitOperation.starting;
        final isVerified =
            state.operation == VisitOperation.locationVerified &&
            state.task?.apiId == widget.task.apiId &&
            state.location != null;
        final location = isVerified ? state.location : null;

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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.task.customerName,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (widget.task.customerAddress != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.task.customerAddress!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (isVerifying || isStarting)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (location != null) ...[
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.verified_user_outlined,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Location verified with device GPS',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              _detail(
                                'Latitude',
                                _coordinate(location.latitude),
                              ),
                              _detail(
                                'Longitude',
                                _coordinate(location.longitude),
                              ),
                              _detail(
                                'GPS accuracy',
                                '${location.accuracyMeters.toStringAsFixed(1)} m',
                              ),
                              _detail(
                                'Distance to customer',
                                '${(state.distanceMeters ?? 0).toStringAsFixed(1)} m',
                              ),
                            ],
                          ),
                        ),
                      ] else if (state.error != null) ...[
                        AppCard(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.location_off_outlined,
                                size: 38,
                                color: AppColors.error,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                state.error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _verifyAgain,
                          child: const Text('Retry location check'),
                        ),
                      ] else
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Text(
                            'Waiting for a device location fix...',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: isStarting ? 'Starting Visit...' : 'Start Visit',
                        onPressed: isVerified && location != null && !isStarting
                            ? () => context.read<VisitBloc>().add(
                                VisitStartRequested(
                                  task: widget.task,
                                  location: location,
                                ),
                              )
                            : null,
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

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

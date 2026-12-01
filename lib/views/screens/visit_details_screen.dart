import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../blocs/tasks/task_bloc.dart';
import '../../blocs/visits/visit_bloc.dart';
import '../../models/task_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/primary_button.dart';
import 'gps_verification_screen.dart';
import 'notifications_screen.dart';

class VisitDetailsScreen extends StatefulWidget {
  const VisitDetailsScreen({super.key, required this.task});

  final TaskModel task;

  @override
  State<VisitDetailsScreen> createState() => _VisitDetailsScreenState();
}

class _VisitDetailsScreenState extends State<VisitDetailsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<TaskBloc>().add(TaskDetailsRequested(widget.task));
  }

  @override
  Widget build(BuildContext context) {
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
            child: BlocBuilder<VisitBloc, VisitState>(
              builder: (context, visitState) =>
                  BlocBuilder<TaskBloc, TaskState>(
                    builder: (context, taskState) {
                      if (taskState is TaskLoading ||
                          taskState is TaskInitial ||
                          (taskState is TaskLoaded &&
                              taskState.detailsLoading)) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (taskState is TaskLoadFailure) {
                        return _buildError(
                          taskState.message,
                          () =>
                              context.read<TaskBloc>().add(TaskListRequested()),
                        );
                      }
                      if (taskState is! TaskLoaded) {
                        return const SizedBox.shrink();
                      }
                      if (taskState.detailsError != null) {
                        return _buildError(
                          taskState.detailsError!,
                          () => context.read<TaskBloc>().add(
                            TaskDetailsRequested(widget.task),
                          ),
                        );
                      }

                      final task = taskState.selectedDetails;
                      if (task == null) {
                        return const Center(
                          child: Text('Task details are unavailable.'),
                        );
                      }
                      return _buildDetails(task, visitState);
                    },
                  ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetails(TaskModel task, VisitState visitState) {
    final activeVisitExists = visitState.activeVisit != null;
    final canStart =
        task.status == 'Scheduled' &&
        task.isToday &&
        task.customerLatitude != null &&
        task.customerLongitude != null &&
        visitState.activeVisitChecked &&
        !activeVisitExists;

    return SingleChildScrollView(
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
                    const Icon(Icons.location_on, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.customerName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _detailRow('Scheduled', task.schedule),
                _detailRow('Status', task.status),
                if (task.customerAddress != null)
                  _detailRow('Address', task.customerAddress!),
                if (task.customerPhone != null)
                  _detailRow('Phone', task.customerPhone!),
              ],
            ),
          ),
          if (task.medicines.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Assigned products',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: task.medicines
                    .map(
                      (medicine) => ListTile(
                        leading: const Icon(
                          Icons.medication_outlined,
                          color: AppColors.primary,
                        ),
                        title: Text(medicine.name),
                        subtitle: Text(
                          [
                            medicine.strength,
                            medicine.dosageForm,
                          ].whereType<String>().join(' • '),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (activeVisitExists)
            const Text(
              'Finish or abandon your active visit before starting another.',
              style: TextStyle(color: AppColors.error),
            )
          else if (!visitState.activeVisitChecked && visitState.error != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    visitState.error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.read<VisitBloc>().add(ActiveVisitRequested()),
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (!visitState.activeVisitChecked)
            const Text(
              'Checking for an active visit...',
              style: TextStyle(color: AppColors.secondaryText),
            )
          else if (!task.isToday)
            const Text(
              'This visit can only be started on its scheduled date.',
              style: TextStyle(color: AppColors.secondaryText),
            )
          else if (task.customerLatitude == null ||
              task.customerLongitude == null)
            const Text(
              'Customer GPS coordinates are unavailable for this task.',
              style: TextStyle(color: AppColors.error),
            ),
          const SizedBox(height: 12),
          PrimaryButton(
            label: 'Verify Location',
            onPressed: canStart
                ? () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GPSVerificationScreen(task: task),
                      ),
                    );
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildError(String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

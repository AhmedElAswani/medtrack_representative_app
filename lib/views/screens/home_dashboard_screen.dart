import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tasks/task_bloc.dart';
import '../../blocs/visits/visit_bloc.dart';
import '../../controllers/report_controller.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../models/visit_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/representative_bottom_nav.dart';
import 'active_visit_screen.dart';
import 'reports_history_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'tasks_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({
    super.key,
    required this.user,
    required this.reportController,
  });

  final UserModel user;
  final ReportController reportController;

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen>
    with WidgetsBindingObserver {
  Timer? _taskRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestTaskRefresh();
    _taskRefreshTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _requestTaskRefresh(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.reportController.loadPerformance();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _requestTaskRefresh();
      _taskRefreshTimer ??= Timer.periodic(
        const Duration(seconds: 20),
        (_) => _requestTaskRefresh(),
      );
    } else {
      _taskRefreshTimer?.cancel();
      _taskRefreshTimer = null;
    }
  }

  @override
  void dispose() {
    _taskRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _requestTaskRefresh() {
    final taskBloc = context.read<TaskBloc>();
    final state = taskBloc.state;
    if (state is TaskLoaded) {
      taskBloc.add(TaskRefreshRequested());
    } else if (state is TaskInitial || state is TaskLoadFailure) {
      taskBloc.add(TaskListRequested());
    }
  }

  Future<void> _openTasks() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TasksScreen(
          reportController: widget.reportController,
          user: widget.user,
        ),
      ),
    );
  }

  void _openReports() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReportsHistoryScreen(reportController: widget.reportController),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          user: widget.user,
          reportController: widget.reportController,
        ),
      ),
    );
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsScreen()),
    );
  }

  void _selectNavigationItem(int index) {
    if (index == 0) return;
    if (index == 1) {
      _openTasks();
      return;
    }
    if (index == 2) {
      _openReports();
      return;
    }
    _openProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello ${widget.user.name} 👋',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Text(
              'Let’s make today count!',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: _openNotifications,
            icon: const Icon(Icons.notifications_none),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildActiveVisitNotice(),
                  const SizedBox(height: 12),
                  _buildTaskOverview(),
                  const SizedBox(height: 20),
                  _buildPerformanceCard(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: RepresentativeBottomNav(
        selectedIndex: 0,
        onSelected: _selectNavigationItem,
      ),
    );
  }

  Widget _buildActiveVisitNotice() {
    return BlocBuilder<VisitBloc, VisitState>(
      builder: (context, state) {
        final visit = state.activeVisit;
        if (state.operation == VisitOperation.loadingActive) {
          return const LinearProgressIndicator();
        }
        if (state.operation == VisitOperation.failure &&
            state.error != null &&
            visit == null) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  state.error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () =>
                    context.read<VisitBloc>().add(ActiveVisitRequested()),
                child: const Text('Retry'),
              ),
            ],
          );
        }
        if (visit == null) return const SizedBox.shrink();
        return _buildActiveVisitCard(visit);
      },
    );
  }

  Widget _buildActiveVisitCard(VisitModel visit) {
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.play_circle_outline, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active visit',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(visit.customerName),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ActiveVisitScreen(visit: visit),
                ),
              );
            },
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskOverview() {
    return BlocBuilder<TaskBloc, TaskState>(
      builder: (context, state) {
        final loaded = state is TaskLoaded ? state : null;
        final loading = state is TaskInitial || state is TaskLoading;
        final nextTask = loaded?.allTasks.isNotEmpty == true
            ? loaded!.allTasks.first
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildCountCard(
                    label: 'Today’s Tasks',
                    count: loaded == null ? '—' : '${loaded.todayTasks.length}',
                    icon: Icons.assignment_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildCountCard(
                    label: 'Upcoming',
                    count: loaded == null
                        ? '—'
                        : '${loaded.upcomingTasks.length}',
                    icon: Icons.event_available_outlined,
                    color: const Color(0xFF3B82F6),
                  ),
                ),
              ],
            ),
            if (loading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (loaded?.isRefreshing == true) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (loaded?.refreshError != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Could not refresh tasks: ${loaded!.refreshError}',
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.read<TaskBloc>().add(TaskRefreshRequested()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ],
            if (state is TaskLoadFailure) ...[
              const SizedBox(height: 10),
              Text(
                state.message,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
              TextButton(
                onPressed: () =>
                    context.read<TaskBloc>().add(TaskListRequested()),
                child: const Text('Retry loading tasks'),
              ),
            ],
            const SizedBox(height: 22),
            Text(
              'Upcoming Visit',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            _buildUpcomingVisitCard(
              nextTask,
              isLoading: loading,
              hasError: state is TaskLoadFailure,
            ),
          ],
        );
      },
    );
  }

  Widget _buildCountCard({
    required String label,
    required String count,
    required IconData icon,
    required Color color,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 20),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceCard() {
    return AnimatedBuilder(
      animation: widget.reportController,
      builder: (context, _) {
        final controller = widget.reportController;
        final metrics = controller.performance;
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Performance',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (controller.performanceLoading && metrics == null)
                const LinearProgressIndicator()
              else if (controller.performanceError != null && metrics == null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.performanceError!,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                    TextButton(
                      onPressed: controller.loadPerformance,
                      child: const Text('Retry'),
                    ),
                  ],
                )
              else if (metrics != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (controller.performanceError != null)
                      Text(
                        controller.performanceError!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                        ),
                      ),
                    Wrap(
                      spacing: 20,
                      runSpacing: 8,
                      children: [
                        _PerformanceValue(
                          label: 'Visits',
                          value: '${metrics.totalVisits}',
                        ),
                        _PerformanceValue(
                          label: 'On time',
                          value: '${metrics.onTimeRate.toStringAsFixed(1)}%',
                        ),
                        _PerformanceValue(
                          label: 'Rating',
                          value:
                              '${metrics.averageRating.toStringAsFixed(1)} / 5',
                        ),
                      ],
                    ),
                  ],
                )
              else
                const Text(
                  'Performance data is not available.',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUpcomingVisitCard(
    TaskModel? task, {
    required bool isLoading,
    required bool hasError,
  }) {
    final title =
        task?.customerName ??
        (isLoading
            ? 'Loading assigned visits'
            : hasError
            ? 'Visit information unavailable'
            : 'No scheduled visits');
    final subtitle =
        task?.customerAddress ??
        task?.schedule ??
        (isLoading
            ? 'Please wait while tasks are loaded.'
            : hasError
            ? 'Retry loading tasks to check again.'
            : 'Check your task list for updates');

    return AppCard(
      child: InkWell(
        key: const Key('upcoming-visit-card'),
        onTap: task == null ? null : _openTasks,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task?.status ?? (hasError ? 'Unavailable' : ''),
                      style: const TextStyle(
                        color: AppColors.darkGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformanceValue extends StatelessWidget {
  const _PerformanceValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      Text(
        label,
        style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
      ),
    ],
  );
}

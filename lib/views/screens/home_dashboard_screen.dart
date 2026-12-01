import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/tasks/task_bloc.dart';
import '../../blocs/visits/visit_bloc.dart';
import '../../controllers/home_controller.dart';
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

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final _homeController = HomeController();

  @override
  void initState() {
    super.initState();
    if (context.read<TaskBloc>().state is TaskInitial) {
      context.read<TaskBloc>().add(TaskListRequested());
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
                    count: loaded?.todayTasks.length ?? 0,
                    icon: Icons.assignment_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildCountCard(
                    label: 'Upcoming',
                    count: loaded?.upcomingTasks.length ?? 0,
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
            _buildUpcomingVisitCard(nextTask),
          ],
        );
      },
    );
  }

  Widget _buildCountCard({
    required String label,
    required int count,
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
                  '$count',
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
    final percent = _homeController.performancePercent;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Performance',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          const Text(
            'Sample data • Not from the server',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
          ),
          const SizedBox(height: 4),
          const Text(
            'This Month',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$percent%',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontSize: 30),
                    ),
                    const Text(
                      'Success Rate',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 76,
                height: 76,
                child: CircularProgressIndicator(
                  value: percent / 100,
                  strokeWidth: 8,
                  backgroundColor: AppColors.lightGreen,
                  color: AppColors.secondary,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildVisitCount(
                '${_homeController.monthlyVisits}',
                'Total Visits',
              ),
              _buildVisitCount(
                '${_homeController.completedVisits}',
                'Completed',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVisitCount(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildUpcomingVisitCard(TaskModel? task) {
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
                      task?.customerName ?? 'No scheduled visits',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task?.customerAddress ?? task?.schedule ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task?.status ?? 'Check your task list for updates',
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

import 'package:material_ui/material_ui.dart';

import '../../controllers/home_controller.dart';
import '../../controllers/report_controller.dart';
import '../../controllers/task_controller.dart';
import '../../controllers/visit_controller.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/app_card.dart';
import '../widgets/representative_bottom_nav.dart';
import 'reports_history_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'tasks_screen.dart';
import 'visit_details_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({
    super.key,
    required this.user,
    required this.taskController,
    required this.reportController,
  });

  final UserModel user;
  final TaskController taskController;
  final ReportController reportController;

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  final _homeController = HomeController();
  late final VisitController _visitController = VisitController(
    representativeName: widget.user.name,
  );

  Future<void> _openTasks() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TasksScreen(
          taskController: widget.taskController,
          reportController: widget.reportController,
          user: widget.user,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _openReports() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReportsHistoryScreen(reportController: widget.reportController),
      ),
    );
  }

  void _openVisitDetails() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitDetailsScreen(
          visitController: _visitController,
          reportController: widget.reportController,
        ),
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
                  Row(
                    children: [
                      Expanded(
                        child: _buildCountCard(
                          label: 'Today’s Tasks',
                          count: widget.taskController.todayTaskCount,
                          icon: Icons.assignment_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildCountCard(
                          label: 'Completed',
                          count: widget.taskController.completedTodayCount,
                          icon: Icons.check_circle_outline,
                          color: const Color(0xFF3B82F6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildPerformanceCard(),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Upcoming Visit',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: _openTasks,
                        child: const Text('View Tasks'),
                      ),
                    ],
                  ),
                  _buildUpcomingVisitCard(),
                  const SizedBox(height: 16),
                  Text(
                    'Quick Actions',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openTasks,
                    icon: const Icon(Icons.checklist),
                    label: const Text('View My Tasks'),
                  ),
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

  Widget _buildUpcomingVisitCard() {
    return AppCard(
      child: InkWell(
        key: const Key('upcoming-visit-card'),
        onTap: _openVisitDetails,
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
                      _visitController.visit.customerName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _visitController.visit.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _visitController.visit.visitTime,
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

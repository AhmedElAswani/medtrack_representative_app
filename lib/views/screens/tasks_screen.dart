import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../blocs/tasks/task_bloc.dart';
import '../../controllers/report_controller.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/representative_bottom_nav.dart';
import '../widgets/task_card.dart';
import 'profile_screen.dart';
import 'reports_history_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.reportController,
    required this.user,
  });

  final ReportController reportController;
  final UserModel user;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool _searching = false;
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    if (context.read<TaskBloc>().state is TaskInitial) {
      context.read<TaskBloc>().add(TaskListRequested());
    }
  }

  List<TaskModel> _visibleTasks(TaskLoaded state) {
    final tasks = state.visibleTasks;
    if (_searchText.isEmpty) return tasks;
    final searchText = _searchText.toLowerCase();
    return tasks
        .where(
          (task) =>
              task.title.toLowerCase().contains(searchText) ||
              task.customerName.toLowerCase().contains(searchText),
        )
        .toList();
  }

  void _showTaskDetails(TaskModel task) {
    context.read<TaskBloc>().add(TaskDetailsRequested(task));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => BlocBuilder<TaskBloc, TaskState>(
        builder: (context, state) {
          if (state is! TaskLoaded) {
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (state.detailsLoading) {
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (state.detailsError != null) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.detailsError!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => context.read<TaskBloc>().add(
                      TaskDetailsRequested(task),
                    ),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          final details = state.selectedDetails;
          if (details == null) {
            return const SizedBox(
              height: 180,
              child: Center(child: Text('Task details are unavailable.')),
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    details.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _detailRow('Customer', details.customerName),
                  _detailRow('Scheduled', details.schedule),
                  _detailRow('Status', details.status),
                  if (details.customerAddress != null)
                    _detailRow('Address', details.customerAddress!),
                  if (details.customerPhone != null)
                    _detailRow('Phone', details.customerPhone!),
                  if (details.medicines.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Assigned products',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    ...details.medicines.map(
                      (medicine) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(medicine.name),
                        subtitle: Text(
                          [
                            medicine.strength,
                            medicine.dosageForm,
                          ].whereType<String>().join(' • '),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) context.read<TaskBloc>().add(TaskDetailsCleared());
    });
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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

  void _selectNavigationItem(int index) {
    if (index == 1) return;
    if (index == 0) {
      Navigator.of(context).pop();
      return;
    }
    if (index == 2) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ReportsHistoryScreen(reportController: widget.reportController),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          user: widget.user,
          reportController: widget.reportController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search tasks...',
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchText = value),
              )
            : const Text('My Tasks'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search',
            onPressed: () {
              setState(() {
                _searching = !_searching;
                _searchText = '';
              });
            },
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
          IconButton(
            tooltip: 'Refresh tasks',
            onPressed: () => context.read<TaskBloc>().add(TaskListRequested()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: BlocBuilder<TaskBloc, TaskState>(
              builder: (context, state) {
                if (state is TaskInitial || state is TaskLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is TaskLoadFailure) {
                  return _buildFailure(state.message);
                }
                if (state is! TaskLoaded) {
                  return const SizedBox.shrink();
                }

                final tasks = _visibleTasks(state);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Row(
                        children: [
                          _buildFilterChip(state, TaskFilter.all, 'All'),
                          const SizedBox(width: 8),
                          _buildFilterChip(state, TaskFilter.today, 'Today'),
                          const SizedBox(width: 8),
                          _buildFilterChip(
                            state,
                            TaskFilter.upcoming,
                            'Upcoming',
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Tasks are assigned by your organization.',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: tasks.isEmpty
                          ? const Center(
                              child: Text(
                                'No tasks found',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              itemCount: tasks.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final task = tasks[index];
                                return TaskCard(
                                  task: task,
                                  onTap: () => _showTaskDetails(task),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: RepresentativeBottomNav(
        selectedIndex: 1,
        onSelected: _selectNavigationItem,
      ),
    );
  }

  Widget _buildFailure(String message) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => context.read<TaskBloc>().add(TaskListRequested()),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(TaskLoaded state, TaskFilter filter, String label) {
    final selected = filter == state.filter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) =>
          context.read<TaskBloc>().add(TaskFilterChanged(filter)),
      selectedColor: AppColors.lightGreen,
      labelStyle: TextStyle(
        color: selected ? AppColors.darkGreen : AppColors.secondaryText,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide.none,
      showCheckmark: false,
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../controllers/report_controller.dart';
import '../../controllers/task_controller.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../widgets/representative_bottom_nav.dart';
import '../widgets/task_card.dart';
import 'reports_history_screen.dart';
import 'profile_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.taskController,
    required this.reportController,
    required this.user,
  });

  final TaskController taskController;
  final ReportController reportController;
  final UserModel user;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskFilter _selectedFilter = TaskFilter.all;
  bool _searching = false;
  String _searchText = '';

  List<TaskModel> get _visibleTasks {
    final tasks = widget.taskController.tasksFor(_selectedFilter);
    if (_searchText.isEmpty) return tasks;
    return tasks
        .where(
          (task) =>
              task.title.toLowerCase().contains(_searchText.toLowerCase()) ||
              task.customerName.toLowerCase().contains(
                _searchText.toLowerCase(),
              ),
        )
        .toList();
  }

  void _toggleTask(String taskId) {
    setState(() {
      widget.taskController.toggleCompletion(taskId);
    });
  }

  Future<void> _showAddTaskDialog() async {
    final formKey = GlobalKey<FormState>();
    var enteredTitle = '';
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Task'),
        content: Form(
          key: formKey,
          child: TextFormField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Task name'),
            onSaved: (value) => enteredTitle = value?.trim() ?? '',
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Task name is required'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.of(dialogContext).pop(enteredTitle);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (title == null) return;
    final added = widget.taskController.addTask(title);
    if (!added) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Task name is required.')));
      return;
    }
    setState(() {
      _selectedFilter = TaskFilter.all;
      _searchText = '';
      _searching = false;
    });
  }

  void _showTaskDetails(TaskModel task) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(task.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text('Customer: ${task.customerName}'),
            const SizedBox(height: 8),
            Text(
              task.schedule,
              style: const TextStyle(color: AppColors.secondaryText),
            ),
          ],
        ),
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
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      _buildFilterChip(TaskFilter.all, 'All'),
                      const SizedBox(width: 8),
                      _buildFilterChip(TaskFilter.today, 'Today'),
                      const SizedBox(width: 8),
                      _buildFilterChip(TaskFilter.upcoming, 'Upcoming'),
                    ],
                  ),
                ),
                Expanded(
                  child: _visibleTasks.isEmpty
                      ? const Center(
                          child: Text(
                            'No tasks found',
                            style: TextStyle(color: AppColors.secondaryText),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: _visibleTasks.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final task = _visibleTasks[index];
                            return TaskCard(
                              task: task,
                              onTap: () => _showTaskDetails(task),
                              onCompletionChanged: (_) => _toggleTask(task.id),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add task',
        onPressed: _showAddTaskDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: RepresentativeBottomNav(
        selectedIndex: 1,
        onSelected: _selectNavigationItem,
      ),
    );
  }

  Widget _buildFilterChip(TaskFilter filter, String label) {
    final selected = filter == _selectedFilter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _selectedFilter = filter;
        });
      },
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

import '../models/task_model.dart';

class TaskController {
  final List<TaskModel> _tasks = [
    TaskModel(
      id: 'task-1',
      title: 'Visit ABC Pharma',
      customerName: 'ABC Pharma',
      schedule: 'Today • 10:00 AM',
      isToday: true,
      isCompleted: false,
    ),
    TaskModel(
      id: 'task-2',
      title: 'Follow up with XYZ Medical',
      customerName: 'XYZ Medical',
      schedule: 'Today • 12:00 PM',
      isToday: true,
      isCompleted: true,
    ),
    TaskModel(
      id: 'task-3',
      title: 'Send Report',
      customerName: 'Health Plus',
      schedule: 'Today • 2:00 PM',
      isToday: true,
      isCompleted: true,
    ),
    TaskModel(
      id: 'task-4',
      title: 'Review product availability',
      customerName: 'ABC Pharma',
      schedule: 'Today • 3:00 PM',
      isToday: true,
      isCompleted: false,
    ),
    TaskModel(
      id: 'task-5',
      title: 'Call pharmacy manager',
      customerName: 'XYZ Medical',
      schedule: 'Today • 4:00 PM',
      isToday: true,
      isCompleted: true,
    ),
    TaskModel(
      id: 'task-6',
      title: 'Visit Pharma Plus',
      customerName: 'Pharma Plus',
      schedule: 'Tomorrow • 11:00 AM',
      isToday: false,
      isCompleted: false,
    ),
    TaskModel(
      id: 'task-7',
      title: 'Prepare weekly summary',
      customerName: 'Internal',
      schedule: 'Tomorrow • 3:00 PM',
      isToday: false,
      isCompleted: true,
    ),
  ];

  List<TaskModel> get tasks => List.unmodifiable(_tasks);

  int get todayTaskCount => _tasks.where((task) => task.isToday).length;

  int get completedTaskCount => _tasks.where((task) => task.isCompleted).length;

  int get completedTodayCount =>
      _tasks.where((task) => task.isToday && task.isCompleted).length;

  List<TaskModel> tasksFor(TaskFilter filter) {
    switch (filter) {
      case TaskFilter.all:
        return tasks;
      case TaskFilter.today:
        return _tasks.where((task) => task.isToday).toList();
      case TaskFilter.upcoming:
        return _tasks.where((task) => !task.isToday).toList();
    }
  }

  void toggleCompletion(String taskId) {
    for (final task in _tasks) {
      if (task.id == taskId) {
        task.isCompleted = !task.isCompleted;
        return;
      }
    }
  }

  bool addTask(String title) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return false;

    _tasks.insert(
      0,
      TaskModel(
        id: 'task-${_tasks.length + 1}',
        title: trimmedTitle,
        customerName: 'New task',
        schedule: 'Today • 4:00 PM',
        isToday: true,
        isCompleted: false,
      ),
    );
    return true;
  }
}

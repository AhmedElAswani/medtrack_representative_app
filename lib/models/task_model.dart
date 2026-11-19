class TaskModel {
  TaskModel({
    required this.id,
    required this.title,
    required this.customerName,
    required this.schedule,
    required this.isToday,
    required this.isCompleted,
  });

  final String id;
  final String title;
  final String customerName;
  final String schedule;
  final bool isToday;
  bool isCompleted;
}

enum TaskFilter { all, today, upcoming }

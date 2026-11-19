class NotificationModel {
  const NotificationModel({
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.isRead,
  });

  final String title;
  final String message;
  final String timeLabel;
  final bool isRead;

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      title: title,
      message: message,
      timeLabel: timeLabel,
      isRead: isRead ?? this.isRead,
    );
  }
}

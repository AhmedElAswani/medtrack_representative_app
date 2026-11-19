import '../models/notification_model.dart';

class NotificationController {
  final List<NotificationModel> _notifications = [
    const NotificationModel(
      title: 'Upcoming visit',
      message: 'Your visit to ABC Pharma is scheduled for 10:30 AM.',
      timeLabel: '10 min ago',
      isRead: false,
    ),
    const NotificationModel(
      title: 'Task reminder',
      message: 'Complete your product follow-up task today.',
      timeLabel: '1 hour ago',
      isRead: false,
    ),
    const NotificationModel(
      title: 'Report approved',
      message: 'Your visit report has been approved.',
      timeLabel: 'Yesterday',
      isRead: true,
    ),
  ];

  List<NotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  void markRead(int index) {
    _notifications[index] = _notifications[index].copyWith(isRead: true);
  }

  void markAllRead() {
    for (var index = 0; index < _notifications.length; index++) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    }
  }
}

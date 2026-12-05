class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    required this.customerName,
    required this.schedule,
    required this.scheduledDate,
    required this.isToday,
    required this.status,
    this.apiId,
    this.customerId,
    this.customerAddress,
    this.customerPhone,
    this.customerLatitude,
    this.customerLongitude,
    this.medicines = const [],
  });

  final String id;
  final String title;
  final String customerName;
  final String schedule;
  final DateTime scheduledDate;
  final bool isToday;
  final String status;
  final int? apiId;
  final int? customerId;
  final String? customerAddress;
  final String? customerPhone;
  final double? customerLatitude;
  final double? customerLongitude;
  final List<TaskMedicine> medicines;

  factory TaskModel.fromApiJson(Map<String, dynamic> json, {bool? isToday}) {
    final id = json['id'];
    final scheduledDate = json['scheduledDate'];
    final status = json['status'];
    final customer = json['customer'];

    if (id is! int ||
        id <= 0 ||
        scheduledDate is! String ||
        status is! String) {
      throw const FormatException('Invalid task response.');
    }
    if (customer is! Map) {
      throw const FormatException('Invalid task customer response.');
    }

    final customerJson = customer.map(
      (key, value) => MapEntry(key.toString(), value),
    );
    final customerId = customerJson['id'];
    final customerName = customerJson['name'];
    if (customerId is! int || customerName is! String) {
      throw const FormatException('Invalid task customer response.');
    }

    final date = DateTime.tryParse(scheduledDate);
    if (date == null) {
      throw const FormatException('Invalid task scheduled date.');
    }

    final responseIsToday = json['isToday'];
    if (responseIsToday != null && responseIsToday is! bool) {
      throw const FormatException('Invalid task current-day flag.');
    }
    final scheduledForToday =
        isToday ??
        responseIsToday as bool? ??
        _isSameDate(date, DateTime.now());

    final rawMedicines = json['medicines'];
    if (rawMedicines != null && rawMedicines is! List) {
      throw const FormatException('Invalid task medicines response.');
    }

    final medicinesList = rawMedicines is List ? rawMedicines : const [];
    final medicines = medicinesList
        .map((medicine) {
          if (medicine is! Map) {
            throw const FormatException('Invalid task medicine response.');
          }
          return TaskMedicine.fromJson(
            medicine.map((key, value) => MapEntry(key.toString(), value)),
          );
        })
        .toList(growable: false);

    final customerLatitude = customerJson['latitude'];
    final customerLongitude = customerJson['longitude'];
    if ((customerLatitude != null && customerLatitude is! num) ||
        (customerLongitude != null && customerLongitude is! num)) {
      throw const FormatException('Invalid customer coordinates.');
    }

    final customerAddress = customerJson['address'];
    final customerPhone = customerJson['phone'];
    if ((customerAddress != null && customerAddress is! String) ||
        (customerPhone != null && customerPhone is! String)) {
      throw const FormatException('Invalid customer contact details.');
    }

    final dateLabel = _dateLabel(date, scheduledForToday);
    final name = customerName.trim();
    return TaskModel(
      id: id.toString(),
      apiId: id,
      title: 'Visit $name',
      customerName: name,
      schedule: dateLabel,
      scheduledDate: date,
      isToday: scheduledForToday,
      status: status,
      customerId: customerId,
      customerAddress: customerAddress is String ? customerAddress : null,
      customerPhone: customerPhone is String ? customerPhone : null,
      customerLatitude: customerLatitude is num
          ? customerLatitude.toDouble()
          : null,
      customerLongitude: customerLongitude is num
          ? customerLongitude.toDouble()
          : null,
      medicines: medicines,
    );
  }

  static bool _isSameDate(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static String _dateLabel(DateTime date, bool isToday) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final formattedDate = '${months[date.month - 1]} ${date.day}, ${date.year}';
    if (isToday) return 'Today • $formattedDate';

    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tomorrow • $formattedDate';
    }
    return formattedDate;
  }
}

class TaskMedicine {
  const TaskMedicine({
    required this.id,
    required this.name,
    this.strength,
    this.dosageForm,
    this.description,
  });

  final int id;
  final String name;
  final String? strength;
  final String? dosageForm;
  final String? description;

  factory TaskMedicine.fromJson(Map<String, dynamic> json) {
    final id = json['medicineId'];
    final name = json['name'];
    final strength = json['strength'];
    final dosageForm = json['dosageForm'];
    final description = json['description'];

    if (id is! int ||
        name is! String ||
        (strength != null && strength is! String) ||
        (dosageForm != null && dosageForm is! String) ||
        (description != null && description is! String)) {
      throw const FormatException('Invalid task medicine response.');
    }

    return TaskMedicine(
      id: id,
      name: name,
      strength: strength is String ? strength : null,
      dosageForm: dosageForm is String ? dosageForm : null,
      description: description is String ? description : null,
    );
  }
}

enum TaskFilter { all, today, upcoming }

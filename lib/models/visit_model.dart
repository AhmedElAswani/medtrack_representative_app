import 'task_model.dart';

class VisitModel {
  const VisitModel({
    required this.visitId,
    required this.taskId,
    required this.status,
    required this.startedAtUtc,
    required this.scheduledDate,
    required this.checkInLatitude,
    required this.checkInLongitude,
    required this.checkInAccuracyMeters,
    required this.customerName,
    required this.customerAddress,
    required this.customerPhone,
    required this.customerLatitude,
    required this.customerLongitude,
    required this.medicines,
  });

  final int visitId;
  final int taskId;
  final String status;
  final DateTime startedAtUtc;
  final DateTime scheduledDate;
  final double checkInLatitude;
  final double checkInLongitude;
  final double checkInAccuracyMeters;
  final String customerName;
  final String? customerAddress;
  final String? customerPhone;
  final double? customerLatitude;
  final double? customerLongitude;
  final List<TaskMedicine> medicines;

  factory VisitModel.fromStartJson(Map<String, dynamic> json, TaskModel task) {
    final visitId = json['visitId'];
    final taskId = json['taskId'];
    final status = json['status'];
    final startedAt = json['startedAtUtc'];
    final latitude = json['checkInLatitude'];
    final longitude = json['checkInLongitude'];
    final accuracy = json['checkInAccuracyMeters'];

    if (visitId is! int ||
        taskId is! int ||
        taskId != task.apiId ||
        status is! String ||
        startedAt is! String ||
        latitude is! num ||
        longitude is! num ||
        accuracy is! num) {
      throw const FormatException('Invalid visit-start response.');
    }

    final startedAtUtc = DateTime.tryParse(startedAt);
    if (startedAtUtc == null) {
      throw const FormatException('Invalid visit start time.');
    }

    return VisitModel(
      visitId: visitId,
      taskId: taskId,
      status: status,
      startedAtUtc: startedAtUtc,
      scheduledDate: task.scheduledDate,
      checkInLatitude: latitude.toDouble(),
      checkInLongitude: longitude.toDouble(),
      checkInAccuracyMeters: accuracy.toDouble(),
      customerName: task.customerName,
      customerAddress: task.customerAddress,
      customerPhone: task.customerPhone,
      customerLatitude: task.customerLatitude,
      customerLongitude: task.customerLongitude,
      medicines: task.medicines,
    );
  }

  factory VisitModel.fromActiveJson(Map<String, dynamic> json) {
    final visitId = json['visitId'];
    final taskId = json['taskId'];
    final status = json['status'];
    final startedAt = json['startedAtUtc'];
    final scheduledDate = json['scheduledDate'];
    final latitude = json['checkInLatitude'];
    final longitude = json['checkInLongitude'];
    final accuracy = json['checkInAccuracyMeters'];
    final customer = json['customer'];
    final rawMedicines = json['medicines'];

    if (visitId is! int ||
        taskId is! int ||
        status is! String ||
        startedAt is! String ||
        scheduledDate is! String ||
        latitude is! num ||
        longitude is! num ||
        accuracy is! num ||
        customer is! Map ||
        rawMedicines is! List) {
      throw const FormatException('Invalid active-visit response.');
    }

    final startedAtUtc = DateTime.tryParse(startedAt);
    final scheduledDateTime = DateTime.tryParse(scheduledDate);
    if (startedAtUtc == null || scheduledDateTime == null) {
      throw const FormatException('Invalid active-visit date.');
    }

    final customerJson = customer.map(
      (key, value) => MapEntry(key.toString(), value),
    );
    final customerId = customerJson['id'];
    final customerName = customerJson['name'];
    final customerAddress = customerJson['address'];
    final customerPhone = customerJson['phone'];
    final customerLatitude = customerJson['latitude'];
    final customerLongitude = customerJson['longitude'];
    if (customerId is! int ||
        customerName is! String ||
        (customerAddress != null && customerAddress is! String) ||
        (customerPhone != null && customerPhone is! String) ||
        (customerLatitude != null && customerLatitude is! num) ||
        (customerLongitude != null && customerLongitude is! num)) {
      throw const FormatException('Invalid active-visit customer response.');
    }

    final medicines = rawMedicines
        .map((item) {
          if (item is! Map) {
            throw const FormatException('Invalid active-visit medicine.');
          }
          return TaskMedicine.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          );
        })
        .toList(growable: false);

    return VisitModel(
      visitId: visitId,
      taskId: taskId,
      status: status,
      startedAtUtc: startedAtUtc,
      scheduledDate: scheduledDateTime,
      checkInLatitude: latitude.toDouble(),
      checkInLongitude: longitude.toDouble(),
      checkInAccuracyMeters: accuracy.toDouble(),
      customerName: customerName,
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
}

class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
}

class ReportReceipt {
  const ReportReceipt({
    required this.reportId,
    required this.visitId,
    required this.status,
    required this.submittedAtUtc,
  });

  final int reportId;
  final int visitId;
  final String status;
  final DateTime submittedAtUtc;

  factory ReportReceipt.fromJson(Map<String, dynamic> json) {
    final reportId = json['reportId'];
    final visitId = json['visitId'];
    final status = json['status'];
    final submittedAt = json['submittedAtUtc'];
    if (reportId is! int ||
        visitId is! int ||
        status is! String ||
        submittedAt is! String) {
      throw const FormatException('Invalid report-submission response.');
    }
    final submittedAtUtc = DateTime.tryParse(submittedAt);
    if (submittedAtUtc == null) {
      throw const FormatException('Invalid report submission time.');
    }
    return ReportReceipt(
      reportId: reportId,
      visitId: visitId,
      status: status,
      submittedAtUtc: submittedAtUtc,
    );
  }
}

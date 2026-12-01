import 'package:flutter_test/flutter_test.dart';
import 'package:medtrack_representative_app/blocs/visits/visit_bloc.dart';
import 'package:medtrack_representative_app/models/task_model.dart';
import 'package:medtrack_representative_app/models/visit_model.dart';
import 'package:medtrack_representative_app/repositories/visit_repository.dart';
import 'package:medtrack_representative_app/services/location_service.dart';

void main() {
  test('GPS verification rejects accuracy above 100 meters', () async {
    final bloc = VisitBloc(
      visitGateway: _FakeVisitGateway(),
      locationGateway: _FakeLocationGateway(
        const DeviceLocation(
          latitude: 30.0444,
          longitude: 31.2357,
          accuracyMeters: 100.1,
        ),
      ),
    );
    await _confirmNoActiveVisit(bloc);

    final failure = bloc.stream.firstWhere(
      (state) => state.operation == VisitOperation.failure,
    );
    bloc.add(LocationVerificationRequested(_task()));
    final state = await failure;

    expect(
      state.error,
      'GPS accuracy must be 100 meters or better. Retry outdoors.',
    );
    await bloc.close();
  });

  test('GPS verification rejects locations over 100 meters away', () async {
    final bloc = VisitBloc(
      visitGateway: _FakeVisitGateway(),
      locationGateway: _FakeLocationGateway(
        const DeviceLocation(
          latitude: 30.05,
          longitude: 31.2357,
          accuracyMeters: 10,
        ),
      ),
    );
    await _confirmNoActiveVisit(bloc);

    final failure = bloc.stream.firstWhere(
      (state) => state.operation == VisitOperation.failure,
    );
    bloc.add(LocationVerificationRequested(_task()));
    final state = await failure;

    expect(
      state.error,
      'You are more than 100 meters from the customer location.',
    );
    await bloc.close();
  });

  test('409 on visit start refreshes and exposes the active visit', () async {
    final task = _task();
    const location = DeviceLocation(
      latitude: 30.0444,
      longitude: 31.2357,
      accuracyMeters: 10,
    );
    final activeVisit = VisitModel(
      visitId: 90,
      taskId: task.apiId!,
      status: 'InProgress',
      startedAtUtc: DateTime.now().toUtc(),
      scheduledDate: task.scheduledDate,
      checkInLatitude: location.latitude,
      checkInLongitude: location.longitude,
      checkInAccuracyMeters: location.accuracyMeters,
      customerName: task.customerName,
      customerAddress: task.customerAddress,
      customerPhone: task.customerPhone,
      customerLatitude: task.customerLatitude,
      customerLongitude: task.customerLongitude,
      medicines: task.medicines,
    );
    final bloc = VisitBloc(
      visitGateway: _FakeVisitGateway(
        activeVisit: activeVisit,
        startError: const VisitApiException(
          'An active visit already exists.',
          statusCode: 409,
        ),
      ),
      locationGateway: const _FakeLocationGateway(location),
    );
    await _confirmNoActiveVisit(bloc);

    final verified = bloc.stream.firstWhere(
      (state) => state.operation == VisitOperation.locationVerified,
    );
    bloc.add(LocationVerificationRequested(task));
    await verified;

    final active = bloc.stream.firstWhere(
      (state) =>
          state.operation == VisitOperation.active && state.activeVisit != null,
    );
    bloc.add(VisitStartRequested(task: task, location: location));
    final state = await active;

    expect(state.activeVisit?.visitId, 90);
    await bloc.close();
  });
}

Future<void> _confirmNoActiveVisit(VisitBloc bloc) async {
  final checked = bloc.stream.firstWhere((state) => state.activeVisitChecked);
  bloc.add(ActiveVisitRequested());
  await checked;
}

TaskModel _task() {
  final now = DateTime.now();
  return TaskModel(
    id: '42',
    apiId: 42,
    title: 'Visit ABC Pharma',
    customerName: 'ABC Pharma',
    schedule: 'Today',
    scheduledDate: DateTime(now.year, now.month, now.day),
    isToday: true,
    status: 'Scheduled',
    customerLatitude: 30.0444,
    customerLongitude: 31.2357,
  );
}

class _FakeLocationGateway implements LocationGateway {
  const _FakeLocationGateway(this.location);

  final DeviceLocation location;

  @override
  Future<DeviceLocation> currentLocation() async => location;
}

class _FakeVisitGateway implements VisitGateway {
  _FakeVisitGateway({this.activeVisit, this.startError});

  final VisitModel? activeVisit;
  final VisitApiException? startError;
  var _activeVisitRequests = 0;

  @override
  Future<VisitModel?> fetchActiveVisit() async {
    _activeVisitRequests++;
    return _activeVisitRequests == 1 ? null : activeVisit;
  }

  @override
  Future<VisitModel> startVisit(TaskModel task, DeviceLocation location) async {
    if (startError != null) throw startError!;
    throw UnimplementedError();
  }

  @override
  Future<void> abandonVisit(int visitId, String reason) async {
    throw UnimplementedError();
  }

  @override
  Future<ReportReceipt> submitReport({
    required int visitId,
    required String summary,
    required String? notes,
    required String? nextStep,
  }) async {
    throw UnimplementedError();
  }
}

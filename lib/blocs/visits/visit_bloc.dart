import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import '../../models/task_model.dart';
import '../../models/visit_model.dart';
import '../../repositories/visit_repository.dart';
import '../../services/location_service.dart';
import '../../core/network/idempotency_storage.dart';

enum VisitOperation {
  initial,
  loadingActive,
  idle,
  locationLoading,
  locationVerified,
  starting,
  active,
  abandoning,
  submittingReport,
  reportSubmitted,
  failure,
}

class VisitState {
  const VisitState({
    this.operation = VisitOperation.initial,
    this.activeVisitChecked = false,
    this.activeVisit,
    this.completedVisit,
    this.task,
    this.location,
    this.distanceMeters,
    this.reportReceipt,
    this.error,
  });

  final VisitOperation operation;
  final bool activeVisitChecked;
  final VisitModel? activeVisit;
  final VisitModel? completedVisit;
  final TaskModel? task;
  final DeviceLocation? location;
  final double? distanceMeters;
  final ReportReceipt? reportReceipt;
  final String? error;

  VisitState copyWith({
    VisitOperation? operation,
    bool? activeVisitChecked,
    VisitModel? activeVisit,
    bool clearActiveVisit = false,
    VisitModel? completedVisit,
    bool clearCompletedVisit = false,
    TaskModel? task,
    bool clearTask = false,
    DeviceLocation? location,
    bool clearLocation = false,
    double? distanceMeters,
    bool clearDistance = false,
    ReportReceipt? reportReceipt,
    bool clearReportReceipt = false,
    String? error,
    bool clearError = false,
  }) {
    return VisitState(
      operation: operation ?? this.operation,
      activeVisitChecked: activeVisitChecked ?? this.activeVisitChecked,
      activeVisit: clearActiveVisit ? null : activeVisit ?? this.activeVisit,
      completedVisit: clearCompletedVisit
          ? null
          : completedVisit ?? this.completedVisit,
      task: clearTask ? null : task ?? this.task,
      location: clearLocation ? null : location ?? this.location,
      distanceMeters: clearDistance
          ? null
          : distanceMeters ?? this.distanceMeters,
      reportReceipt: clearReportReceipt
          ? null
          : reportReceipt ?? this.reportReceipt,
      error: clearError ? null : error ?? this.error,
    );
  }
}

sealed class VisitEvent {}

final class ActiveVisitRequested extends VisitEvent {}

final class LocationVerificationRequested extends VisitEvent {
  LocationVerificationRequested(this.task);

  final TaskModel task;
}

final class VisitStartRequested extends VisitEvent {
  VisitStartRequested({required this.task, required this.location});

  final TaskModel task;
  final DeviceLocation location;
}

final class VisitAbandonRequested extends VisitEvent {
  VisitAbandonRequested(this.reason);

  final String reason;
}

final class VisitReportRequested extends VisitEvent {
  VisitReportRequested({
    required this.products,
    required this.notes,
    required this.nextStep,
    this.manualSummary,
  });

  final List<String> products;
  final String notes;
  final String nextStep;
  final String? manualSummary;
}

class VisitBloc extends Bloc<VisitEvent, VisitState> {
  VisitBloc({required this.visitGateway, required this.locationGateway})
    : super(const VisitState()) {
    on<ActiveVisitRequested>(_onActiveVisitRequested);
    on<LocationVerificationRequested>(_onLocationVerificationRequested);
    on<VisitStartRequested>(_onVisitStartRequested);
    on<VisitAbandonRequested>(_onVisitAbandonRequested);
    on<VisitReportRequested>(_onVisitReportRequested);
  }

  final VisitGateway visitGateway;
  final LocationGateway locationGateway;

  Future<void> _onActiveVisitRequested(
    ActiveVisitRequested event,
    Emitter<VisitState> emit,
  ) async {
    emit(
      state.copyWith(operation: VisitOperation.loadingActive, clearError: true),
    );
    try {
      final activeVisit = await visitGateway.fetchActiveVisit();
      if (activeVisit == null) {
        emit(
          state.copyWith(
            operation: VisitOperation.idle,
            activeVisitChecked: true,
            clearActiveVisit: true,
            clearTask: true,
            clearLocation: true,
            clearDistance: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            operation: VisitOperation.active,
            activeVisitChecked: true,
            activeVisit: activeVisit,
            clearTask: true,
            clearLocation: true,
            clearDistance: true,
          ),
        );
      }
    } on VisitApiException catch (error) {
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    }
  }

  Future<void> _onLocationVerificationRequested(
    LocationVerificationRequested event,
    Emitter<VisitState> emit,
  ) async {
    if (state.activeVisit != null) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'Finish or abandon your active visit before starting another.',
        ),
      );
      return;
    }
    if (!state.activeVisitChecked) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'Could not confirm whether another visit is active.',
        ),
      );
      return;
    }
    if (event.task.status != 'Scheduled' || !event.task.isToday) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'This visit can only be started on its scheduled date.',
        ),
      );
      return;
    }
    final latitude = event.task.customerLatitude;
    final longitude = event.task.customerLongitude;
    if (latitude == null || longitude == null) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'Customer location is unavailable for this task.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        operation: VisitOperation.locationLoading,
        task: event.task,
        clearLocation: true,
        clearDistance: true,
        clearError: true,
      ),
    );
    try {
      final location = await locationGateway.currentLocation();
      if (!location.latitude.isFinite ||
          !location.longitude.isFinite ||
          !location.accuracyMeters.isFinite ||
          location.latitude < -90 ||
          location.latitude > 90 ||
          location.longitude < -180 ||
          location.longitude > 180 ||
          location.accuracyMeters <= 0 ||
          location.accuracyMeters > 100) {
        emit(
          state.copyWith(
            operation: VisitOperation.failure,
            error: 'GPS accuracy must be 100 meters or better. Retry outdoors.',
          ),
        );
        return;
      }

      final distance = Geolocator.distanceBetween(
        location.latitude,
        location.longitude,
        latitude,
        longitude,
      );
      if (distance > 100) {
        emit(
          state.copyWith(
            operation: VisitOperation.failure,
            error: 'You are more than 100 meters from the customer location.',
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          operation: VisitOperation.locationVerified,
          task: event.task,
          location: location,
          distanceMeters: distance,
          clearError: true,
        ),
      );
    } on LocationException catch (error) {
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    }
  }

  Future<void> _onVisitStartRequested(
    VisitStartRequested event,
    Emitter<VisitState> emit,
  ) async {
    if (state.activeVisit != null) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'An active visit is already in progress.',
        ),
      );
      return;
    }
    if (state.operation != VisitOperation.locationVerified ||
        state.task?.apiId != event.task.apiId ||
        state.location != event.location) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error:
              'Verify the current device location before starting the visit.',
        ),
      );
      return;
    }

    emit(state.copyWith(operation: VisitOperation.starting, clearError: true));
    try {
      final visit = await visitGateway.startVisit(event.task, event.location);
      emit(
        state.copyWith(
          operation: VisitOperation.active,
          activeVisit: visit,
          clearCompletedVisit: true,
          clearError: true,
        ),
      );
    } on VisitApiException catch (error) {
      if (error.statusCode == 409) {
        try {
          final activeVisit = await visitGateway.fetchActiveVisit();
          if (activeVisit != null) {
            emit(
              state.copyWith(
                operation: VisitOperation.active,
                activeVisitChecked: true,
                activeVisit: activeVisit,
                clearTask: true,
                clearLocation: true,
                clearDistance: true,
                clearError: true,
              ),
            );
            return;
          }
        } on VisitApiException catch (refreshError) {
          emit(
            state.copyWith(
              operation: VisitOperation.failure,
              error:
                  'Could not refresh the active visit: ${refreshError.message}',
            ),
          );
          return;
        }
      }
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    } on IdempotencyException catch (error) {
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    }
  }

  Future<void> _onVisitAbandonRequested(
    VisitAbandonRequested event,
    Emitter<VisitState> emit,
  ) async {
    final visit = state.activeVisit;
    if (visit == null) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'There is no active visit to abandon.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(operation: VisitOperation.abandoning, clearError: true),
    );
    try {
      await visitGateway.abandonVisit(visit.visitId, event.reason);
      emit(
        state.copyWith(
          operation: VisitOperation.idle,
          clearActiveVisit: true,
          clearTask: true,
          clearLocation: true,
          clearDistance: true,
          clearError: true,
        ),
      );
    } on VisitApiException catch (error) {
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    }
  }

  Future<void> _onVisitReportRequested(
    VisitReportRequested event,
    Emitter<VisitState> emit,
  ) async {
    final visit = state.activeVisit;
    if (visit == null) {
      emit(
        state.copyWith(
          operation: VisitOperation.failure,
          error: 'There is no active visit to report.',
        ),
      );
      return;
    }

    final products = event.products.map((product) => product.trim()).toList();
    final summary = products.isNotEmpty
        ? 'Products discussed: ${products.join(', ')}'
        : event.manualSummary?.trim() ?? '';
    emit(
      state.copyWith(
        operation: VisitOperation.submittingReport,
        clearError: true,
      ),
    );
    try {
      final receipt = await visitGateway.submitReport(
        visitId: visit.visitId,
        summary: summary,
        notes: event.notes,
        nextStep: event.nextStep,
      );
      emit(
        state.copyWith(
          operation: VisitOperation.reportSubmitted,
          activeVisitChecked: true,
          completedVisit: visit,
          reportReceipt: receipt,
          clearActiveVisit: true,
          clearTask: true,
          clearLocation: true,
          clearDistance: true,
          clearError: true,
        ),
      );
    } on VisitApiException catch (error) {
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    } on IdempotencyException catch (error) {
      emit(
        state.copyWith(operation: VisitOperation.failure, error: error.message),
      );
    }
  }
}

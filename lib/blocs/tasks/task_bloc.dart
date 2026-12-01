import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/task_model.dart';
import '../../repositories/task_repository.dart';

sealed class TaskEvent {}

final class TaskListRequested extends TaskEvent {}

final class TaskFilterChanged extends TaskEvent {
  TaskFilterChanged(this.filter);

  final TaskFilter filter;
}

final class TaskDetailsRequested extends TaskEvent {
  TaskDetailsRequested(this.task);

  final TaskModel task;
}

final class TaskDetailsCleared extends TaskEvent {}

sealed class TaskState {}

final class TaskInitial extends TaskState {}

final class TaskLoading extends TaskState {}

final class TaskLoadFailure extends TaskState {
  TaskLoadFailure(this.message);

  final String message;
}

final class TaskLoaded extends TaskState {
  TaskLoaded({
    required this.allTasks,
    this.filter = TaskFilter.all,
    this.detailsLoading = false,
    this.selectedDetails,
    this.detailsError,
  });

  final List<TaskModel> allTasks;
  final TaskFilter filter;
  final bool detailsLoading;
  final TaskModel? selectedDetails;
  final String? detailsError;

  List<TaskModel> get visibleTasks => switch (filter) {
    TaskFilter.all => allTasks,
    TaskFilter.today => allTasks.where((task) => task.isToday).toList(),
    TaskFilter.upcoming => allTasks.where((task) => !task.isToday).toList(),
  };

  List<TaskModel> get todayTasks =>
      allTasks.where((task) => task.isToday).toList();

  List<TaskModel> get upcomingTasks =>
      allTasks.where((task) => !task.isToday).toList();

  TaskLoaded copyWith({
    TaskFilter? filter,
    bool? detailsLoading,
    TaskModel? selectedDetails,
    String? detailsError,
    bool clearDetails = false,
  }) {
    return TaskLoaded(
      allTasks: allTasks,
      filter: filter ?? this.filter,
      detailsLoading: detailsLoading ?? this.detailsLoading,
      selectedDetails: clearDetails
          ? null
          : selectedDetails ?? this.selectedDetails,
      detailsError: clearDetails ? null : detailsError ?? this.detailsError,
    );
  }
}

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  TaskBloc({required this.taskGateway}) : super(TaskInitial()) {
    on<TaskListRequested>(_onTaskListRequested);
    on<TaskFilterChanged>(_onTaskFilterChanged);
    on<TaskDetailsRequested>(_onTaskDetailsRequested);
    on<TaskDetailsCleared>(_onTaskDetailsCleared);
  }

  final TaskGateway taskGateway;

  Future<void> _onTaskListRequested(
    TaskListRequested event,
    Emitter<TaskState> emit,
  ) async {
    emit(TaskLoading());
    try {
      final tasks = await taskGateway.fetchTasks();
      emit(TaskLoaded(allTasks: tasks));
    } on TaskApiException catch (error) {
      emit(TaskLoadFailure(error.message));
    }
  }

  void _onTaskFilterChanged(TaskFilterChanged event, Emitter<TaskState> emit) {
    final currentState = state;
    if (currentState is TaskLoaded) {
      emit(currentState.copyWith(filter: event.filter, clearDetails: true));
    }
  }

  Future<void> _onTaskDetailsRequested(
    TaskDetailsRequested event,
    Emitter<TaskState> emit,
  ) async {
    final currentState = state;
    if (currentState is! TaskLoaded) return;

    emit(currentState.copyWith(detailsLoading: true, clearDetails: true));
    try {
      final details = await taskGateway.fetchTaskDetails(event.task);
      final loadedState = state;
      if (loadedState is TaskLoaded) {
        emit(
          loadedState.copyWith(detailsLoading: false, selectedDetails: details),
        );
      }
    } on TaskApiException catch (error) {
      final loadedState = state;
      if (loadedState is TaskLoaded) {
        emit(
          loadedState.copyWith(
            detailsLoading: false,
            detailsError: error.message,
          ),
        );
      }
    }
  }

  void _onTaskDetailsCleared(
    TaskDetailsCleared event,
    Emitter<TaskState> emit,
  ) {
    final currentState = state;
    if (currentState is TaskLoaded) {
      emit(currentState.copyWith(clearDetails: true, detailsLoading: false));
    }
  }
}

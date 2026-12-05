import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/task_model.dart';
import '../../repositories/task_repository.dart';

sealed class TaskEvent {}

final class TaskListRequested extends TaskEvent {}

final class TaskRefreshRequested extends TaskEvent {}

final class TaskListCleared extends TaskEvent {}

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
    this.isRefreshing = false,
    this.selectedDetails,
    this.detailsError,
    this.refreshError,
  });

  final List<TaskModel> allTasks;
  final TaskFilter filter;
  final bool detailsLoading;
  final bool isRefreshing;
  final TaskModel? selectedDetails;
  final String? detailsError;
  final String? refreshError;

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
    List<TaskModel>? allTasks,
    TaskFilter? filter,
    bool? detailsLoading,
    bool? isRefreshing,
    TaskModel? selectedDetails,
    String? detailsError,
    String? refreshError,
    bool clearDetails = false,
    bool clearRefreshError = false,
  }) {
    return TaskLoaded(
      allTasks: allTasks ?? this.allTasks,
      filter: filter ?? this.filter,
      detailsLoading: detailsLoading ?? this.detailsLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      selectedDetails: clearDetails
          ? null
          : selectedDetails ?? this.selectedDetails,
      detailsError: clearDetails ? null : detailsError ?? this.detailsError,
      refreshError: clearRefreshError
          ? null
          : refreshError ?? this.refreshError,
    );
  }
}

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  TaskBloc({required this.taskGateway}) : super(TaskInitial()) {
    on<TaskListRequested>(_onTaskListRequested);
    on<TaskRefreshRequested>(_onTaskRefreshRequested);
    on<TaskListCleared>(_clearTaskList);
    on<TaskFilterChanged>(_onTaskFilterChanged);
    on<TaskDetailsRequested>(_onTaskDetailsRequested);
    on<TaskDetailsCleared>(_onTaskDetailsCleared);
  }

  final TaskGateway taskGateway;
  final Set<int> _fetchingTaskGenerations = {};
  int _taskLoadGeneration = 0;

  Future<void> _onTaskListRequested(
    TaskListRequested event,
    Emitter<TaskState> emit,
  ) async {
    final generation = _taskLoadGeneration;
    if (!_fetchingTaskGenerations.add(generation)) return;
    emit(TaskLoading());
    try {
      final tasks = await taskGateway.fetchTasks();
      if (generation == _taskLoadGeneration) {
        emit(TaskLoaded(allTasks: tasks));
      }
    } on TaskApiException catch (error) {
      if (generation == _taskLoadGeneration) {
        emit(TaskLoadFailure(error.message));
      }
    } finally {
      _fetchingTaskGenerations.remove(generation);
    }
  }

  Future<void> _onTaskRefreshRequested(
    TaskRefreshRequested event,
    Emitter<TaskState> emit,
  ) async {
    final currentState = state;
    final generation = _taskLoadGeneration;
    if (currentState is! TaskLoaded ||
        !_fetchingTaskGenerations.add(generation)) {
      return;
    }

    emit(currentState.copyWith(isRefreshing: true, clearRefreshError: true));
    try {
      final tasks = await taskGateway.fetchTasks();
      final loadedState = state;
      if (generation == _taskLoadGeneration && loadedState is TaskLoaded) {
        emit(
          loadedState.copyWith(
            allTasks: tasks,
            isRefreshing: false,
            clearRefreshError: true,
          ),
        );
      }
    } on TaskApiException catch (error) {
      final loadedState = state;
      if (generation == _taskLoadGeneration && loadedState is TaskLoaded) {
        emit(
          loadedState.copyWith(
            isRefreshing: false,
            refreshError: error.message,
          ),
        );
      }
    } finally {
      _fetchingTaskGenerations.remove(generation);
    }
  }

  void _clearTaskList(TaskListCleared event, Emitter<TaskState> emit) {
    _taskLoadGeneration++;
    emit(TaskInitial());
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

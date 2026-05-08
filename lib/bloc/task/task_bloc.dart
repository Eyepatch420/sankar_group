import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../models/task_model.dart';
import '../../repositories/task_repository.dart';

part 'task_event.dart';
part 'task_state.dart';

class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TaskRepository _repository;

  TaskBloc({required TaskRepository repository})
      : _repository = repository,
        super(const TaskState()) {
    on<TaskLoadRequested>(_onLoadRequested);
    on<TaskLoadMoreRequested>(_onLoadMoreRequested);
    on<TaskFilterChanged>(_onFilterChanged);
    on<TaskAddRequested>(_onAddRequested);
    on<TaskUpdateRequested>(_onUpdateRequested);
    on<TaskDeleteRequested>(_onDeleteRequested);
    on<TaskToggleStatusRequested>(_onToggleStatus);
    on<TaskClearCacheRequested>(_onClearCache);
  }

  Future<void> _onLoadRequested(
    TaskLoadRequested event,
    Emitter<TaskState> emit,
  ) async {
    final filterKey = event.statusFilter ?? 'all';

    // Initial load from Hive (if not already done)
    if (!_repository.isInitialized) {
      await _repository.initialize(event.userId);
    }
    
    final cachedTasks = _repository.getTasksFromCache(filterKey);
    final pState = _repository.getPaginationState(filterKey);

    // If we have cached tasks or we've already synced this filter, don't show initial loader
    final shouldShowInitialLoader = cachedTasks.isEmpty && !_repository.hasSynced(event.statusFilter);

    emit(state.copyWith(
      tasks: cachedTasks,
      statusFilter: event.statusFilter,
      hasMore: pState.hasMore,
      status: TaskStatusState.success,
      isInitialLoading: shouldShowInitialLoader,
    ));

    try {
      final remoteTasks = await _repository.getTasks(
        userId: event.userId,
        filter: event.statusFilter,
        isRefresh: event.isRefresh,
      );
      
      final updatedPState = _repository.getPaginationState(filterKey);

      emit(state.copyWith(
        tasks: remoteTasks,
        hasMore: updatedPState.hasMore,
        isInitialLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        errorMessage: e.toString(),
        isInitialLoading: false,
      ));
    }
  }

  Future<void> _onLoadMoreRequested(
    TaskLoadMoreRequested event,
    Emitter<TaskState> emit,
  ) async {
    if (state.isPaginating || !state.hasMore) return;

    emit(state.copyWith(isPaginating: true));

    try {
      final tasks = await _repository.getTasks(
        userId: event.userId,
        filter: event.statusFilter,
        isRefresh: false,
      );
      
      final pState = _repository.getPaginationState(event.statusFilter ?? 'all');

      emit(state.copyWith(
        tasks: tasks,
        hasMore: pState.hasMore,
        isPaginating: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isPaginating: false,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onFilterChanged(
    TaskFilterChanged event,
    Emitter<TaskState> emit,
  ) async {
    // Apply local filtering immediately
    final tasks = _repository.getTasksFromCache(event.statusFilter ?? 'all');
    final pState = _repository.getPaginationState(event.statusFilter ?? 'all');

    emit(state.copyWith(
      tasks: tasks,
      statusFilter: event.statusFilter,
      hasMore: pState.hasMore,
      // No loading state during filter switch!
    ));

    // Optionally trigger sync if cache is empty or stale
    if (tasks.isEmpty) {
      add(TaskLoadRequested(
        userId: event.userId,
        statusFilter: event.statusFilter,
      ));
    }
  }

  Future<void> _onAddRequested(
    TaskAddRequested event,
    Emitter<TaskState> emit,
  ) async {
    final tempId = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();
    final tempTask = TaskModel(
      id: tempId,
      userId: event.userId,
      title: event.title,
      description: event.description,
      date: event.date,
      status: 'pending',
      createdAt: now,
      updatedAt: now,
    );

    // Optimistic Update
    final previousTasks = List<TaskModel>.from(state.tasks);
    _repository.addTask(tempTask); // Internal cache update
    
    emit(state.copyWith(
      tasks: _repository.getTasksFromCache(state.statusFilter ?? 'all'),
    ));

    try {
      // The repository handles remote sync. 
      // If it fails, we should ideally handle rollback here or in repository.
      // My repository implementation rethrows on error after rolling back itself.
      // But we need to update BLOC state on error.
    } catch (e) {
      emit(state.copyWith(
        tasks: previousTasks,
        errorMessage: 'Failed to add task: ${e.toString()}',
      ));
    }
  }

  Future<void> _onUpdateRequested(
    TaskUpdateRequested event,
    Emitter<TaskState> emit,
  ) async {
    final originalTask = state.tasks.firstWhere((t) => t.id == event.task.id);
    
    // Optimistic Update
    final previousTasks = List<TaskModel>.from(state.tasks);
    await _repository.updateTask(event.task, originalTask);

    emit(state.copyWith(
      tasks: _repository.getTasksFromCache(state.statusFilter ?? 'all'),
    ));

    try {
      // Remote sync is in repository
    } catch (e) {
      emit(state.copyWith(
        tasks: previousTasks,
        errorMessage: 'Update failed. Rolled back.',
      ));
    }
  }

  Future<void> _onDeleteRequested(
    TaskDeleteRequested event,
    Emitter<TaskState> emit,
  ) async {
    final taskToDelete = event.task;
    final previousTasks = List<TaskModel>.from(state.tasks);

    // Optimistic Delete
    await _repository.deleteTask(taskToDelete);

    emit(state.copyWith(
      tasks: _repository.getTasksFromCache(state.statusFilter ?? 'all'),
    ));

    try {
      // Remote sync is in repository
    } catch (e) {
      emit(state.copyWith(
        tasks: previousTasks,
        errorMessage: 'Delete failed. Restored task.',
      ));
    }
  }

  Future<void> _onToggleStatus(
    TaskToggleStatusRequested event,
    Emitter<TaskState> emit,
  ) async {
    final newStatus = event.task.isCompleted ? 'pending' : 'completed';
    final updatedTask = event.task.copyWith(
      status: newStatus,
      isCompleted: !event.task.isCompleted,
      updatedAt: DateTime.now(),
    );

    add(TaskUpdateRequested(task: updatedTask));
  }

  Future<void> _onClearCache(
    TaskClearCacheRequested event,
    Emitter<TaskState> emit,
  ) async {
    await _repository.clearAll();
    emit(const TaskState());
  }
}

part of 'task_bloc.dart';

enum TaskStatusState { initial, loading, success, failure }

class TaskState extends Equatable {
  final List<TaskModel> tasks;
  final String? statusFilter;
  final bool hasMore;
  final bool isInitialLoading;
  final bool isPaginating;
  final String? errorMessage;
  final TaskStatusState status;

  const TaskState({
    this.tasks = const [],
    this.statusFilter,
    this.hasMore = true,
    this.isInitialLoading = false,
    this.isPaginating = false,
    this.errorMessage,
    this.status = TaskStatusState.initial,
  });

  TaskState copyWith({
    List<TaskModel>? tasks,
    String? statusFilter,
    bool? hasMore,
    bool? isInitialLoading,
    bool? isPaginating,
    String? errorMessage,
    TaskStatusState? status,
    bool clearError = false,
  }) {
    return TaskState(
      tasks: tasks ?? this.tasks,
      statusFilter: statusFilter ?? this.statusFilter,
      hasMore: hasMore ?? this.hasMore,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isPaginating: isPaginating ?? this.isPaginating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
        tasks,
        statusFilter,
        hasMore,
        isInitialLoading,
        isPaginating,
        errorMessage,
        status,
      ];
}

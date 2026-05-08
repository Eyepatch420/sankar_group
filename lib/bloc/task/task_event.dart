part of 'task_bloc.dart';

abstract class TaskEvent extends Equatable {
  const TaskEvent();

  @override
  List<Object?> get props => [];
}

class TaskLoadRequested extends TaskEvent {
  final String userId;
  final String? statusFilter;
  final bool isRefresh;

  const TaskLoadRequested({
    required this.userId, 
    this.statusFilter,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [userId, statusFilter, isRefresh];
}

class TaskLoadMoreRequested extends TaskEvent {
  final String userId;
  final String? statusFilter;

  const TaskLoadMoreRequested({required this.userId, this.statusFilter});

  @override
  List<Object?> get props => [userId, statusFilter];
}

class TaskFilterChanged extends TaskEvent {
  final String userId;
  final String? statusFilter;

  const TaskFilterChanged({required this.userId, this.statusFilter});

  @override
  List<Object?> get props => [userId, statusFilter];
}

class TaskAddRequested extends TaskEvent {
  final String userId;
  final String title;
  final String description;
  final DateTime date;

  const TaskAddRequested({
    required this.userId,
    required this.title,
    required this.description,
    required this.date,
  });

  @override
  List<Object?> get props => [userId, title, description, date];
}

class TaskUpdateRequested extends TaskEvent {
  final TaskModel task;

  const TaskUpdateRequested({required this.task});

  @override
  List<Object?> get props => [task];
}

class TaskDeleteRequested extends TaskEvent {
  final TaskModel task;

  const TaskDeleteRequested({required this.task});

  @override
  List<Object?> get props => [task];
}

class TaskToggleStatusRequested extends TaskEvent {
  final TaskModel task;

  const TaskToggleStatusRequested({required this.task});

  @override
  List<Object?> get props => [task.id];
}

class TaskClearCacheRequested extends TaskEvent {
  final String userId;

  const TaskClearCacheRequested({required this.userId});

  @override
  List<Object?> get props => [userId];
}

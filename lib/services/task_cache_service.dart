import 'package:hive/hive.dart';
import '../models/task_model.dart';

class TaskCacheService {
  static const String _tasksBoxName = 'tasks_box';
  static const String _metaBoxName = 'tasks_meta_box';

  Box<TaskModel>? _tasksBox;
  Box? _metaBox;

  Future<void> init() async {
    _tasksBox = await Hive.openBox<TaskModel>(_tasksBoxName);
    _metaBox = await Hive.openBox(_metaBoxName);
  }

  // Task methods
  List<TaskModel> getAllTasks() {
    return _tasksBox?.values.toList() ?? [];
  }

  Future<void> saveTask(TaskModel task) async {
    await _tasksBox?.put(task.id, task);
  }

  Future<void> saveAllTasks(List<TaskModel> tasks) async {
    final Map<String, TaskModel> taskMap = {
      for (var task in tasks) task.id: task
    };
    await _tasksBox?.putAll(taskMap);
  }

  Future<void> deleteTask(String taskId) async {
    await _tasksBox?.delete(taskId);
  }

  Future<void> clearTasks() async {
    await _tasksBox?.clear();
  }

  // Meta methods (pagination, last sync, etc.)
  Future<void> savePaginationInfo(String filter, bool hasMore, String? lastDocId) async {
    await _metaBox?.put('${filter}_hasMore', hasMore);
    await _metaBox?.put('${filter}_lastDocId', lastDocId);
  }

  Map<String, dynamic> getPaginationInfo(String filter) {
    return {
      'hasMore': _metaBox?.get('${filter}_hasMore', defaultValue: true) ?? true,
      'lastDocId': _metaBox?.get('${filter}_lastDocId'),
    };
  }

  Future<void> clearAll() async {
    await _tasksBox?.clear();
    await _metaBox?.clear();
  }
}

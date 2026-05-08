import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';
import '../models/pagination_state.dart';
import '../services/task_service.dart';
import '../services/task_cache_service.dart';
import '../utils/app_constants.dart';

class TaskRepository {
  final TaskService _remoteService;
  final TaskCacheService _localService;

  // Memory Cache
  final Map<String, List<TaskModel>> _memoryCache = {
    'all': [],
    'pending': [],
    'inProgress': [],
    'completed': [],
  };

  final Map<String, PaginationState> _paginationStates = {
    'all': const PaginationState(),
    'pending': const PaginationState(),
    'inProgress': const PaginationState(),
    'completed': const PaginationState(),
  };

  bool _isInitialized = false;
  final Set<String> _syncedFilters = {};

  TaskRepository({
    required TaskService remoteService,
    required TaskCacheService localService,
  })  : _remoteService = remoteService,
        _localService = localService;

  // Initialization
  Future<void> initialize(String userId) async {
    if (_isInitialized) return;

    final cachedTasks = _localService.getAllTasks();
    
    // Sort cached tasks by date desc
    cachedTasks.sort((a, b) => b.date.compareTo(a.date));

    // Populate memory cache
    _memoryCache['all'] = List.from(cachedTasks);
    _memoryCache['pending'] = cachedTasks.where((t) => t.status == 'pending').toList();
    _memoryCache['inProgress'] = cachedTasks.where((t) => t.status == 'inProgress' || t.status == 'in_progress').toList();
    _memoryCache['completed'] = cachedTasks.where((t) => t.status == 'completed').toList();

    // Restore pagination states from Hive
    for (final filter in ['all', 'pending', 'inProgress', 'completed']) {
      final meta = _localService.getPaginationInfo(filter);
      _paginationStates[filter] = PaginationState(
        hasMore: meta['hasMore'],
      );
    }
    
    _isInitialized = true;
  }

  bool get isInitialized => _isInitialized;
  bool hasSynced(String? filter) => _syncedFilters.contains(filter ?? 'all');

  // Getters
  List<TaskModel> getTasksFromCache(String filter) => _memoryCache[filter] ?? [];
  
  PaginationState getPaginationState(String filter) => 
      _paginationStates[filter] ?? const PaginationState();

  // Core Fetch Logic
  Future<List<TaskModel>> getTasks({
    required String userId,
    String? filter,
    bool isRefresh = false,
  }) async {
    final filterKey = filter ?? 'all';
    final pState = _paginationStates[filterKey]!;

    if (pState.isFetching) return _memoryCache[filterKey]!;

    // If we have cache and haven't requested a refresh, return it.
    // We only background sync if we haven't synced this session yet.
    if (!isRefresh && (_memoryCache[filterKey]!.isNotEmpty || _syncedFilters.contains(filterKey))) {
      if (!_syncedFilters.contains(filterKey)) {
        _syncWithRemote(userId, filter);
      }
      return _memoryCache[filterKey]!;
    }

    return _fetchFromRemote(userId, filter, isRefresh: isRefresh);
  }

  Future<List<TaskModel>> _fetchFromRemote(
    String userId, 
    String? filter, 
    {bool isRefresh = false}
  ) async {
    final filterKey = filter ?? 'all';
    
    _paginationStates[filterKey] = _paginationStates[filterKey]!.copyWith(isFetching: true);

    try {
      DocumentSnapshot? lastDoc;
      if (!isRefresh) {
        final lastDocId = _localService.getPaginationInfo(filterKey)['lastDocId'];
        if (lastDocId != null) {
          lastDoc = await _remoteService.getDocumentById(lastDocId);
        }
      }

      final remoteTasks = await _remoteService.fetchTasks(
        userId: userId,
        statusFilter: filter,
        lastDocument: isRefresh ? null : lastDoc,
      );

      final hasMore = remoteTasks.length == AppConstants.pageSize;
      final newLastDocId = remoteTasks.isNotEmpty ? remoteTasks.last.id : null;

      if (isRefresh) {
        _memoryCache[filterKey] = List.from(remoteTasks);
      } else {
        // Avoid duplicates
        final existingIds = _memoryCache[filterKey]!.map((t) => t.id).toSet();
        final uniqueNew = remoteTasks.where((t) => !existingIds.contains(t.id)).toList();
        _memoryCache[filterKey] = [..._memoryCache[filterKey]!, ...uniqueNew];
      }

      // Update Local Persistence
      await _localService.saveAllTasks(remoteTasks);
      await _localService.savePaginationInfo(filterKey, hasMore, newLastDocId);

      _paginationStates[filterKey] = PaginationState(
        hasMore: hasMore,
        isFetching: false,
        lastDocument: null, 
      );
      
      _syncedFilters.add(filterKey);

      return _memoryCache[filterKey]!;
    } catch (e) {
      _paginationStates[filterKey] = _paginationStates[filterKey]!.copyWith(isFetching: false);
      rethrow;
    }
  }

  Future<void> _syncWithRemote(String userId, String? filter) async {
    // Basic sync: fetch first page and update if different
    try {
      await _fetchFromRemote(userId, filter, isRefresh: true);
    } catch (_) {}
  }

  // Optimistic Operations
  Future<void> addTask(TaskModel task) async {
    // 1. Update Memory
    _addToCache(task);
    
    // 2. Update Hive
    await _localService.saveTask(task);

    // 3. Remote
    try {
      final serverTask = await _remoteService.addTask(
        userId: task.userId,
        title: task.title,
        description: task.description,
        date: task.date,
      );
      
      // Replace temp task with server task
      _removeFromCache(task.id);
      await _localService.deleteTask(task.id);
      
      _addToCache(serverTask);
      await _localService.saveTask(serverTask);
    } catch (e) {
      _removeFromCache(task.id);
      await _localService.deleteTask(task.id);
      rethrow;
    }
  }

  Future<void> updateTask(TaskModel updatedTask, TaskModel originalTask) async {
    // 1. Memory
    _updateInCache(updatedTask, originalTask);

    // 2. Hive
    await _localService.saveTask(updatedTask);

    // 3. Remote
    try {
      await _remoteService.updateTask(updatedTask);
    } catch (e) {
      _updateInCache(originalTask, updatedTask);
      await _localService.saveTask(originalTask);
      rethrow;
    }
  }

  Future<void> deleteTask(TaskModel task) async {
    // 1. Memory
    _removeFromCache(task.id);

    // 2. Hive
    await _localService.deleteTask(task.id);

    // 3. Remote
    try {
      await _remoteService.deleteTask(task.id, task.userId);
    } catch (e) {
      _addToCache(task);
      await _localService.saveTask(task);
      rethrow;
    }
  }

  // Helper Methods for Cache Manipulation
  void _addToCache(TaskModel task) {
    _memoryCache['all'] = [task, ..._memoryCache['all']!];
    if (task.status == 'pending') _memoryCache['pending'] = [task, ..._memoryCache['pending']!];
    if (task.status == 'inProgress') _memoryCache['inProgress'] = [task, ..._memoryCache['inProgress']!];
    if (task.status == 'completed') _memoryCache['completed'] = [task, ..._memoryCache['completed']!];
  }

  void _removeFromCache(String taskId) {
    _memoryCache['all']!.removeWhere((t) => t.id == taskId);
    _memoryCache['pending']!.removeWhere((t) => t.id == taskId);
    _memoryCache['inProgress']!.removeWhere((t) => t.id == taskId);
    _memoryCache['completed']!.removeWhere((t) => t.id == taskId);
  }

  void _updateInCache(TaskModel updated, TaskModel original) {
    _removeFromCache(original.id);
    _addToCache(updated);
    
    // Re-sort to maintain order if date changed (optional based on requirements)
    _memoryCache['all']!.sort((a, b) => b.date.compareTo(a.date));
  }

  Future<void> clearAll() async {
    _memoryCache.values.forEach((list) => list.clear());
    _paginationStates.keys.forEach((key) => _paginationStates[key] = const PaginationState());
    await _localService.clearAll();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';
import '../utils/app_constants.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<TaskModel>> fetchTasks({
    required String userId,
    DocumentSnapshot? lastDocument,
    String? statusFilter,
  }) async {
    try {
      Query query = _firestore
          .collection('tasks')
          .where('userId', isEqualTo: userId)
          .orderBy('date', descending: true)
          .limit(AppConstants.pageSize);

      if (statusFilter != null) {
        query = query.where('status', isEqualTo: statusFilter);
      }

      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }

      final snapshot = await query.get();
      return snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<TaskModel> addTask({
    required String userId,
    required String title,
    required String description,
    required DateTime date,
  }) async {
    final now = DateTime.now();
    final data = {
      'userId': userId,
      'title': title,
      'description': description,
      'date': Timestamp.fromDate(date),
      'status': 'pending',
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    };

    final docRef = await _firestore.collection('tasks').add(data);

    return TaskModel(
      id: docRef.id,
      userId: userId,
      title: title,
      description: description,
      date: date,
      status: 'pending',
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> updateTask(TaskModel task) async {
    await _firestore.collection('tasks').doc(task.id).update(task.toFirestore());
  }

  Future<void> deleteTask(String taskId, String userId) async {
    await _firestore.collection('tasks').doc(taskId).delete();
  }

  Future<DocumentSnapshot?> getDocumentById(String taskId) async {
    try {
      final doc = await _firestore.collection('tasks').doc(taskId).get();
      return doc.exists ? doc : null;
    } catch (e) {
      return null;
    }
  }
}

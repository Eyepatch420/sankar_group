import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'bloc/auth/auth_bloc.dart';
import 'bloc/quote/quote_bloc.dart';
import 'bloc/task/task_bloc.dart';
import 'models/task_model.dart';
import 'services/auth_service.dart';
import 'services/quote_service.dart';
import 'services/task_cache_service.dart';
import 'services/task_service.dart';
import 'repositories/task_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(TaskModelAdapter());

  final taskCacheService = TaskCacheService();
  await taskCacheService.init();

  final authService = AuthService();
  final taskService = TaskService();
  final quoteService = QuoteService();
  final taskRepository = TaskRepository(
    remoteService: taskService,
    localService: taskCacheService,
  );

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: authService),
        RepositoryProvider.value(value: taskService),
        RepositoryProvider.value(value: quoteService),
        RepositoryProvider.value(value: taskRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => AuthBloc(authService: authService)
              ..add(const AuthCheckRequested()),
          ),
          BlocProvider(
            create: (context) => TaskBloc(repository: taskRepository),
          ),
          BlocProvider(
            create: (context) => QuoteBloc(quoteService: quoteService),
          ),
        ],
        child: const App(),
      ),
    ),
  );
}

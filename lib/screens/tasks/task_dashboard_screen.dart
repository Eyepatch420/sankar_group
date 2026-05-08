import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import '../../bloc/auth/auth_bloc.dart';
import '../../bloc/quote/quote_bloc.dart';
import '../../bloc/task/task_bloc.dart';
import '../../models/task_model.dart';
import '../../services/quote_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/quote_card.dart';
import '../../widgets/status_filter_chips.dart';
import '../../widgets/task_card.dart';
import '../../widgets/task_list_shimmer.dart';
import 'create_task_screen.dart';
import 'edit_task_screen.dart';
import 'task_detail_screen.dart';

class TaskDashboardScreen extends StatefulWidget {
  const TaskDashboardScreen({super.key});

  @override
  State<TaskDashboardScreen> createState() => _TaskDashboardScreenState();
}

class _TaskDashboardScreenState extends State<TaskDashboardScreen> {
  final _scrollController = ScrollController();
  String? _currentFilter;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTasks());
    context.read<QuoteBloc>().add(const QuoteFetchRequested());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String get _userId {
    final state = context.read<AuthBloc>().state;
    return state is AuthAuthenticated ? state.user.uid : '';
  }

  void _loadTasks() {
    context.read<TaskBloc>().add(TaskLoadRequested(
          userId: _userId,
          statusFilter: _currentFilter,
        ));
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final state = context.read<TaskBloc>().state;
      if (state.hasMore && !state.isPaginating) {
        context.read<TaskBloc>().add(TaskLoadMoreRequested(
              userId: _userId,
              statusFilter: _currentFilter,
            ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final userName = authState is AuthAuthenticated
        ? authState.user.displayName.split(' ').first
        : 'there';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, authState) {
            if (authState is AuthUnauthenticated && _userId.isNotEmpty) {
              // Clear task cache on logout
              context.read<TaskBloc>().add(TaskClearCacheRequested(userId: _userId));
              // Clear quote cache
              context.read<QuoteService>().clearCache();
            }
          },
          child: BlocConsumer<TaskBloc, TaskState>(
            listener: (context, state) {
              if (state.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: AppTheme.errorRed,
                ));
              }
            },
            builder: (context, state) {
              final tasks = state.tasks;
              final isInitialLoading = state.isInitialLoading;
              final isPaginating = state.isPaginating;
              final hasMore = state.hasMore;

              return RefreshIndicator(
                onRefresh: () async {
                  context.read<TaskBloc>().add(TaskLoadRequested(
                    userId: _userId,
                    statusFilter: _currentFilter,
                    isRefresh: true,
                  ));
                },
                color: AppTheme.primaryRed,
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // Header
                    SliverToBoxAdapter(
                      child: _buildHeader(userName, tasks),
                    ),
                    // Quote card
                    const SliverToBoxAdapter(child: QuoteCard()),
                    // Filters
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 8),
                        child: StatusFilterChips(
                          selected: _currentFilter,
                          onSelected: (filter) {
                            setState(() => _currentFilter = filter);
                            context.read<TaskBloc>().add(TaskFilterChanged(
                                  userId: _userId,
                                  statusFilter: filter,
                                ));
                          },
                        ),
                      ),
                    ),
                    // Tasks section header
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _currentFilter == null
                                ? 'All Tasks'
                                : _currentFilter!.toLowerCase().contains('progress')
                                    ? 'In Progress Tasks'
                                    : '${_currentFilter![0].toUpperCase()}${_currentFilter!.substring(1)} Tasks',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          if (!isInitialLoading)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.lightRed,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${tasks.length}${hasMore ? '+' : ''}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryRed,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Task list
                  if (isInitialLoading && tasks.isEmpty)
                    const SliverToBoxAdapter(child: TaskListShimmer())
                  else if (tasks.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        title: 'No tasks found',
                        subtitle: _currentFilter != null
                            ? 'No ${_currentFilter == 'inProgress' ? 'in progress' : _currentFilter} tasks. Try a different filter.'
                            : 'Tap + to create your first task!',
                        action: _currentFilter != null
                            ? TextButton.icon(
                                onPressed: () {
                                  setState(() => _currentFilter = null);
                                  context
                                      .read<TaskBloc>()
                                      .add(TaskFilterChanged(userId: _userId, statusFilter: null));
                                },
                                icon: const Icon(Icons.filter_alt_off),
                                label: const Text('Clear Filter'),
                              )
                            : null,
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          if (index == tasks.length) {
                            return isPaginating
                                ? const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        color: AppTheme.primaryRed,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : const SizedBox(height: 80);
                          }
                          final task = tasks[index];
                          return TaskCard(
                            key: ValueKey(task.id),
                            task: task,
                            index: index,
                            onTap: () => _openDetail(context, task),
                            onToggleStatus: () {
                              context.read<TaskBloc>().add(
                                    TaskToggleStatusRequested(task: task),
                                  );
                            },
                            onDelete: () {
                              context.read<TaskBloc>().add(TaskDeleteRequested(
                                    task: task,
                                  ));
                            },
                            onEdit: () => _openEdit(context, task),
                          );
                        },
                        childCount: tasks.length + 1,
                      ),
                    ),
                ],
              ),
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateTask(context),
        icon: const Icon(Iconsax.add),
        label: const Text(
          'New Task',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.primaryRed,
        foregroundColor: Colors.white,
        elevation: 6,
      ).animate().scale(delay: 600.ms, duration: 400.ms, curve: Curves.elasticOut),
    );
  }

  Widget _buildHeader(String userName, List<TaskModel> tasks) {
    final completed = tasks.where((t) => t.isCompleted).length;
    final total = tasks.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $userName! 👋',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    total == 0
                        ? 'No tasks yet'
                        : '$completed of $total tasks done',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: total > 0 ? completed / total : 0,
                backgroundColor: AppTheme.lightRed,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.successGreen),
                minHeight: 6,
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: -0.1, end: 0);
  }

  void _openDetail(BuildContext context, TaskModel task) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => TaskDetailScreen(task: task),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.1),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              )),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _openEdit(BuildContext context, TaskModel task) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => EditTaskScreen(task: task),
        transitionsBuilder: (_, animation, __, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  void _openCreateTask(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => const CreateTaskScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }
}

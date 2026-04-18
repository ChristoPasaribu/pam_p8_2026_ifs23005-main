// lib/features/todos/todos_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/top_app_bar_widget.dart';

class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key});

  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ✅ FIX 1: ganti loadHomeData → fetchTodos
  void _loadData() {
    final token = context.read<AuthProvider>().authToken;
    if (token != null) {
      context.read<TodoProvider>().fetchTodos(authToken: token);
    }
  }

  void _onScroll() {
    final maxExtent = _scrollController.position.maxScrollExtent;
    final current   = _scrollController.position.pixels;

    // Trigger load more 200px sebelum ujung
    if (current >= maxExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final provider = context.read<TodoProvider>();
    final token    = context.read<AuthProvider>().authToken;

    // ✅ FIX 2: gunakan provider.isFetchingMore, hapus local _isFetchingMore
    if (provider.isFetchingMore ||
        provider.status == TodoStatus.loading ||
        token == null) return;

    await provider.loadNextPage(authToken: token);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final token    = context.read<AuthProvider>().authToken ?? '';

    return Scaffold(
      appBar: TopAppBarWidget(
        title: 'Todo Saya',
        withSearch: true,
        searchHint: 'Cari todo...',
        onSearchChanged: (query) {
          // ✅ FIX 3: search otomatis reset ke page 1 via updateSearchQuery
          context.read<TodoProvider>().updateSearchQuery(query, authToken: token);
        },
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list_rounded),
            tooltip: 'Filter Status',
            onSelected: (value) {
              // ✅ FIX 4: filter otomatis reset ke page 1 via updateFilterStatus
              context.read<TodoProvider>().updateFilterStatus(value, authToken: token);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'all',
                child: _buildFilterItem('Semua', provider.filterStatus == 'all'),
              ),
              PopupMenuItem(
                value: 'completed',
                child: _buildFilterItem('Selesai', provider.filterStatus == 'completed'),
              ),
              PopupMenuItem(
                value: 'pending',
                child: _buildFilterItem('Belum Selesai', provider.filterStatus == 'pending'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context
            .push(RouteConstants.todosAdd)
            .then((_) => _loadData()),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadData(),
        child: _buildBody(provider, token),
      ),
    );
  }

  Widget _buildFilterItem(String title, bool isSelected) {
    return Row(
      children: [
        if (isSelected) ...[
          const Icon(Icons.check, size: 18, color: Colors.blue),
          const SizedBox(width: 8),
        ],
        // ✅ FIX 5: padding kiri agar item tanpa check tetap rata
        if (!isSelected) const SizedBox(width: 26),
        Text(
          title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(TodoProvider provider, String token) {
    // Tampilkan error hanya jika list kosong (bukan saat load more)
    if (provider.status == TodoStatus.error && provider.todos.isEmpty) {
      return AppErrorWidget(
        message: provider.errorMessage,
        onRetry: _loadData,
      );
    }

    // Loading awal (belum ada data sama sekali)
    if (provider.status == TodoStatus.loading && provider.todos.isEmpty) {
      return const LoadingWidget(message: 'Memuat todo...');
    }

    // Empty state
    if (provider.todos.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          Center(
            child: Column(
              children: [
                Icon(Icons.inbox_outlined,
                    size: 64, color: Theme.of(context).colorScheme.outline),
                const SizedBox(height: 16),
                const Text(
                  'Tidak ada todo ditemukan.\nCoba ubah filter atau tambah baru.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      physics: const AlwaysScrollableScrollPhysics(),
      // ✅ FIX 6: +1 untuk footer (loading spinner atau end-of-list marker)
      itemCount: provider.todos.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        // Footer item
        if (i == provider.todos.length) {
          if (provider.isFetchingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          // ✅ FIX 7: tampilkan pesan "semua data termuat" jika sudah habis
          if (provider.todos.isNotEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Semua data sudah termuat',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            );
          }
          return const SizedBox(height: 20);
        }

        final todo = provider.todos[i];
        return _TodoCard(
          todo: todo,
          onTap: () => context
              .push(RouteConstants.todosDetail(todo.id))
              .then((_) => _loadData()),
          onToggle: () async {
            final success = await provider.editTodo(
              authToken:   token,
              todoId:      todo.id,
              title:       todo.title,
              description: todo.description,
              isDone:      !todo.isDone,
            );
            if (!success && mounted) {
              showAppSnackBar(
                context,
                message: provider.errorMessage,
                type: SnackBarType.error,
              );
            }
          },
        );
      },
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard({
    required this.todo,
    required this.onTap,
    required this.onToggle,
  });

  final dynamic todo;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: IconButton(
          onPressed: onToggle,
          icon: Icon(
            todo.isDone
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: todo.isDone ? Colors.green : colorScheme.outline,
            size: 28,
          ),
        ),
        title: Text(
          todo.title,
          style: TextStyle(
            decoration:
            todo.isDone ? TextDecoration.lineThrough : null,
            fontWeight: FontWeight.w600,
            color: todo.isDone
                ? colorScheme.outline
                : colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          todo.description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: todo.isDone
                ? colorScheme.outline
                : colorScheme.onSurfaceVariant,
          ),
        ),
        trailing:
        const Icon(Icons.arrow_forward_ios_rounded, size: 14),
      ),
    );
  }
}
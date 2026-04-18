// lib/providers/todo_provider.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../data/models/api_response_model.dart';
import '../data/models/todo_model.dart';
import '../data/models/todo_stats_model.dart';
import '../data/models/todo_page_model.dart';
import '../data/services/todo_repository.dart';

enum TodoStatus { initial, loading, success, error }

class TodoProvider extends ChangeNotifier {
  TodoProvider({TodoRepository? repository})
      : _repository = repository ?? TodoRepository();

  final TodoRepository _repository;

  // ── State ────────────────────────────────────
  TodoStatus _status = TodoStatus.initial;
  List<TodoModel> _todos = [];
  TodoStatsModel? _stats;
  TodoModel? _selectedTodo;
  String _errorMessage = '';
  String _searchQuery = '';
  String _filterStatus = 'all'; // 'all', 'completed', 'pending'
  int _currentPage = 1;
  static const int _perPage = 10;
  int _totalData = 0;
  bool _isFetchingMore = false;

  // Untuk menangani race condition pada async calls
  int _currentFetchId = 0;

  // ── Getters ──────────────────────────────────
  TodoStatus get status       => _status;
  TodoStatsModel? get stats   => _stats;
  TodoModel? get selectedTodo => _selectedTodo;
  String get errorMessage     => _errorMessage;
  int get currentPage         => _currentPage;
  String get filterStatus     => _filterStatus;
  bool get isFetchingMore     => _isFetchingMore;

  List<TodoModel> get todos => List.unmodifiable(_todos);

  int get totalTodos   => _stats?.total ?? 0;
  int get doneTodos    => _stats?.completed ?? 0;
  int get pendingTodos => _stats?.pending ?? 0;

  Future<void> loadTodos({required String authToken}) => fetchTodos(authToken: authToken);
  Future<void> loadHomeData({required String authToken}) => fetchTodos(authToken: authToken);

  // ── Fetch Todos (Main Logic) ──────────────────
  Future<void> fetchTodos({
    required String authToken,
    bool isRefresh = true,
  }) async {
    final fetchId = ++_currentFetchId;

    if (isRefresh) {
      _currentPage = 1;
      _setStatus(TodoStatus.loading);
    } else {
      if (_todos.length >= _totalData) return;
      _isFetchingMore = true;
      notifyListeners();
    }

    try {
      debugPrint('FETCHING: status=$_filterStatus, page=$_currentPage (ID: $fetchId)');
      
      final results = await Future.wait([
        _repository.getTodos(
          authToken: authToken,
          search: _searchQuery,
          status: _filterStatus,
          page: _currentPage,
          perPage: _perPage,
        ),
        _repository.getTodoStats(authToken: authToken),
      ]);

      // Jika ada fetch baru yang dimulai, abaikan hasil fetch ini
      if (fetchId != _currentFetchId) {
        debugPrint('DISCARDING stale fetch result (ID: $fetchId)');
        return;
      }

      final todosResult = results[0] as ApiResponse<TodoPageModel>;
      final statsResult = results[1] as ApiResponse<TodoStatsModel>;

      if (todosResult.success && todosResult.data != null) {
        _totalData = todosResult.data!.total;

        if (isRefresh) {
          _todos = todosResult.data!.todos;
        } else {
          _todos.addAll(todosResult.data!.todos);
        }

        if (statsResult.success && statsResult.data != null) {
          _stats = statsResult.data;
        }

        _setStatus(TodoStatus.success);
      } else {
        _errorMessage = todosResult.message;
        _setStatus(TodoStatus.error);
      }
    } catch (e) {
      if (fetchId != _currentFetchId) return;
      _errorMessage = 'Terjadi kesalahan: $e';
      _setStatus(TodoStatus.error);
    } finally {
      if (fetchId == _currentFetchId) {
        _isFetchingMore = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadNextPage({required String authToken}) async {
    if (_status == TodoStatus.loading || _isFetchingMore) return;
    _currentPage++;
    await fetchTodos(authToken: authToken, isRefresh: false);
  }

  void updateSearchQuery(String query, {required String authToken}) {
    _searchQuery = query;
    fetchTodos(authToken: authToken);
  }

  void updateFilterStatus(String newStatus, {required String authToken}) {
    if (_filterStatus == newStatus) return;
    _filterStatus = newStatus;
    fetchTodos(authToken: authToken);
  }

  // ... rest of the methods (addTodo, editTodo, etc.)
  Future<bool> addTodo({
    required String authToken,
    required String title,
    required String description,
  }) async {
    _setStatus(TodoStatus.loading);
    final result = await _repository.createTodo(
      authToken:   authToken,
      title:       title,
      description: description,
    );
    if (result.success) {
      await fetchTodos(authToken: authToken);
      return true;
    }
    _errorMessage = result.message;
    _setStatus(TodoStatus.error);
    return false;
  }

  Future<bool> editTodo({
    required String authToken,
    required String todoId,
    required String title,
    required String description,
    required bool isDone,
  }) async {
    _setStatus(TodoStatus.loading);
    final result = await _repository.updateTodo(
      authToken:   authToken,
      todoId:      todoId,
      title:       title,
      description: description,
      isDone:      isDone,
    );
    if (result.success) {
      await fetchTodos(authToken: authToken);
      return true;
    }
    _errorMessage = result.message;
    _setStatus(TodoStatus.error);
    return false;
  }

  Future<bool> removeTodo({
    required String authToken,
    required String todoId,
  }) async {
    _setStatus(TodoStatus.loading);
    final result = await _repository.deleteTodo(
        authToken: authToken, todoId: todoId);
    if (result.success) {
      await fetchTodos(authToken: authToken);
      return true;
    }
    _errorMessage = result.message;
    _setStatus(TodoStatus.error);
    return false;
  }

  Future<bool> updateCover({
    required String authToken,
    required String todoId,
    File? imageFile,
    Uint8List? imageBytes,
    String imageFilename = 'cover.jpg',
  }) async {
    _setStatus(TodoStatus.loading);
    final result = await _repository.updateTodoCover(
      authToken:     authToken,
      todoId:        todoId,
      imageFile:     imageFile,
      imageBytes:    imageBytes,
      imageFilename: imageFilename,
    );
    if (result.success) {
      await fetchTodos(authToken: authToken);
      return true;
    }
    _errorMessage = result.message;
    _setStatus(TodoStatus.error);
    return false;
  }

  void loadTodoById({required String authToken, required String todoId}) async {
    _setStatus(TodoStatus.loading);
    final result = await _repository.getTodoById(authToken: authToken, todoId: todoId);
    if (result.success) {
      _selectedTodo = result.data;
      _setStatus(TodoStatus.success);
    } else {
      _errorMessage = result.message;
      _setStatus(TodoStatus.error);
    }
  }

  void clearSelectedTodo() {
    _selectedTodo = null;
    notifyListeners();
  }

  void _setStatus(TodoStatus status) {
    _status = status;
    notifyListeners();
  }
}

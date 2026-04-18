// lib/data/services/todo_service.dart

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:http/http.dart' as http;
import '../models/api_response_model.dart';
import '../models/todo_model.dart';
import '../models/todo_stats_model.dart';
import '../models/todo_page_model.dart';
import '../../core/constants/api_constants.dart';

class TodoService {
  TodoService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> _authHeader(String token) => {'Authorization': 'Bearer $token'};
  Map<String, String> _jsonAuthHeader(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  // ─────────────────────────────────────────────
  // GET /todos/stats
  // ─────────────────────────────────────────────
  Future<ApiResponse<TodoStatsModel>> getTodoStats({
    required String authToken,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todoStats}');
    final response = await _client.get(uri, headers: _authHeader(authToken));
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    return ApiResponse<TodoStatsModel>.fromJson(
      body, (data) => TodoStatsModel.fromJson(data as Map<String, dynamic>),
    );
  }

  // ─────────────────────────────────────────────
  // GET /todos?search=&status=&page=&perPage=
  // ─────────────────────────────────────────────
  Future<ApiResponse<TodoPageModel>> getTodos({
    required String authToken,
    String search = '',
    String status = '',
    int page = 1,
    int perPage = 10,
  }) async {
    final queryParams = {
      if (search.isNotEmpty) 'search': search,
      if (status.isNotEmpty && status != 'all') 'status': status,
      'page': page.toString(),
      'perPage': perPage.toString(),
    };

    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todos}')
        .replace(queryParameters: queryParams);
    
    debugPrint('API CALL: ${uri.toString()}');

    final response = await _client.get(uri, headers: _authHeader(authToken));
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    return ApiResponse<TodoPageModel>.fromJson(
      body, (data) => TodoPageModel.fromJson(data as Map<String, dynamic>),
    );
  }

  // ─────────────────────────────────────────────
  // POST /todos
  // ─────────────────────────────────────────────
  Future<ApiResponse<String>> createTodo({
    required String authToken,
    required String title,
    required String description,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todos}');
    final response = await _client.post(
      uri,
      headers: _jsonAuthHeader(authToken),
      body: jsonEncode({'title': title, 'description': description}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<String>.fromJson(
      body, (data) => (data as Map<String, dynamic>)['todoId'] as String,
    );
  }

  // ─────────────────────────────────────────────
  // GET /todos/:id
  // ─────────────────────────────────────────────
  Future<ApiResponse<TodoModel>> getTodoById({
    required String authToken,
    required String todoId,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todoById(todoId)}');
    final response = await _client.get(uri, headers: _authHeader(authToken));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    
    return ApiResponse<TodoModel>.fromJson(
      body, (data) {
        final todoData = (data as Map<String, dynamic>)['todo'] as Map<String, dynamic>;
        return TodoModel.fromJson(todoData);
      },
    );
  }

  // ─────────────────────────────────────────────
  // PUT /todos/:id
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> updateTodo({
    required String authToken,
    required String todoId,
    required String title,
    required String description,
    required bool isDone,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todoById(todoId)}');
    final response = await _client.put(
      uri,
      headers: _jsonAuthHeader(authToken),
      body: jsonEncode({'title': title, 'description': description, 'isDone': isDone}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<void>.fromJson(body, (_) {});
  }

  // ─────────────────────────────────────────────
  // PUT /todos/:id/cover
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> updateTodoCover({
    required String authToken,
    required String todoId,
    File? imageFile,
    Uint8List? imageBytes,
    String imageFilename = 'cover.jpg',
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todoCover(todoId)}');

    final request = http.MultipartRequest('PUT', uri)
      ..headers['Authorization'] = 'Bearer $authToken';

    if (kIsWeb && imageBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'file', imageBytes, filename: imageFilename,
      ));
    } else if (imageFile != null) {
      request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));
    }

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final body = jsonDecode(response.body) as Map<String, dynamic>;

    return ApiResponse<void>.fromJson(body, (_) {});
  }

  // ─────────────────────────────────────────────
  // DELETE /todos/:id
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> deleteTodo({
    required String authToken,
    required String todoId,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.todoById(todoId)}');
    final response = await _client.delete(uri, headers: _authHeader(authToken));
    
    if (response.body.isEmpty) {
      return const ApiResponse(status: 'success', message: 'Berhasil.');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<void>.fromJson(body, (_) {});
  }

  void dispose() => _client.close();
}

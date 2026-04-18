// lib/data/models/todo_page_model.dart

import 'todo_model.dart';

class TodoPageModel {
  final List<TodoModel> todos;
  final int total;
  final int page;
  final int perPage;

  TodoPageModel({
    required this.todos,
    required this.total,
    required this.page,
    required this.perPage,
  });

  factory TodoPageModel.fromJson(Map<String, dynamic> json) {
    return TodoPageModel(
      todos: (json['todos'] as List<dynamic>)
          .map((e) => TodoModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      total:   json['total']   as int? ?? 0,
      page:    json['page']    as int? ?? 1,
      perPage: json['perPage'] as int? ?? 10,
    );
  }
}

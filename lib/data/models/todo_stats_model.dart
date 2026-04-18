// lib/data/models/todo_stats_model.dart

class TodoStatsModel {
  final int total;
  final int completed;
  final int pending;
  final double percentage;

  TodoStatsModel({
    required this.total,
    required this.completed,
    required this.pending,
    required this.percentage,
  });

  factory TodoStatsModel.fromJson(Map<String, dynamic> json) {
    return TodoStatsModel(
      total:      json['total']      as int? ?? 0,
      completed:  json['completed']  as int? ?? 0,
      pending:    json['pending']    as int? ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

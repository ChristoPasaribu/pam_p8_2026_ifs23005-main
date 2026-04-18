// lib/data/models/api_response_model.dart

import 'package:flutter/foundation.dart';

class ApiResponse<T> {
  final String status;
  final String message;
  final T? data;

  const ApiResponse({
    String? status,
    bool? success,
    required this.message,
    this.data,
  }) : status = status ?? (success == true ? 'success' : 'error');

  bool get success => status == 'success';

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) {
    final status = json['status'] as String? ?? 'error';
    final message = json['message'] as String? ?? '';
    final rawData = json['data'];

    T? parsedData;
    // Hanya mencoba parsing jika statusnya success dan data tidak kosong
    if (status == 'success' && rawData != null) {
      try {
        parsedData = fromJsonT(rawData);
      } catch (e) {
        debugPrint('Error parsing data: $e');
        // Jika gagal parsing (misal data berupa string "" padahal butuh Map), biarkan null
      }
    }

    return ApiResponse<T>(
      status: status,
      message: message,
      data: parsedData,
    );
  }
}

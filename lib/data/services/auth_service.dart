// lib/data/services/auth_service.dart

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/api_response_model.dart';
import '../models/user_model.dart';
import '../../core/constants/api_constants.dart';

class AuthService {
  AuthService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  // ─────────────────────────────────────────────
  // POST /auth/register
  // ─────────────────────────────────────────────
  Future<ApiResponse<String>> register({
    required String name,
    required String username,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.authRegister}');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'username': username, 'password': password}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<String>.fromJson(
      body, (data) => (data as Map<String, dynamic>)['userId'] as String,
    );
  }

  // ─────────────────────────────────────────────
  // POST /auth/login
  // ─────────────────────────────────────────────
  Future<ApiResponse<Map<String, String>>> login({
    required String username,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.authLogin}');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<Map<String, String>>.fromJson(
      body, (data) {
        final d = data as Map<String, dynamic>;
        return {
          'authToken':    d['authToken']    as String,
          'refreshToken': d['refreshToken'] as String,
        };
      },
    );
  }

  // ─────────────────────────────────────────────
  // POST /auth/logout
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> logout({required String authToken}) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.authLogout}');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'authToken': authToken}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<void>.fromJson(body, (_) {});
  }

  // ─────────────────────────────────────────────
  // POST /auth/refresh-token
  // ─────────────────────────────────────────────
  Future<ApiResponse<Map<String, String>>> refreshToken({
    required String authToken,
    required String refreshToken,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.authRefresh}');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'authToken': authToken, 'refreshToken': refreshToken}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<Map<String, String>>.fromJson(
      body, (data) {
        final d = data as Map<String, dynamic>;
        return {
          'authToken':    d['authToken']    as String,
          'refreshToken': d['refreshToken'] as String,
        };
      },
    );
  }

  // ─────────────────────────────────────────────
  // GET /users/me
  // ─────────────────────────────────────────────
  Future<ApiResponse<UserModel>> getMe({required String authToken}) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.usersMe}');
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer $authToken'},
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<UserModel>.fromJson(
      body, (data) {
        final userData = (data as Map<String, dynamic>)['user'] as Map<String, dynamic>;
        return UserModel.fromJson(userData);
      },
    );
  }

  // ─────────────────────────────────────────────
  // PUT /users/me
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> updateMe({
    required String authToken,
    required String name,
    required String username,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.usersMe}');
    final response = await _client.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      },
      body: jsonEncode({'name': name, 'username': username}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<void>.fromJson(body, (_) {});
  }

  // ─────────────────────────────────────────────
  // PUT /users/me/password
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> updatePassword({
    required String authToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.usersMePassword}');
    final response = await _client.put(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      },
      body: jsonEncode({'password': currentPassword, 'newPassword': newPassword}),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return ApiResponse<void>.fromJson(body, (_) {});
  }

  // ─────────────────────────────────────────────
  // PUT /users/me/photo
  // ─────────────────────────────────────────────
  Future<ApiResponse<void>> updatePhoto({
    required String authToken,
    File? imageFile,
    Uint8List? imageBytes,
    String imageFilename = 'photo.jpg',
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.usersMePhoto}');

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

  void dispose() => _client.close();
}

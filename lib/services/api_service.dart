import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiService {
  ApiService({
    http.Client? client,
    FlutterSecureStorage? storage,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _storage = storage ?? const FlutterSecureStorage(),
       baseUrl = (baseUrl ?? defaultBaseUrl).replaceAll(RegExp(r'/+$'), '');

  static const String defaultBaseUrl = 'http://192.168.1.8:8000/api/v1';
  static const String _accessKey = 'bookverse_access_token';
  static const String _refreshKey = 'bookverse_refresh_token';

  final http.Client _client;
  final FlutterSecureStorage _storage;
  final String baseUrl;

  // ==========================================
  // Registration
  // ==========================================

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: _headers,
      body: jsonEncode({
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      }),
    );

    final data = _decodeResponse(response);
    await _saveTokens(data['tokens']);

    if (data['user'] is! Map) {
      throw const FormatException(
        'Invalid user data in registration response.',
      );
    }

    return Map<String, dynamic>.from(data['user'] as Map);
  }

  // ==========================================
  // Login
  // ==========================================

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: _headers,
      body: jsonEncode({
        'email': email.trim().toLowerCase(),
        'password': password,
      }),
    );

    final data = _decodeResponse(response);
    await _saveTokens(data['tokens']);

    if (data['user'] is! Map) {
      throw const FormatException('Invalid user data in login response.');
    }

    return Map<String, dynamic>.from(data['user'] as Map);
  }

  // ==========================================
  // Current user / JWT verification
  // ==========================================

  Future<Map<String, dynamic>> getCurrentUser() async {
    var accessToken = await _storage.read(key: _accessKey);

    if (accessToken == null || accessToken.isEmpty) {
      throw const ApiException('Please log in to continue.', 401);
    }

    var response = await _client.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: {..._headers, 'Authorization': 'Bearer $accessToken'},
    );

    // Automatically refresh expired access token.
    if (response.statusCode == 401) {
      try {
        await refreshToken();
      } catch (_) {
        await clearTokens();
        rethrow;
      }

      accessToken = await _storage.read(key: _accessKey);

      if (accessToken == null || accessToken.isEmpty) {
        await clearTokens();
        throw const ApiException('Session expired. Please log in again.', 401);
      }

      response = await _client.get(
        Uri.parse('$baseUrl/auth/me'),
        headers: {..._headers, 'Authorization': 'Bearer $accessToken'},
      );
    }

    return _decodeResponse(response);
  }

  // ==========================================
  // Refresh token
  // ==========================================

  Future<void> refreshToken() async {
    final refreshToken = await _storage.read(key: _refreshKey);

    if (refreshToken == null || refreshToken.isEmpty) {
      throw const ApiException(
        'No refresh token found. Please log in again.',
        401,
      );
    }

    final response = await _client.post(
      Uri.parse('$baseUrl/auth/refresh'),
      headers: _headers,
      body: jsonEncode({'refresh_token': refreshToken}),
    );

    final data = _decodeResponse(response);
    await _saveTokens(data);
  }

  // ==========================================
  // Logout
  // ==========================================

  Future<void> logout() async {
    final refreshToken = await _storage.read(key: _refreshKey);

    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        final response = await _client.post(
          Uri.parse('$baseUrl/auth/logout'),
          headers: _headers,
          body: jsonEncode({'refresh_token': refreshToken}),
        );

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw ApiException('Server logout failed.', response.statusCode);
        }
      }
    } finally {
      await clearTokens();
    }
  }

  // ==========================================
  // Secure token storage
  // ==========================================

  Future<void> _saveTokens(dynamic value) async {
    if (value is! Map) {
      throw const FormatException('Invalid authentication response.');
    }

    final tokens = Map<String, dynamic>.from(value);

    final access = tokens['access_token'];
    final refresh = tokens['refresh_token'];

    if (access is! String ||
        refresh is! String ||
        access.isEmpty ||
        refresh.isEmpty) {
      throw const FormatException('Authentication tokens are missing.');
    }

    await _storage.write(key: _accessKey, value: access);

    await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<bool> hasSession() async {
    final token = await _storage.read(key: _refreshKey);

    return token != null && token.isNotEmpty;
  }

  Future<void> clearTokens() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  // ==========================================
  // HTTP helpers
  // ==========================================

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Map<String, dynamic> _decodeResponse(http.Response response) {
    dynamic decoded;

    if (response.bodyBytes.isNotEmpty) {
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        throw ApiException(
          'The server returned an invalid response.',
          response.statusCode,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(decoded, response.statusCode),
        response.statusCode,
      );
    }

    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }

    return {};
  }

  String _errorMessage(dynamic data, int statusCode) {
    if (data is Map) {
      final error = data['error'];

      final detail =
          data['detail'] ??
          data['message'] ??
          (error is Map ? error['message'] : null);
      if (detail is String && detail.isNotEmpty) {
        return detail;
      }

      if (detail is List && detail.isNotEmpty) {
        return detail
            .map((item) {
              if (item is Map) {
                return item['msg']?.toString() ?? item.toString();
              }

              return item.toString();
            })
            .join('\n');
      }
    }

    return 'Request failed. HTTP $statusCode';
  }
  // ==========================================
  // Catalogue - Categories
  // ==========================================

  Future<List<Map<String, dynamic>>> getCategories() async {
    final data = await _getJson('/categories');

    if (data is! List) {
      throw const FormatException('Invalid categories response.');
    }

    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  // ==========================================
  // Catalogue - Books
  // ==========================================

  Future<List<Map<String, dynamic>>> getBooks() async {
    const pageSize = 100;
    var offset = 0;

    final List<Map<String, dynamic>> allBooks = [];

    while (true) {
      final data = await _getJson('/books?limit=$pageSize&offset=$offset');

      if (data is! List) {
        throw const FormatException('Invalid books response.');
      }

      final page = data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      allBooks.addAll(page);

      debugPrint(
        'BookVerse API: Received ${page.length} books; '
        'total ${allBooks.length}.',
      );

      if (page.length < pageSize) {
        break;
      }

      offset += page.length;
    }

    return allBooks;
  }

  // ==========================================
  // Catalogue - Single Book
  // ==========================================

  Future<Map<String, dynamic>> getBookById(String bookId) async {
    final data = await _getJson('/books/${Uri.encodeComponent(bookId)}');

    if (data is! Map) {
      throw const FormatException('Invalid book response.');
    }

    return Map<String, dynamic>.from(data);
  }

  // ==========================================
  // Reading - Book Editions
  // ==========================================

  Future<List<Map<String, dynamic>>> getBookEditions(String bookId) async {
    final data = await _getJson(
      '/books/${Uri.encodeComponent(bookId)}/editions',
    );

    if (data is! List) {
      throw const FormatException('Invalid editions response.');
    }

    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  // ==========================================
  // Reading - Chapters
  // ==========================================

  Future<List<Map<String, dynamic>>> getChapters(int editionId) async {
    final data = await _getJson('/editions/$editionId/chapters');

    if (data is! List) {
      throw const FormatException('Invalid chapters response.');
    }

    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  // ==========================================
  // Reading - Chapter Content
  // ==========================================

  Future<Map<String, dynamic>> getChapter({
    required int editionId,
    required int chapterNumber,
  }) async {
    final data = await _getJson('/editions/$editionId/chapters/$chapterNumber');

    if (data is! Map) {
      throw const FormatException('Invalid chapter response.');
    }

    return Map<String, dynamic>.from(data);
  }

  // ==========================================
  // GET JSON Helper
  // ==========================================

  Future<dynamic> _getJson(String path) async {
    final response = await _client
        .get(Uri.parse('$baseUrl$path'), headers: _headers)
        .timeout(const Duration(seconds: 30));

    dynamic data;

    if (response.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        throw ApiException(
          'The server returned an invalid response.',
          response.statusCode,
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _errorMessage(data, response.statusCode),
        response.statusCode,
      );
    }

    return data;
  }
  // ==========================================
  // Dispose
  // ==========================================

  void dispose() {
    _client.close();
  }
}

// ==========================================
// API Exception
// ==========================================

class ApiException implements Exception {
  const ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}

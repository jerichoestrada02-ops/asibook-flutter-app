import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api.dart';
import 'auth_service.dart';

class BooksService {
  final _auth = AuthService();

  Future<List<Map<String, dynamic>>> fetchBooks({String search = ""}) async {
    final base = ApiConfig.baseUrl;
    final uri = Uri.parse("$base/api/books").replace(
      queryParameters: {
        if (search.trim().isNotEmpty) "search": search.trim(),
      },
    );

    final token = await _auth.getToken(); // may be null (API currently unprotected)

    final res = await http.get(
      uri,
      headers: {
        "Content-Type": "application/json",
        if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
      },
    );

    final decoded = jsonDecode(res.body.isEmpty ? "{}" : res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded["books"] is List) {
        return (decoded["books"] as List).cast<Map<String, dynamic>>();
      }
      return [];
    }

    final msg = (decoded is Map && decoded["message"] != null)
        ? decoded["message"].toString()
        : "Fetch failed (${res.statusCode})";
    throw Exception(msg);
  }

  Future<Map<String, dynamic>> createBook({
    required String title,
    required String author,
    required String category,
    required int copies,
    required int available,
    String description = "",
  }) async {
    final base = ApiConfig.baseUrl;
    final uri = Uri.parse("$base/api/books");

    final token = await _auth.getToken();

    final res = await http.post(
      uri,
      headers: {
        "Content-Type": "application/json",
        if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "title": title,
        "author": author,
        "category": category,
        "copies": copies,
        "available": available,
        "description": description,
      }),
    );

    final decoded = jsonDecode(res.body.isEmpty ? "{}" : res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded["book"] is Map) {
        return (decoded["book"] as Map).cast<String, dynamic>();
      }
      return {};
    }

    final msg = (decoded is Map && decoded["message"] != null)
        ? decoded["message"].toString()
        : "Create failed (${res.statusCode})";
    throw Exception(msg);
  }

  Future<Map<String, dynamic>> updateBook({
    required String id,
    required String title,
    required String author,
    required String category,
    required int copies,
    required int available,
    int? year, // not stored in backend, ignored if you want
    String description = "",
  }) async {
    final base = ApiConfig.baseUrl;
    final uri = Uri.parse("$base/api/books/$id");

    final token = await _auth.getToken();

    final res = await http.put(
      uri,
      headers: {
        "Content-Type": "application/json",
        if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "title": title,
        "author": author,
        "category": category,
        "copies": copies,
        "available": available,
        "description": description,
      }),
    );

    final decoded = jsonDecode(res.body.isEmpty ? "{}" : res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded["book"] is Map) {
        return (decoded["book"] as Map).cast<String, dynamic>();
      }
      return {};
    }

    final msg = (decoded is Map && decoded["message"] != null)
        ? decoded["message"].toString()
        : "Update failed (${res.statusCode})";
    throw Exception(msg);
  }

  Future<void> deleteBook({required String id}) async {
    final base = ApiConfig.baseUrl;
    final uri = Uri.parse("$base/api/books/$id");

    final token = await _auth.getToken();

    final res = await http.delete(
      uri,
      headers: {
        "Content-Type": "application/json",
        if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
      },
    );

    if (res.statusCode >= 200 && res.statusCode < 300) return;

    Map<String, dynamic> decoded = {};
    try {
      decoded = (res.body.isEmpty ? {} : jsonDecode(res.body)) as Map<String, dynamic>;
    } catch (_) {}

    final msg = (decoded["message"] ?? "Delete failed (${res.statusCode})").toString();
    throw Exception(msg);
  }
}

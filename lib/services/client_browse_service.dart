import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api.dart';
import 'auth_service.dart';

class ClientBrowseService {
  final _auth = AuthService();

  static const String _path = "/api/admin/users";

  Future<List<Map<String, dynamic>>> fetchItems({
    String search = "",
  }) async {
    final token = await _auth.getToken();
    if (token == null || token.isEmpty) {
      throw Exception("Not logged in (missing token).");
    }

    final base = ApiConfig.baseUrl;
    final uri = Uri.parse("$base$_path").replace(
      queryParameters: {
        if (search.trim().isNotEmpty) "search": search.trim(),
      },
    );

    final res = await http.get(
      uri,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    print("STATUS: ${res.statusCode}");
    final previewLen = res.body.length.clamp(0, 200);
    print("BODY (first 200 chars): ${res.body.substring(0, previewLen)}");

    final body = res.body.isEmpty ? "{}" : res.body;
    final decoded = jsonDecode(body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      // ✅ API returns: { ok: true, users: [...] }
      if (decoded is Map<String, dynamic>) {
        final list = decoded["users"] ?? decoded["items"] ?? decoded["data"];
        if (list is List) return list.cast<Map<String, dynamic>>();
      }

      // Some APIs return raw list: [ ... ]
      if (decoded is List) {
        return decoded.cast<Map<String, dynamic>>();
      }

      return [];
    }

    final msg = (decoded is Map && decoded["message"] != null)
        ? decoded["message"].toString()
        : "Fetch failed (${res.statusCode})";
    throw Exception(msg);
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_runtime.dart';

class UsersService {
  static const _kToken = "asibook_token";

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kToken);
  }

  Future<Map<String, String>> _headers() async {
    final t = await _token();
    final h = <String, String>{
      "Content-Type": "application/json",
      "Accept": "application/json",
    };
    if (t != null && t.isNotEmpty) {
      h["Authorization"] = "Bearer $t";
    }
    return h;
  }

  String _extractMessage(String body) {
    if (body.trim().isEmpty) return "";
    // If backend returns HTML on 404, keep it short:
    if (body.trimLeft().startsWith("<!DOCTYPE") || body.trimLeft().startsWith("<html")) {
      return "Server returned an HTML error page. Check API route/method.";
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded["message"] != null) {
        return decoded["message"].toString();
      }
    } catch (_) {}
    return body.length > 300 ? "${body.substring(0, 300)}..." : body;
  }

  // ✅ GET /api/admin/users?search=...
  Future<List<Map<String, dynamic>>> fetchUsers({String search = ""}) async {
    final base = await ApiRuntime.baseUrl();
    final uri = Uri.parse("$base/api/admin/users").replace(queryParameters: {
      if (search.trim().isNotEmpty) "search": search.trim(),
    });

    final res = await http.get(uri, headers: await _headers());

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = _extractMessage(res.body);
      throw Exception("Fetch users failed (${res.statusCode})${msg.isNotEmpty ? ": $msg" : ""}");
    }

    final data = jsonDecode(res.body.isEmpty ? "{}" : res.body);

    // Your backend returns: { ok: true, users: [...] }
    if (data is Map && data["users"] is List) {
      return (data["users"] as List).cast<Map<String, dynamic>>();
    }

    // Support fallback formats just in case
    if (data is List) return data.cast<Map<String, dynamic>>();

    throw Exception("Unexpected users response format");
  }

  // ✅ POST /api/admin/users  (backend requires name,email,role,password)
  Future<void> createUser({
    required String name,
    required String email,
    required String role,
    required String password,
  }) async {
    final base = await ApiRuntime.baseUrl();
    final uri = Uri.parse("$base/api/admin/users");

    final p = password.trim();
    if (p.isEmpty) {
      throw Exception("Password is required.");
    }

    final payload = {
      "name": name.trim(),
      "email": email.trim(),
      "role": role.trim().toLowerCase(),
      "password": p,
    };

    final res = await http.post(
      uri,
      headers: await _headers(),
      body: jsonEncode(payload),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = _extractMessage(res.body);
      throw Exception("Create user failed (${res.statusCode})${msg.isNotEmpty ? ": $msg" : ""}");
    }
  }

  // ✅ PATCH /api/admin/users/:id  (IMPORTANT: PATCH not PUT)
  Future<void> updateUser({
    required String id,
    required String name,
    required String email,
    required String role,
  }) async {
    final base = await ApiRuntime.baseUrl();
    final uri = Uri.parse("$base/api/admin/users/$id");

    final payload = {
      "name": name.trim(),
      "email": email.trim(),
      "role": role.trim().toLowerCase(),
    };

    final res = await http.patch(
      uri,
      headers: await _headers(),
      body: jsonEncode(payload),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = _extractMessage(res.body);
      throw Exception("Update user failed (${res.statusCode})${msg.isNotEmpty ? ": $msg" : ""}");
    }
  }

  // ✅ DELETE /api/admin/users/:id
  Future<void> deleteUser(String id) async {
    final base = await ApiRuntime.baseUrl();
    final uri = Uri.parse("$base/api/admin/users/$id");

    final res = await http.delete(uri, headers: await _headers());

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = _extractMessage(res.body);
      throw Exception("Delete user failed (${res.statusCode})${msg.isNotEmpty ? ": $msg" : ""}");
    }
  }
}

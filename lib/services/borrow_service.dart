import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';

class BorrowService {
  static const _kToken = "asibook_token";

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    final t = (prefs.getString(_kToken) ?? "").trim();
    return t.isEmpty ? null : t;
  }

  Future<List<Map<String, dynamic>>> fetchMyRequests() async {
    final token = await _token();
    if (token == null) {
      throw Exception("Missing token. Please logout and login again.");
    }

    final base = ApiConfig.baseUrl;
    final uri = Uri.parse("$base/api/client/borrow/my-requests");

    final res = await http.get(
      uri,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    final body = res.body.isEmpty ? "[]" : res.body;

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final decoded = jsonDecode(body);
      if (decoded is List) {
        return decoded.cast<Map<String, dynamic>>();
      }
      return [];
    }

    // error message support
    String msg = "Failed (${res.statusCode})";
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded["message"] != null) {
        msg = decoded["message"].toString();
      }
    } catch (_) {}
    throw Exception(msg);
  }
}

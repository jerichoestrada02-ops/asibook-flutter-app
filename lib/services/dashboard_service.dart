import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_runtime.dart';

class DashboardService {
  static const _kToken = "asibook_token";

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kToken);
  }

  Future<Map<String, String>> _headers() async {
    final t = await _token();
    final h = <String, String>{
      "Content-Type": "application/json",
    };
    if (t != null && t.isNotEmpty) {
      h["Authorization"] = "Bearer $t";
    }
    return h;
  }

  Future<Map<String, dynamic>> fetchStats() async {
    final base = await ApiRuntime.baseUrl();
    final url = Uri.parse("$base/api/admin/dashboard/stats");

    final res = await http.get(url, headers: await _headers());

    // If HTML returns, show a clear error
    if ((res.headers["content-type"] ?? "").toLowerCase().contains("text/html")) {
      final preview = res.body.substring(0, res.body.length > 120 ? 120 : res.body.length);
      throw Exception("Expected JSON but got HTML. URL=$url Status=${res.statusCode} Body=$preview");
    }

    final data = jsonDecode(res.body.isEmpty ? "{}" : res.body);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return (data is Map<String, dynamic>) ? data : <String, dynamic>{};
    }

    final msg = (data is Map && data["message"] != null)
        ? data["message"].toString()
        : "Failed to load dashboard stats (${res.statusCode})";
    throw Exception(msg);
  }
}

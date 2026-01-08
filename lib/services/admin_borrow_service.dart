import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_runtime.dart';

class AdminBorrowService {
  static const _kToken = "asibook_token";

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kToken);
  }

  Future<Map<String, String>> _headers() async {
    final t = await _token();
    if (t == null) throw Exception("Not authenticated.");
    return {
      "Content-Type": "application/json",
      "Authorization": "Bearer $t",
    };
  }

  // =========================
  // GET ALL BORROW REQUESTS
  // =========================
  Future<List<Map<String, dynamic>>> fetchRequests({String status = "all"}) async {
    final base = await ApiRuntime.baseUrl();
    final uri = Uri.parse("$base/api/admin/borrow/requests")
        .replace(queryParameters: {"status": status});

    final res = await http.get(uri, headers: await _headers());

    if (res.statusCode != 200) {
      throw Exception("Failed to load borrow requests");
    }

    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  // =========================
  // APPROVE REQUEST
  // =========================
  Future<void> approve(String requestId, {String adminNote = ""}) async {
    final base = await ApiRuntime.baseUrl();
    final uri = Uri.parse(
        "$base/api/admin/borrow/requests/$requestId/approve");

    final res = await http.patch(
      uri,
      headers: await _headers(),
      body: jsonEncode({"adminNote": adminNote}),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_err(res));
    }
  }

  // =========================
  // REJECT REQUEST
  // =========================
  Future<void> reject(String requestId, {String adminNote = ""}) async {
    final base = await ApiRuntime.baseUrl();
    final uri =
        Uri.parse("$base/api/admin/borrow/requests/$requestId/reject");

    final res = await http.patch(
      uri,
      headers: await _headers(),
      body: jsonEncode({"adminNote": adminNote}),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_err(res));
    }
  }

  // =========================
  // MARK AS RETURNED
  // =========================
  Future<void> markReturned(String requestId, {String adminNote = ""}) async {
    final base = await ApiRuntime.baseUrl();
    final uri =
        Uri.parse("$base/api/admin/borrow/requests/$requestId/return");

    final res = await http.patch(
      uri,
      headers: await _headers(),
      body: jsonEncode({"adminNote": adminNote}),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_err(res));
    }
  }

  String _err(http.Response res) {
    try {
      final d = jsonDecode(res.body);
      if (d is Map && d["message"] != null) return d["message"];
    } catch (_) {}
    return "Request failed (${res.statusCode})";
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';

class AuthService {
  static const _tokenKey = "asibook_token";
  static const _roleKey = "asibook_role";
  static const _emailKey = "asibook_email";
  static const _nameKey = "asibook_name";

  // =========================
  // LOGIN
  // =========================
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse("${ApiConfig.baseUrl}/api/auth/login");

    final res = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email.trim(),
        "password": password,
      }),
    );

    Map<String, dynamic> data;
    try {
      data = (res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body))
          as Map<String, dynamic>;
    } catch (_) {
      data = <String, dynamic>{};
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final token = (data["token"] ?? "").toString();
      final role = (data["role"] ?? "").toString();
      final apiEmail = (data["email"] ?? "").toString();
      final name = (data["name"] ?? "").toString();

      if (token.isEmpty) throw Exception("Login response missing token.");
      if (role.isEmpty) throw Exception("Login response missing role.");

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_roleKey, role);
      await prefs.setString(_emailKey, apiEmail.isNotEmpty ? apiEmail : email);
      if (name.isNotEmpty) await prefs.setString(_nameKey, name);

      return {
        "token": token,
        "user": {
          "role": role,
          "email": apiEmail.isNotEmpty ? apiEmail : email,
          "name": name,
        },
        "message": (data["message"] ?? "").toString(),
      };
    }

    throw Exception(
      (data["message"] ?? "Login failed (${res.statusCode})").toString(),
    );
  }

  // =========================
  // REGISTER  ✅ (THIS FIXES YOUR ERROR)
  // =========================
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String role, // client | admin
  }) async {
    final url = Uri.parse("${ApiConfig.baseUrl}/api/auth/register");

    final res = await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "fullName": fullName.trim(),
        "email": email.trim(),
        "password": password,
        "role": role,
      }),
    );

    Map<String, dynamic> data;
    try {
      data = (res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body))
          as Map<String, dynamic>;
    } catch (_) {
      data = <String, dynamic>{};
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final token = (data["token"] ?? "").toString();
      final apiRole =
          (data["role"] ?? data["user"]?["role"] ?? role).toString();
      final apiEmail =
          (data["email"] ?? data["user"]?["email"] ?? email).toString();
      final name =
          (data["name"] ?? data["user"]?["name"] ?? fullName).toString();

      if (token.isEmpty) throw Exception("Register response missing token.");

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_roleKey, apiRole);
      await prefs.setString(_emailKey, apiEmail);
      await prefs.setString(_nameKey, name);

      return {
        "token": token,
        "user": {
          "role": apiRole,
          "email": apiEmail,
          "name": name,
        },
        "message": (data["message"] ?? "Registered successfully").toString(),
      };
    }

    throw Exception(
      (data["message"] ?? "Registration failed (${res.statusCode})").toString(),
    );
  }

  // =========================
  // HELPERS
  // =========================
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  Future<String?> getName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nameKey);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_nameKey);
  }
}

import 'package:shared_preferences/shared_preferences.dart';
import '../config/api.dart';

class ApiRuntime {
  static const _kBaseUrl = "asibook_base_url";

  static Future<String> baseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kBaseUrl);
    if (saved != null && saved.trim().isNotEmpty) return saved.trim();
    return ApiConfig.baseUrl;
  }
}

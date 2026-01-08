import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    // Chrome / Flutter Web
    if (kIsWeb) return "http://localhost:5000";

    // Android Emulator -> uses 10.0.2.2 to reach your PC localhost
    return "http://10.0.2.2:5000";
  }
}

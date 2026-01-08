import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/login_screen.dart';
import 'screens/admin_dashboard.dart';
import 'screens/client_dashboard_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "AsiBook",
      theme: ThemeData(useMaterial3: true),

      // ✅ Start with a gate that decides where to go
      home: const AuthGate(),

      // ✅ Named routes
      routes: {
        "/login": (_) => const LoginScreen(),
        "/admin": (_) => AdminDashboard(),
        "/client": (_) => const ClientDashboardScreen(),
      },

      // ✅ Fallback route
      onGenerateRoute: (settings) {
        return MaterialPageRoute(builder: (_) => const AuthGate());
      },
    );
  }
}

/// Decides initial screen based on saved token + role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<_AuthState> _loadAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("asibook_token");
    final role = prefs.getString("asibook_role")?.toLowerCase().trim();
    return _AuthState(token: token, role: role);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AuthState>(
      future: _loadAuth(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final auth = snapshot.data;

        // Not logged in
        if (auth == null || auth.token == null || auth.token!.isEmpty) {
          return const LoginScreen();
        }

        // Logged in → go by role
        if (auth.role == "admin") {
          return AdminDashboard();
        }
        if (auth.role == "client") {
          return const ClientDashboardScreen();
        }

        // Unknown role → force re-login
        return const LoginScreen();
      },
    );
  }
}

class _AuthState {
  final String? token;
  final String? role;

  _AuthState({required this.token, required this.role});
}

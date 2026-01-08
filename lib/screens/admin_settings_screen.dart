import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AdminSettingsScreen extends StatefulWidget {
  final String globalSearchText; // unused but kept for dashboard consistency

  const AdminSettingsScreen({
    super.key,
    required this.globalSearchText,
  });

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  // ===== Theme (matches your Admin Dashboard palette) =====
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  // SharedPrefs keys (don’t conflict with your AuthService keys)
  static const _kBaseUrl = "asibook_base_url";
  static const _kRememberMe = "asibook_remember_me";
  static const _kDarkMode = "asibook_dark_mode"; // keep for future

  // If you already store token/role/email with these keys, keep them consistent:
  static const _kToken = "asibook_token";
  static const _kRole = "asibook_role";
  static const _kEmail = "asibook_email";

  final _baseUrlCtrl = TextEditingController();
  bool _rememberMe = true;
  bool _darkMode = true; // we stick to your theme
  bool _loading = true;

  String? _apiStatus;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    final baseUrl = prefs.getString(_kBaseUrl) ?? "http://localhost:5000";
    final remember = prefs.getBool(_kRememberMe) ?? true;
    final dark = prefs.getBool(_kDarkMode) ?? true;

    setState(() {
      _baseUrlCtrl.text = baseUrl;
      _rememberMe = remember;
      _darkMode = dark;
      _loading = false;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrl, _baseUrlCtrl.text.trim());
    await prefs.setBool(_kRememberMe, _rememberMe);
    await prefs.setBool(_kDarkMode, _darkMode);

    _toast("Settings saved");
  }

  Future<void> _testApi() async {
    final base = _baseUrlCtrl.text.trim();
    if (base.isEmpty) {
      _toast("Base URL is empty");
      return;
    }

    setState(() => _apiStatus = "Testing API…");

    try {
      // try common health endpoints:
      final urls = [
        Uri.parse("$base/health"),
        Uri.parse("$base/api/health"),
        Uri.parse("$base/"),
      ];

      http.Response? okRes;

      for (final u in urls) {
        try {
          final res = await http.get(u).timeout(const Duration(seconds: 5));
          if (res.statusCode >= 200 && res.statusCode < 500) {
            okRes = res;
            break;
          }
        } catch (_) {
          // continue
        }
      }

      if (okRes == null) {
        setState(() => _apiStatus = "❌ Failed to reach API. Is it running?");
        return;
      }

      final body = okRes.body;
      String preview = body;
      if (preview.length > 120) preview = "${preview.substring(0, 120)}…";

      // if JSON, prettify a bit
      try {
        final decoded = jsonDecode(body);
        preview = jsonEncode(decoded);
        if (preview.length > 120) preview = "${preview.substring(0, 120)}…";
      } catch (_) {}

      setState(() => _apiStatus = "✅ API reachable (${okRes!.statusCode}): $preview");
    } catch (e) {
      setState(() => _apiStatus = "❌ API test error: $e");
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();

    // Always clear token/role/email
    await prefs.remove(_kToken);
    await prefs.remove(_kRole);
    await prefs.remove(_kEmail);

    _toast("Logged out");

    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle(
          title: "Settings",
          subtitle: "Configure API, preferences, and account actions",
        ),
        const SizedBox(height: 12),

        // API / System Settings
        _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(icon: Icons.settings_rounded, title: "System"),
              const SizedBox(height: 10),

              _Field(
                label: "API Base URL",
                controller: _baseUrlCtrl,
                hint: "http://localhost:5000",
              ),
              Row(
                children: [
                  Expanded(
                    child: _ToggleRow(
                      title: "Remember me",
                      subtitle: "Keep admin logged in after restart",
                      value: _rememberMe,
                      onChanged: (v) => setState(() => _rememberMe = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ToggleRow(
                      title: "Dark mode",
                      subtitle: "Keep purple + black theme",
                      value: _darkMode,
                      onChanged: (v) => setState(() => _darkMode = v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _PrimaryButton(
                    label: "Save Settings",
                    icon: Icons.save_rounded,
                    onTap: _savePrefs,
                  ),
                  _PrimaryButton(
                    label: "Test API",
                    icon: Icons.wifi_tethering_rounded,
                    onTap: _testApi,
                  ),
                  _DangerButton(
                    label: "Logout",
                    icon: Icons.logout_rounded,
                    onTap: _logout,
                  ),
                ],
              ),

              if (_apiStatus != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _stroke.withOpacity(0.7)),
                    color: Colors.white.withOpacity(0.03),
                  ),
                  child: Text(
                    _apiStatus!,
                    style: TextStyle(
                      color: _muted.withOpacity(0.9),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // About
        _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              _SectionTitle(icon: Icons.info_rounded, title: "About"),
              SizedBox(height: 10),
              _AboutRow(label: "App", value: "AsiBook Admin"),
              _AboutRow(label: "Version", value: "0.1 (UI)"),
              _AboutRow(label: "Status", value: "Frontend ready, API wiring next"),
            ],
          ),
        ),
      ],
    );
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

// ================= SMALL UI PARTS =================

class _PageTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const _PageTitle({required this.title, required this.subtitle});

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: _muted.withOpacity(0.80),
                fontWeight: FontWeight.w600,
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  const _GlassCard({required this.child});

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _panel.withOpacity(0.76),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _stroke.withOpacity(0.80)),
        boxShadow: [
          BoxShadow(
            blurRadius: 35,
            offset: const Offset(0, 18),
            color: Colors.black.withOpacity(0.45),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [_p1, _p2]),
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
        )
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;

  const _Field({
    required this.label,
    required this.controller,
    this.hint,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: _muted.withOpacity(0.55)),
              filled: true,
              fillColor: _panel.withOpacity(0.65),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _stroke.withOpacity(0.8)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _stroke.withOpacity(0.8)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  static const _muted = Color(0xFFB8A7D9);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _stroke.withOpacity(0.7)),
        color: Colors.white.withOpacity(0.03),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(subtitle, style: TextStyle(color: _muted.withOpacity(0.8), fontWeight: FontWeight.w600)),
            ]),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [_p1, _p2]),
          boxShadow: [
            BoxShadow(
              blurRadius: 18,
              offset: const Offset(0, 10),
              color: _p1.withOpacity(0.28),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class _DangerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _DangerButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  static const _pink = Color(0xFFDB2777);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _pink.withOpacity(0.5)),
          color: _pink.withOpacity(0.16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final String label;
  final String value;

  const _AboutRow({required this.label, required this.value});

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(color: _muted.withOpacity(0.8), fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

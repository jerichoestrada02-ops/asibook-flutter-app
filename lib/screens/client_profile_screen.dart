// lib/screens/client_profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';

class ClientProfileScreen extends StatefulWidget {
  const ClientProfileScreen({super.key});

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
  // ===== Same palette as Admin =====
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  String _name = "—";
  String _email = "—";
  String _role = "client";

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLocalUser();
  }

  Future<void> _loadLocalUser() async {
    final prefs = await SharedPreferences.getInstance();

    // ⚠️ Must match your AuthService keys
    final name = prefs.getString("asibook_name") ?? "—";
    final email = prefs.getString("asibook_email") ?? "—";
    final role = prefs.getString("asibook_role") ?? "client";

    if (!mounted) return;
    setState(() {
      _name = name;
      _email = email;
      _role = role;
      _loading = false;
    });
  }

  Future<void> _copy(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("$label copied")),
    );
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, "/login", (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _GlassCard(
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    colors: [_p1.withOpacity(0.95), _p2.withOpacity(0.95)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                      color: _p1.withOpacity(0.25),
                    ),
                  ],
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "My Profile",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _loading ? "Loading profile..." : "Account details saved on this device",
                      style: TextStyle(
                        color: _muted.withOpacity(0.80),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: "Refresh",
                onPressed: _loadLocalUser,
                icon: Icon(Icons.refresh_rounded, color: Colors.white.withOpacity(0.85)),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        _InfoRow(
          label: "Name",
          value: _name,
          icon: Icons.badge_rounded,
          a: _p3,
          b: _p2,
          onCopy: _name == "—" ? null : () => _copy(_name, "Name"),
        ),
        const SizedBox(height: 10),
        _InfoRow(
          label: "Email",
          value: _email,
          icon: Icons.mail_rounded,
          a: _p1,
          b: _p2,
          onCopy: _email == "—" ? null : () => _copy(_email, "Email"),
        ),
        const SizedBox(height: 10),
        _InfoRow(
          label: "Role",
          value: _role,
          icon: Icons.verified_user_rounded,
          a: _pink,
          b: _p1,
          onCopy: _role.isEmpty ? null : () => _copy(_role, "Role"),
        ),

        const SizedBox(height: 14),

        _GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.settings_suggest_rounded, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    "Actions",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

          

              const SizedBox(height: 10),

              _ActionTile(
                icon: Icons.logout_rounded,
                title: "Logout",
                subtitle: "Sign out of AsiBook",
                a: _pink,
                b: _p1,
                onTap: _logout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ================= UI PARTS =================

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

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color a;
  final Color b;
  final VoidCallback? onCopy;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.a,
    required this.b,
    this.onCopy,
  });

  static const _muted = Color(0xFFB8A7D9);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _stroke.withOpacity(0.65)),
        color: Colors.white.withOpacity(0.03),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(colors: [a.withOpacity(0.9), b.withOpacity(0.9)]),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: _muted.withOpacity(0.85),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: "Copy",
              onPressed: onCopy,
              icon: Icon(Icons.copy_rounded, color: Colors.white.withOpacity(0.85)),
            ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color a;
  final Color b;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.a,
    required this.b,
    required this.onTap,
  });

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
          color: Colors.white.withOpacity(0.03),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(colors: [a.withOpacity(0.9), b.withOpacity(0.9)]),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(color: _muted.withOpacity(0.75)),
                ),
              ]),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: Colors.white.withOpacity(0.55)),
          ],
        ),
      ),
    );
  }
}

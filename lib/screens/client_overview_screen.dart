// lib/screens/client_overview_screen.dart

import 'package:flutter/material.dart';

class ClientOverviewScreen extends StatelessWidget {
  const ClientOverviewScreen({super.key});

  // Match dashboard palette
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  static const _c1 = Color(0xFF7C3AED);
  static const _c2 = Color(0xFFA855F7);
  static const _c3 = Color(0xFF4F46E5);
  static const _c4 = Color(0xFFDB2777);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        _HeaderCard(
          title: "Welcome back 👋",
          subtitle: "Here’s your overview. We’ll connect real data next.",
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _StatCard(title: "Saved", value: "0", icon: Icons.bookmark_rounded)),
            SizedBox(width: 12),
            Expanded(child: _StatCard(title: "Recent", value: "0", icon: Icons.history_rounded)),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _StatCard(title: "Status", value: "Active", icon: Icons.verified_rounded)),
            SizedBox(width: 12),
            Expanded(child: _StatCard(title: "Role", value: "Client", icon: Icons.person_rounded)),
          ],
        ),
        SizedBox(height: 18),
        _SectionTitle("Quick Actions"),
        SizedBox(height: 8),
        _ActionTile(
          icon: Icons.explore_rounded,
          title: "Browse",
          subtitle: "Explore available items",
        ),
        _ActionTile(
          icon: Icons.bookmark_rounded,
          title: "Saved",
          subtitle: "View your saved list",
        ),
        _ActionTile(
          icon: Icons.history_rounded,
          title: "Activity",
          subtitle: "See your recent actions",
        ),
      ],
    );
  }
}

/* ---------- THEMED / GLASS UI ---------- */

class _HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const _HeaderCard({required this.title, required this.subtitle});

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  static const _c1 = Color(0xFF7C3AED);
  static const _c2 = Color(0xFFA855F7);
  static const _c3 = Color(0xFF4F46E5);
  static const _c4 = Color(0xFFDB2777);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _panel.withOpacity(0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _stroke.withOpacity(0.85)),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(colors: [_c1, _c3, _c4]),
              boxShadow: [
                BoxShadow(
                  blurRadius: 20,
                  offset: const Offset(0, 12),
                  color: _c2.withOpacity(0.28),
                ),
              ],
            ),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.white.withOpacity(0.75), height: 1.25),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel.withOpacity(0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _stroke.withOpacity(0.75)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: Colors.white.withOpacity(0.06),
              border: Border.all(color: Colors.white.withOpacity(0.10)),
            ),
            child: Icon(icon, color: Colors.white.withOpacity(0.9)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
        fontSize: 14,
        letterSpacing: 0.2,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          // We'll wire navigation later (to browse/saved/activity)
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _panel.withOpacity(0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _stroke.withOpacity(0.75)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: Colors.white.withOpacity(0.06),
                  border: Border.all(color: Colors.white.withOpacity(0.10)),
                ),
                child: Icon(icon, color: Colors.white.withOpacity(0.9)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white.withOpacity(0.70)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.65)),
            ],
          ),
        ),
      ),
    );
  }
}

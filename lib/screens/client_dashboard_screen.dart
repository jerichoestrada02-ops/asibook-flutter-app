// lib/screens/client_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/borrow_service.dart';

// Client screens
import 'client_overview_screen.dart';
import 'client_browse_screen.dart';
// import 'client_my_requests_screen.dart'; // hidden (not deleted)
import 'client_activity_screen.dart';
// import 'client_profile_screen.dart'; // removed from navigation (not deleted)

class ClientDashboardScreen extends StatefulWidget {
  const ClientDashboardScreen({super.key});

  @override
  State<ClientDashboardScreen> createState() => _ClientDashboardScreenState();
}

class _ClientDashboardScreenState extends State<ClientDashboardScreen> {
  int _selected = 0;

  // ===== AsiBook Purple + Black Theme (same as admin) =====
  static const _bgA = Color(0xFF06040B);
  static const _bgB = Color(0xFF0B0614);
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  final _searchCtrl = TextEditingController();

  // ===== Local user info (for dropdown) =====
  String _name = "Account";
  String _email = "—";
  String _role = "client";

  // ===== Real stats (from API) =====
  bool _loadingStats = true;
  String? _statsError;

  int _countAll = 0;
  int _countApproved = 0;
  int _countPending = 0;
  int _countReturned = 0;

  @override
  void initState() {
    super.initState();
    _loadLocalUser();
    _loadStats();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final name = (prefs.getString("asibook_name") ?? "").trim();
      final email = (prefs.getString("asibook_email") ?? "").trim();
      final role = (prefs.getString("asibook_role") ?? "client").trim();

      if (!mounted) return;
      setState(() {
        _name = name.isEmpty ? (email.isNotEmpty ? email : "Account") : name;
        _email = email.isEmpty ? "—" : email;
        _role = role.isEmpty ? "client" : role;
      });
    } catch (_) {
      // keep defaults
    }
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, "/login", (_) => false);
  }

  void _openDrawer(BuildContext context) {
    Scaffold.of(context).openDrawer();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loadingStats = true;
      _statsError = null;
    });

    try {
      final rows = await BorrowService().fetchMyRequests();

      int all = rows.length;
      int approved = 0;
      int pending = 0;
      int returned = 0;

      for (final r in rows) {
        final status = (r["status"] ?? "").toString().toLowerCase();
        if (status == "approved") approved++;
        if (status == "pending") pending++;
        if (status == "returned") returned++;
      }

      if (!mounted) return;
      setState(() {
        _countAll = all;
        _countApproved = approved;
        _countPending = pending;
        _countReturned = returned;
        _loadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statsError = e.toString();
        _loadingStats = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final isCompact = w < 980;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_bgA, _bgB],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              if (!isCompact)
                _ClientSidebar(
                  selected: _selected,
                  onSelect: (i) => setState(() => _selected = i),
                ),

              Expanded(
                child: Column(
                  children: [
                    _ClientTopBar(
                      isCompact: isCompact,
                      searchCtrl: _searchCtrl,
                      onMenu: () => _openDrawer(context),
                      onRefresh: _loadStats,
                      // dropdown data
                      name: _name,
                      email: _email,
                      role: _role,
                      onLogout: _logout,
                    ),

                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: _ClientDashboardBody(
                          selectedIndex: _selected,
                          compact: isCompact,
                          globalSearchText: _searchCtrl.text,
                          // stats
                          loadingStats: _loadingStats,
                          statsError: _statsError,
                          countAll: _countAll,
                          countApproved: _countApproved,
                          countPending: _countPending,
                          countReturned: _countReturned,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // Drawer for small screens
      drawer: isCompact
          ? Drawer(
              backgroundColor: _panel,
              child: SafeArea(
                child: _ClientSidebar(
                  selected: _selected,
                  onSelect: (i) {
                    setState(() => _selected = i);
                    Navigator.pop(context);
                  },
                  isDrawer: true,
                ),
              ),
            )
          : null,
    );
  }
}

// ================= Sidebar =================

class _ClientSidebar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  final bool isDrawer;

  const _ClientSidebar({
    required this.selected,
    required this.onSelect,
    this.isDrawer = false,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: isDrawer ? double.infinity : 280,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _panel.withOpacity(0.88),
        border: Border(
          right: BorderSide(color: _stroke.withOpacity(0.8), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ClientBrandHeader(),
          const SizedBox(height: 12),

          _NavTile(
            icon: Icons.dashboard_rounded,
            label: "Overview",
            selected: selected == 0,
            onTap: () => onSelect(0),
          ),
          _NavTile(
            icon: Icons.explore_rounded,
            label: "Browse",
            selected: selected == 1,
            onTap: () => onSelect(1),
          ),

          // ✅ HIDDEN: My Requests
          // _NavTile(...)

          _NavTile(
            icon: Icons.history_rounded,
            label: "Activity",
            selected: selected == 2,
            onTap: () => onSelect(2),
          ),

          // ✅ REMOVED: Profile from sidebar navigation

          const Spacer(),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _stroke.withOpacity(0.7)),
              gradient: LinearGradient(
                colors: [_p1.withOpacity(0.18), _p2.withOpacity(0.10)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      colors: [_p1.withOpacity(0.9), _p2.withOpacity(0.9)],
                    ),
                  ),
                  child: const Icon(Icons.book_rounded, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Client Mode",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Browse & borrow books",
                        style: TextStyle(color: _muted.withOpacity(0.85), fontSize: 12),
                      ),
                    ],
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

class _ClientBrandHeader extends StatelessWidget {
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [_p1, _p2]),
            boxShadow: [
              BoxShadow(
                blurRadius: 20,
                color: _p1.withOpacity(0.35),
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "AsiBook",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(height: 2),
              Text(
                "Client Dashboard",
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _p1.withOpacity(0.55) : _stroke.withOpacity(0.65),
          ),
          gradient: selected
              ? LinearGradient(colors: [_p1.withOpacity(0.25), _p2.withOpacity(0.15)])
              : null,
          color: selected ? null : Colors.white.withOpacity(0.03),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? Colors.white : _muted.withOpacity(0.9)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : _muted.withOpacity(0.9),
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ),
            if (selected)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: _p2, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }
}

// ================= Top Bar (with dropdown account) =================

class _ClientTopBar extends StatelessWidget {
  final bool isCompact;
  final TextEditingController searchCtrl;
  final VoidCallback onMenu;
  final Future<void> Function() onRefresh;

  final String name;
  final String email;
  final String role;
  final VoidCallback onLogout;

  const _ClientTopBar({
    required this.isCompact,
    required this.searchCtrl,
    required this.onMenu,
    required this.onRefresh,
    required this.name,
    required this.email,
    required this.role,
    required this.onLogout,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          if (isCompact)
            Builder(
              builder: (ctx) => IconButton(
                onPressed: onMenu,
                icon: const Icon(Icons.menu_rounded, color: Colors.white),
                tooltip: "Menu",
              ),
            ),

          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: _panel.withOpacity(0.75),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _stroke.withOpacity(0.8)),
              ),
              child: TextField(
                controller: searchCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: "Search books…",
                  hintStyle: TextStyle(color: _muted.withOpacity(0.55)),
                  prefixIcon: Icon(Icons.search_rounded, color: _muted.withOpacity(0.85)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          IconButton(
            tooltip: "Refresh",
            onPressed: () => onRefresh(),
            icon: Icon(Icons.refresh_rounded, color: Colors.white.withOpacity(0.92)),
          ),

          const SizedBox(width: 6),

          _AccountDropdown(
            name: name,
            email: email,
            role: role,
            onLogout: onLogout,
          ),
        ],
      ),
    );
  }
}

class _AccountDropdown extends StatelessWidget {
  final String name;
  final String email;
  final String role;
  final VoidCallback onLogout;

  const _AccountDropdown({
    required this.name,
    required this.email,
    required this.role,
    required this.onLogout,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      color: _panel,
      elevation: 10,
      offset: const Offset(0, 52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _stroke.withOpacity(0.75)),
      ),
      onSelected: (v) {
        if (v == 99) onLogout();
      },
      itemBuilder: (context) => [
        PopupMenuItem<int>(
          enabled: false,
          value: 0,
          child: _AccountInfo(name: name, email: email, role: role),
        ),
        const PopupMenuDivider(height: 10),
        PopupMenuItem<int>(
          value: 99,
          child: Row(
            children: [
              Icon(Icons.logout_rounded, color: Colors.white.withOpacity(0.9), size: 18),
              const SizedBox(width: 10),
              const Text(
                "Logout",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _stroke.withOpacity(0.8)),
          color: _panel.withOpacity(0.70),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(colors: [_p1, _p2]),
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                name.isEmpty ? "Account" : name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more_rounded, color: _muted.withOpacity(0.85), size: 18),
          ],
        ),
      ),
    );
  }
}

class _AccountInfo extends StatelessWidget {
  final String name;
  final String email;
  final String role;

  const _AccountInfo({required this.name, required this.email, required this.role});

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    TextStyle small(Color c) => TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12);

    return SizedBox(
      width: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name.isEmpty ? "Account" : name,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.email_rounded, color: Colors.white.withOpacity(0.85), size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  email.isEmpty ? "—" : email,
                  overflow: TextOverflow.ellipsis,
                  style: small(_muted.withOpacity(0.9)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.verified_user_rounded, color: Colors.white.withOpacity(0.85), size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  role.isEmpty ? "client" : role,
                  overflow: TextOverflow.ellipsis,
                  style: small(_muted.withOpacity(0.9)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================= Body =================

class _ClientDashboardBody extends StatelessWidget {
  final int selectedIndex;
  final bool compact;
  final String globalSearchText;

  // stats
  final bool loadingStats;
  final String? statsError;
  final int countAll;
  final int countApproved;
  final int countPending;
  final int countReturned;

  const _ClientDashboardBody({
    required this.selectedIndex,
    required this.compact,
    required this.globalSearchText,
    required this.loadingStats,
    required this.statsError,
    required this.countAll,
    required this.countApproved,
    required this.countPending,
    required this.countReturned,
  });

  @override
  Widget build(BuildContext context) {
    switch (selectedIndex) {
      case 0:
        return _ClientHome(
          compact: compact,
          loadingStats: loadingStats,
          statsError: statsError,
          countAll: countAll,
          countApproved: countApproved,
          countPending: countPending,
          countReturned: countReturned,
        );
      case 1:
        return const ClientBrowseScreen();
      case 2:
        return const ClientActivityScreen();

      // ✅ HIDDEN: My Requests + Profile not reachable

      default:
        return _ClientHome(
          compact: compact,
          loadingStats: loadingStats,
          statsError: statsError,
          countAll: countAll,
          countApproved: countApproved,
          countPending: countPending,
          countReturned: countReturned,
        );
    }
  }
}

class _ClientHome extends StatelessWidget {
  final bool compact;

  final bool loadingStats;
  final String? statsError;
  final int countAll;
  final int countApproved;
  final int countPending;
  final int countReturned;

  const _ClientHome({
    required this.compact,
    required this.loadingStats,
    required this.statsError,
    required this.countAll,
    required this.countApproved,
    required this.countPending,
    required this.countReturned,
  });

  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  String _v(bool loading, String? err, int n) {
    if (loading) return "…";
    if (err != null) return "!";
    return "$n";
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _PageTitle(
          title: "Overview",
          subtitle: "Browse books and monitor your borrow status",
        ),
        const SizedBox(height: 12),

        if (statsError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _GlassCard(
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Couldn’t load your request stats.\n$statsError",
                      style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

        LayoutBuilder(
          builder: (context, c) {
            final cols = compact ? 2 : 4;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: compact ? 1.6 : 2.4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _StatCard(
                  title: "All Requests",
                  value: _v(loadingStats, statsError, countAll),
                  icon: Icons.assignment_rounded,
                  a: _p1,
                  b: _p2,
                ),
                _StatCard(
                  title: "Approved",
                  value: _v(loadingStats, statsError, countApproved),
                  icon: Icons.check_circle_rounded,
                  a: _p3,
                  b: _p2,
                ),
                _StatCard(
                  title: "Pending",
                  value: _v(loadingStats, statsError, countPending),
                  icon: Icons.hourglass_top_rounded,
                  a: _pink,
                  b: _p2,
                ),
                _StatCard(
                  title: "Returned",
                  value: _v(loadingStats, statsError, countReturned),
                  icon: Icons.assignment_turned_in_rounded,
                  a: _p1,
                  b: _pink,
                ),
              ],
            );
          },
        ),

        // ✅ REMOVED: Quick Actions, Tips, How it works, Profile area
      ]),
    );
  }
}

// ================= Shared UI Parts =================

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
              style: TextStyle(color: _muted.withOpacity(0.80), fontWeight: FontWeight.w600),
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

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color a;
  final Color b;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.a,
    required this.b,
  });

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(colors: [a.withOpacity(0.95), b.withOpacity(0.95)]),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

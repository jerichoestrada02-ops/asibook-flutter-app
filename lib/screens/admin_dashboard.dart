import 'package:flutter/material.dart';

import 'admin_users_screen.dart';
import 'admin_books_screen.dart';
import 'admin_borrowing_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_settings_screen.dart';

import '../services/dashboard_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selected = 0;

  // ===== AsiBook Purple + Black Theme =====
  static const _bgA = Color(0xFF06040B);
  static const _bgB = Color(0xFF0B0614);
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _selectTab(int i) => setState(() => _selected = i);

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
                _Sidebar(
                  selected: _selected,
                  onSelect: _selectTab,
                ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      isCompact: isCompact,
                      searchCtrl: _searchCtrl,
                      onMenu: () => _openDrawer(context),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: _DashboardBody(
                          selectedIndex: _selected,
                          compact: isCompact,
                          globalSearchText: _searchCtrl.text,
                          onSelectTab: _selectTab, // ✅ pass callback down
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
      drawer: isCompact
          ? Drawer(
              backgroundColor: _panel,
              child: SafeArea(
                child: _Sidebar(
                  selected: _selected,
                  onSelect: (i) {
                    _selectTab(i);
                    Navigator.pop(context);
                  },
                  isDrawer: true,
                ),
              ),
            )
          : null,
    );
  }

  void _openDrawer(BuildContext context) {
    Scaffold.of(context).openDrawer();
  }
}

// ================= Sidebar =================

class _Sidebar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  final bool isDrawer;

  const _Sidebar({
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
          _BrandHeader(),
          const SizedBox(height: 12),
          _NavTile(
            icon: Icons.dashboard_rounded,
            label: "Dashboard",
            selected: selected == 0,
            onTap: () => onSelect(0),
          ),
          _NavTile(
            icon: Icons.people_alt_rounded,
            label: "Users",
            selected: selected == 1,
            onTap: () => onSelect(1),
          ),
          _NavTile(
            icon: Icons.menu_book_rounded,
            label: "Books",
            selected: selected == 2,
            onTap: () => onSelect(2),
          ),
          _NavTile(
            icon: Icons.assignment_turned_in_rounded,
            label: "Borrowing",
            selected: selected == 3,
            onTap: () => onSelect(3),
          ),
          _NavTile(
            icon: Icons.bar_chart_rounded,
            label: "Reports",
            selected: selected == 4,
            onTap: () => onSelect(4),
          ),
          _NavTile(
            icon: Icons.settings_rounded,
            label: "Settings",
            selected: selected == 5,
            onTap: () => onSelect(5),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _stroke.withOpacity(0.7)),
              gradient: LinearGradient(
                colors: [
                  _p1.withOpacity(0.18),
                  _p2.withOpacity(0.10),
                ],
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
                  child: const Icon(Icons.shield_rounded, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Admin Mode",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Manage users & library data",
                        style: TextStyle(
                          color: _muted.withOpacity(0.85),
                          fontSize: 12,
                        ),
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

class _BrandHeader extends StatelessWidget {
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
                "Admin Dashboard",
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
              ? LinearGradient(
                  colors: [_p1.withOpacity(0.25), _p2.withOpacity(0.15)],
                )
              : null,
          color: selected ? null : Colors.white.withOpacity(0.03),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? Colors.white : _muted.withOpacity(0.9),
            ),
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
                decoration: const BoxDecoration(
                  color: _p2,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ================= Top Bar =================

class _TopBar extends StatelessWidget {
  final bool isCompact;
  final TextEditingController searchCtrl;
  final VoidCallback onMenu;

  const _TopBar({
    required this.isCompact,
    required this.searchCtrl,
    required this.onMenu,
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
            IconButton(
              onPressed: onMenu,
              icon: const Icon(Icons.menu_rounded, color: Colors.white),
              tooltip: "Menu",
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
                  hintText: "Search users, books, borrow logs…",
                  hintStyle: TextStyle(color: _muted.withOpacity(0.55)),
                  prefixIcon: Icon(Icons.search_rounded, color: _muted.withOpacity(0.85)),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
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
                const Text(
                  "Admin",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================= Body =================

class _DashboardBody extends StatelessWidget {
  final int selectedIndex;
  final bool compact;
  final String globalSearchText;
  final ValueChanged<int> onSelectTab;

  const _DashboardBody({
    required this.selectedIndex,
    required this.compact,
    required this.globalSearchText,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    switch (selectedIndex) {
      case 0:
        return _DashboardHome(compact: compact, onSelectTab: onSelectTab);
      case 1:
        return AdminUsersScreen(globalSearchText: globalSearchText);
      case 2:
        return AdminBooksScreen(globalSearchText: globalSearchText);
      case 3:
        return AdminBorrowingScreen(globalSearchText: globalSearchText);
      case 4:
        return AdminReportsScreen(globalSearchText: globalSearchText);
      case 5:
        return AdminSettingsScreen(globalSearchText: globalSearchText);
      default:
        return _DashboardHome(compact: compact, onSelectTab: onSelectTab);
    }
  }
}

// ================= Dashboard Home (REAL STATS + QUICK ACTIONS WORK) =================

class _DashboardHome extends StatefulWidget {
  final bool compact;
  final ValueChanged<int> onSelectTab;

  const _DashboardHome({
    required this.compact,
    required this.onSelectTab,
  });

  @override
  State<_DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<_DashboardHome> {
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  final _svc = DashboardService();

  bool _loadingStats = true;
  String? _statsError;

  int _totalUsers = 0;
  int _totalBooks = 0;
  int _borrowedToday = 0;
  int _overdue = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loadingStats = true;
      _statsError = null;
    });

    try {
      final s = await _svc.fetchStats();

      if (!mounted) return;
      setState(() {
        _totalUsers = (s["totalUsers"] ?? 0) is num ? (s["totalUsers"] as num).toInt() : 0;
        _totalBooks = (s["totalBooks"] ?? 0) is num ? (s["totalBooks"] as num).toInt() : 0;
        _borrowedToday = (s["borrowedToday"] ?? 0) is num ? (s["borrowedToday"] as num).toInt() : 0;
        _overdue = (s["overdue"] ?? 0) is num ? (s["overdue"] as num).toInt() : 0;
        _loadingStats = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statsError = e.toString().replaceFirst("Exception: ", "");
        _loadingStats = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Dashboard stats error: $_statsError")),
      );
    }
  }

  String _val(int n) => _loadingStats ? "…" : n.toString();

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PageTitle(
            title: "Dashboard",
            subtitle: "Overview of AsiBook system activity",
          ),
          const SizedBox(height: 12),

          if (_statsError != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
                color: Colors.redAccent.withOpacity(0.08),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _statsError!,
                      style: TextStyle(
                        color: _muted.withOpacity(0.9),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadStats,
                    child: const Text("Retry"),
                  ),
                ],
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
                    title: "Total Users",
                    value: _val(_totalUsers),
                    icon: Icons.people_alt_rounded,
                    a: _p1,
                    b: _p2,
                    onTap: () => widget.onSelectTab(1), // ✅ Users tab
                  ),
                  _StatCard(
                    title: "Total Books",
                    value: _val(_totalBooks),
                    icon: Icons.menu_book_rounded,
                    a: _p3,
                    b: _p2,
                    onTap: () => widget.onSelectTab(2), // ✅ Books tab
                  ),
                  _StatCard(
                    title: "Borrowed Today",
                    value: _val(_borrowedToday),
                    icon: Icons.assignment_turned_in_rounded,
                    a: _pink,
                    b: _p2,
                    onTap: () => widget.onSelectTab(3), // ✅ Borrowing tab
                  ),
                  _StatCard(
                    title: "Overdue",
                    value: _val(_overdue),
                    icon: Icons.warning_rounded,
                    a: _p1,
                    b: _pink,
                    onTap: () => widget.onSelectTab(3), // ✅ Borrowing tab
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 12),

          LayoutBuilder(
            builder: (context, c) {
              final isStack = compact || c.maxWidth < 1100;
              if (isStack) {
                return Column(
                  children: [
                    const _ActivityPanel(),
                    const SizedBox(height: 12),
                    _QuickActionsPanel(
                      onCreateUser: () => widget.onSelectTab(1),
                      onAddBook: () => widget.onSelectTab(2),
                      onApproveBorrow: () => widget.onSelectTab(3),
                      onGenerateReport: () => widget.onSelectTab(4),
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(flex: 3, child: _ActivityPanel()),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _QuickActionsPanel(
                      onCreateUser: () => widget.onSelectTab(1),
                      onAddBook: () => widget.onSelectTab(2),
                      onApproveBorrow: () => widget.onSelectTab(3),
                      onGenerateReport: () => widget.onSelectTab(4),
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 16),
          Text(
            "Tip: Quick actions now open the real pages instantly.",
            style: TextStyle(
              color: _muted.withOpacity(0.70),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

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

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color a;
  final Color b;
  final VoidCallback? onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.a,
    required this.b,
    this.onTap,
  });

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: _GlassCard(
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
                    style: TextStyle(
                      color: _muted.withOpacity(0.85),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: Colors.white.withOpacity(0.45)),
          ],
        ),
      ),
    );
  }
}

// ================= Activity Panel (still placeholder) =================

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel();

  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text(
                "Recent Activity",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ActivityTile(
            icon: Icons.person_add_alt_1_rounded,
            title: "New user registered",
            subtitle: "A client created an account",
            chip: "User",
            a: _p1,
            b: _p2,
          ),
          _ActivityTile(
            icon: Icons.menu_book_rounded,
            title: "Book added",
            subtitle: "A new book was inserted into inventory",
            chip: "Books",
            a: _p2,
            b: _p1,
          ),
          _ActivityTile(
            icon: Icons.assignment_turned_in_rounded,
            title: "Borrow request",
            subtitle: "A client requested to borrow a book",
            chip: "Borrow",
            a: _p1,
            b: _p2,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "We’ll connect this to your MongoDB logs next.",
              style: TextStyle(
                color: _muted.withOpacity(0.70),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String chip;
  final Color a;
  final Color b;

  const _ActivityTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.chip,
    required this.a,
    required this.b,
  });

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: a.withOpacity(0.35)),
              color: a.withOpacity(0.12),
            ),
            child: Text(
              chip,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ================= Quick Actions (NOW WORKING) =================

class _QuickActionsPanel extends StatelessWidget {
  final VoidCallback onCreateUser;
  final VoidCallback onAddBook;
  final VoidCallback onApproveBorrow;
  final VoidCallback onGenerateReport;

  const _QuickActionsPanel({
    required this.onCreateUser,
    required this.onAddBook,
    required this.onApproveBorrow,
    required this.onGenerateReport,
  });

  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.flash_on_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text(
                "Quick Actions",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          _ActionButton(
            icon: Icons.person_add_alt_1_rounded,
            label: "Create User",
            a: _p1,
            b: _p2,
            onTap: onCreateUser,
          ),
          _ActionButton(
            icon: Icons.add_box_rounded,
            label: "Add Book",
            a: _p3,
            b: _p2,
            onTap: onAddBook,
          ),
          _ActionButton(
            icon: Icons.check_circle_rounded,
            label: "Approve Borrow",
            a: _p1,
            b: _pink,
            onTap: onApproveBorrow,
          ),
          _ActionButton(
            icon: Icons.picture_as_pdf_rounded,
            label: "Generate Report",
            a: _pink,
            b: _p2,
            onTap: onGenerateReport,
          ),

          const SizedBox(height: 10),
          Text(
            "Next: connect buttons to real pages (Users/Books/Borrowing).",
            style: TextStyle(
              color: _muted.withOpacity(0.70),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color a;
  final Color b;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.a,
    required this.b,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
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
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: Colors.white.withOpacity(0.55)),
          ],
        ),
      ),
    );
  }
}

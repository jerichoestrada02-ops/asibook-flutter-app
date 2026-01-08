import 'package:flutter/material.dart';
import '../services/users_service.dart';

class AdminUsersScreen extends StatefulWidget {
  final String globalSearchText;

  const AdminUsersScreen({super.key, required this.globalSearchText});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  // ===== Theme =====
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  final _svc = UsersService();

  String _role = "All";
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _users = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant AdminUsersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.globalSearchText != widget.globalSearchText) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await _svc.fetchUsers(search: widget.globalSearchText);
      setState(() => _users = list);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ✅ Safer filter: normalize both dropdown + user role
  List<Map<String, dynamic>> get _filtered {
    final selected = _role.trim().toLowerCase();
    if (selected == "all") return _users;

    return _users.where((u) {
      final r = (u["role"] ?? "").toString().trim().toLowerCase();
      return r == selected;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle(
          title: "Users",
          subtitle: "Manage users, roles, and access",
        ),
        const SizedBox(height: 12),

        // ✅ Responsive toolbar: Row (wide) / Wrap (tight)
        _GlassCard(
          child: LayoutBuilder(
            builder: (context, c) {
              final isTight = c.maxWidth < 720;

              final left = <Widget>[
                _ChipDropdown(
                  value: _role,
                  items: const ["All", "admin", "client"],
                  icon: Icons.verified_user_rounded,
                  onChanged: (v) => setState(() => _role = v),
                ),
                const SizedBox(width: 10),
                _StatPill(
                  icon: Icons.people_alt_rounded,
                  label: "Total",
                  value: "${list.length}",
                  a: _p3,
                  b: _p1,
                ),
              ];

              final right = <Widget>[
                _PrimaryButton(
                  label: "Refresh",
                  icon: Icons.refresh_rounded,
                  onTap: _refresh,
                ),
                const SizedBox(width: 10),
                _PrimaryButton(
                  label: "Add User",
                  icon: Icons.add_rounded,
                  onTap: () => _openUserDialog(),
                ),
              ];

              if (isTight) {
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [...left, ...right],
                );
              }

              return Row(
                children: [
                  ...left,
                  const Spacer(),
                  ...right,
                ],
              );
            },
          ),
        ),

        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ErrorState(message: _error!, onRetry: _refresh)
                  : list.isEmpty
                      ? const _EmptyState(
                          title: "No users found",
                          subtitle: "Try changing filters or search keywords.",
                        )
                      : _UsersList(
                          users: list,
                          onEdit: (u) => _openUserDialog(edit: u),
                          onDelete: (u) => _confirmDelete(u),
                        ),
        ),
      ],
    );
  }

  Future<void> _openUserDialog({Map<String, dynamic>? edit}) async {
    final isEdit = edit != null;

    final id = (edit?["_id"] ?? edit?["id"] ?? "").toString();
    final nameCtrl = TextEditingController(text: (edit?["name"] ?? "").toString());
    final emailCtrl =
        TextEditingController(text: (edit?["email"] ?? "").toString());
    final passCtrl = TextEditingController();

    // ✅ normalize role value for picker
    String role = (edit?["role"] ?? "client").toString().trim().toLowerCase();
    if (role != "admin" && role != "client") role = "client";

    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          isEdit ? "Edit User" : "Add User",
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            child: Column(
              children: [
                _Field(label: "Name", controller: nameCtrl),
                _Field(label: "Email", controller: emailCtrl),
                if (!isEdit)
                  _Field(
                    label: "Password",
                    controller: passCtrl,
                    hint: "Optional (depends on backend)",
                  ),
                const SizedBox(height: 6),
                _RolePicker(
                  value: role,
                  onChanged: (v) => role = v.trim().toLowerCase(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Cancel", style: TextStyle(color: _muted.withOpacity(0.9))),
          ),
          _DialogPrimary(
            label: isEdit ? "Save" : "Create",
            onTap: () async {
              try {
                if (nameCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) {
                  _toast("Name and Email are required");
                  return;
                }

                final normalizedRole = role.trim().toLowerCase();

                if (isEdit) {
                  await _svc.updateUser(
                    id: id,
                    name: nameCtrl.text,
                    email: emailCtrl.text,
                    role: normalizedRole,
                  );
                } else {
                  await _svc.createUser(
                    name: nameCtrl.text,
                    email: emailCtrl.text,
                    role: normalizedRole,
                    password: passCtrl.text,
                  );
                }

                if (mounted) Navigator.pop(ctx, true);
              } catch (e) {
                _toast(e.toString());
              }
            },
          ),
        ],
      ),
    );

    if (res == true) {
      await _refresh();
      _toast(isEdit ? "User updated" : "User created");
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> u) async {
    final id = (u["_id"] ?? u["id"] ?? "").toString();
    final email = (u["email"] ?? "").toString();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          "Delete user?",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        content: Text(
          "Delete $email?\nThis can’t be undone.",
          style: TextStyle(color: _muted.withOpacity(0.9)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Cancel", style: TextStyle(color: _muted.withOpacity(0.9))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              "Delete",
              style: TextStyle(color: _pink, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _svc.deleteUser(id);
      await _refresh();
      _toast("User deleted");
    } catch (e) {
      _toast(e.toString());
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

// ================= UI =================

class _UsersList extends StatelessWidget {
  final List<Map<String, dynamic>> users;
  final void Function(Map<String, dynamic>) onEdit;
  final void Function(Map<String, dynamic>) onDelete;

  const _UsersList({
    required this.users,
    required this.onEdit,
    required this.onDelete,
  });

  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: ListView.separated(
        itemCount: users.length,
        separatorBuilder: (_, __) => Divider(
          color: _stroke.withOpacity(0.6),
          height: 12,
        ),
        itemBuilder: (context, i) {
          final u = users[i];

          final nameRaw = (u["name"] ?? "").toString().trim();
          final name = nameRaw.isNotEmpty ? nameRaw : "No name";

          final email = (u["email"] ?? "No email").toString();

          // ✅ normalized role for consistent UI
          final role = (u["role"] ?? "client").toString().trim().toLowerCase();
          final safeRole = (role == "admin" || role == "client") ? role : "client";

          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _stroke.withOpacity(0.55)),
              color: Colors.white.withOpacity(0.03),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(colors: [_p1, _p2]),
                  ),
                  child: const Icon(Icons.person_rounded, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        style: TextStyle(
                          color: _muted.withOpacity(0.85),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _RoleChip(role: safeRole),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: "Edit",
                  onPressed: () => onEdit(u),
                  icon: const Icon(Icons.edit_rounded, color: Colors.white),
                ),
                IconButton(
                  tooltip: "Delete",
                  onPressed: () => onDelete(u),
                  icon: const Icon(Icons.delete_rounded, color: Colors.redAccent),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String role;
  const _RoleChip({required this.role});

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    final label = role.isEmpty ? "client" : role;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _p1.withOpacity(0.45)),
          gradient: LinearGradient(
            colors: [_p1.withOpacity(0.18), _p2.withOpacity(0.10)],
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _RolePicker extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _RolePicker({required this.value, required this.onChanged});

  @override
  State<_RolePicker> createState() => _RolePickerState();
}

class _RolePickerState extends State<_RolePicker> {
  late String _v;

  @override
  void initState() {
    super.initState();
    _v = widget.value.trim().toLowerCase();
    if (_v != "admin" && _v != "client") _v = "client";
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          "Role:",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        const SizedBox(width: 10),
        DropdownButton<String>(
          value: _v,
          dropdownColor: const Color(0xFF120B1F),
          iconEnabledColor: Colors.white,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          items: const [
            DropdownMenuItem(value: "admin", child: Text("admin")),
            DropdownMenuItem(value: "client", child: Text("client")),
          ],
          onChanged: (v) {
            if (v == null) return;
            setState(() => _v = v);
            widget.onChanged(v);
          },
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.redAccent, size: 44),
            const SizedBox(height: 10),
            const Text(
              "API Error",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted.withOpacity(0.85)),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text("Retry")),
          ],
        ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w900,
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

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyState({required this.title, required this.subtitle});

  static const _muted = Color(0xFFB8A7D9);
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _stroke.withOpacity(0.7)),
                  color: _panel.withOpacity(0.55),
                ),
                child: const Icon(
                  Icons.search_off_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted.withOpacity(0.80)),
              ),
            ],
          ),
        ),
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
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogPrimary extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DialogPrimary({required this.label, required this.onTap});

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [_p1, _p2]),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;

  const _Field({required this.label, required this.controller, this.hint});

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
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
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

class _ChipDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final IconData icon;
  final ValueChanged<String> onChanged;

  const _ChipDropdown({
    required this.value,
    required this.items,
    required this.icon,
    required this.onChanged,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _stroke.withOpacity(0.8)),
        color: _panel.withOpacity(0.65),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              dropdownColor: _panel,
              iconEnabledColor: Colors.white,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
              items: items
                  .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color a;
  final Color b;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.a,
    required this.b,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: a.withOpacity(0.35)),
        gradient: LinearGradient(
          colors: [a.withOpacity(0.18), b.withOpacity(0.10)],
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(
            "$label: ",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

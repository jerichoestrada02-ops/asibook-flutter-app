import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';
import '../services/books_service.dart';
import 'client_my_requests_screen.dart';

class ClientBrowseScreen extends StatefulWidget {
  const ClientBrowseScreen({super.key});

  @override
  State<ClientBrowseScreen> createState() => _ClientBrowseScreenState();
}

class _ClientBrowseScreenState extends State<ClientBrowseScreen> {
  // Theme (match your system)
  static const _bg = Color(0xFF0B0712);
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _pink = Color(0xFFDB2777);

  final _booksApi = BooksService();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  List<_Book> _books = [];

  bool _borrowSubmitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final rows = await _booksApi.fetchBooks(search: _searchCtrl.text.trim());
      final books = rows.map(_Book.fromApi).toList();

      if (!mounted) return;
      setState(() {
        _books = books;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst("Exception: ", "");
        _loading = false;
      });
    }
  }

  Future<void> _requestBorrow(_Book b) async {
    if (_borrowSubmitting) return;

    setState(() => _borrowSubmitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = (prefs.getString("asibook_token") ?? "").trim();

      if (token.isEmpty) {
        _toast("Missing token. Please logout and login again.");
        return;
      }

      final base = ApiConfig.baseUrl;
      final uri = Uri.parse("$base/api/client/borrow/request");

      final res = await http.post(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"bookId": b.id}),
      );

      // Decode safely
      dynamic decoded;
      try {
        decoded = jsonDecode(res.body.isEmpty ? "{}" : res.body);
      } catch (_) {
        decoded = {};
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        _toast("Borrow request sent ✅");
        return;
      }

      final msg = (decoded is Map &&
              decoded["message"] != null &&
              decoded["message"].toString().isNotEmpty)
          ? decoded["message"].toString()
          : "Request failed (${res.statusCode})";

      _toast(msg);
    } catch (e) {
      _toast(e.toString().replaceFirst("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _borrowSubmitting = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _books;

    return Container(
      color: _bg,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HeaderCard(
            title: "Browse Books",
            subtitle: "Search and request to borrow available books.",
            right: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _IconBtn(
                  tooltip: "Refresh",
                  icon: Icons.refresh_rounded,
                  onTap: _load,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          _GlassCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SearchField(
                        controller: _searchCtrl,
                        hint: "Search title, author, category...",
                        onSubmitted: (_) => _load(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _PrimaryButton(
                      label: "Search",
                      icon: Icons.search_rounded,
                      onTap: _load,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatPill(
                      icon: Icons.menu_book_rounded,
                      label: "Results",
                      value: "${filtered.length}",
                      a: _p1,
                      b: _p2,
                    ),
                    const SizedBox(width: 10),
                    _StatPill(
                      icon: Icons.check_circle_rounded,
                      label: "Available",
                      value: "${filtered.fold<int>(0, (s, b) => s + b.available)}",
                      a: _p2,
                      b: _pink,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _ErrorState(
              message: _error!,
              onRetry: _load,
            )
          else if (filtered.isEmpty)
            const _EmptyState(
              title: "No books found",
              subtitle: "Try a different keyword or add books as admin.",
            )
          else
            ...filtered.map(
              (b) => _BookTile(
                book: b,
                onTap: () => _openDetails(b),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openDetails(_Book b) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final ok = b.available > 0;

        return AlertDialog(
          backgroundColor: _panel,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(colors: [_p1, _p2]),
                ),
                child: const Icon(Icons.menu_book_rounded, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  b.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailRow(label: "Author", value: b.author.isEmpty ? "—" : b.author),
                _DetailRow(label: "Category", value: b.category),
                _DetailRow(label: "Copies", value: "${b.copies}"),
                _DetailRow(label: "Available", value: "${b.available}"),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    ok ? "Status: Available ✅" : "Status: Not available ❌",
                    style: TextStyle(
                      color: ok ? _p2 : Colors.redAccent,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text("Close", style: TextStyle(color: _muted.withOpacity(0.9))),
            ),
            if (ok)
              _DialogPrimary(
                label: _borrowSubmitting ? "Requesting..." : "Request Borrow",
                icon: Icons.assignment_turned_in_rounded,
                disabled: _borrowSubmitting,
                onTap: () async {
                  await _requestBorrow(b);
                  if (mounted) Navigator.pop(ctx);
                },
              )
            else
              TextButton(
                onPressed: () {},
                child: Text(
                  "Not Available",
                  style: TextStyle(color: _muted.withOpacity(0.65)),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ================== UI widgets ==================

class _HeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? right;

  const _HeaderCard({
    required this.title,
    required this.subtitle,
    this.right,
  });

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Row(
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w600),
              ),
            ]),
          ),
          if (right != null) right!,
        ],
      ),
    );
  }
}

class _BookTile extends StatelessWidget {
  final _Book book;
  final VoidCallback onTap;

  const _BookTile({required this.book, required this.onTap});

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    final ok = book.available > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _panel.withOpacity(0.76),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _stroke.withOpacity(0.8)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: [(_p1).withOpacity(0.9), (_p2).withOpacity(0.9)],
                  ),
                ),
                child: const Icon(Icons.menu_book_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    book.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${book.author.isEmpty ? "Unknown author" : book.author} • ${book.category}",
                    style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ]),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: (ok ? _p2 : Colors.redAccent).withOpacity(0.5),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      (ok ? _p1 : Colors.redAccent).withOpacity(0.18),
                      (ok ? _p2 : Colors.redAccent).withOpacity(0.10),
                    ],
                  ),
                ),
                child: Text(
                  ok ? "Avail ${book.available}" : "Out",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onSubmitted;

  const _SearchField({
    required this.controller,
    required this.hint,
    this.onSubmitted,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onSubmitted: onSubmitted,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search_rounded, color: Colors.white),
        hintText: hint,
        hintStyle: TextStyle(color: _muted.withOpacity(0.55)),
        filled: true,
        fillColor: _panel.withOpacity(0.65),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _stroke.withOpacity(0.8)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _stroke.withOpacity(0.8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _stroke.withOpacity(0.95)),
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
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _IconBtn({required this.tooltip, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded, color: Colors.white, size: 36),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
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
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Center(
        child: Column(
          children: [
            Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            TextButton(
              onPressed: onRetry,
              child: Text("Retry", style: TextStyle(color: _muted.withOpacity(0.95))),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogPrimary extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool disabled;

  const _DialogPrimary({
    required this.label,
    required this.icon,
    required this.onTap,
    this.disabled = false,
  });

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Opacity(
        opacity: disabled ? 0.6 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [_p1, _p2]),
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
      ),
    );
  }
}

// ================== Model ==================

class _Book {
  final String id;
  final String title;
  final String author;
  final String category;
  final int copies;
  final int available;

  _Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.copies,
    required this.available,
  });

  factory _Book.fromApi(Map<String, dynamic> m) {
    final copies = int.tryParse((m["copies"] ?? 1).toString()) ?? 1;
    final available = int.tryParse((m["available"] ?? copies).toString()) ?? copies;

    final categoryRaw = (m["category"] ?? "").toString().trim();

    return _Book(
      id: (m["_id"] ?? "").toString(),
      title: (m["title"] ?? "").toString(),
      author: (m["author"] ?? "").toString(),
      category: categoryRaw.isEmpty ? "Uncategorized" : categoryRaw,
      copies: copies,
      available: available,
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
        gradient: LinearGradient(colors: [a.withOpacity(0.18), b.withOpacity(0.10)]),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text("$label: ", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

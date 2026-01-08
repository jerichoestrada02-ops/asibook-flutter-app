// lib/screens/client_activity_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api.dart';

class ClientActivityScreen extends StatefulWidget {
  const ClientActivityScreen({super.key});

  @override
  State<ClientActivityScreen> createState() => _ClientActivityScreenState();
}

class _ClientActivityScreenState extends State<ClientActivityScreen> {
  // Theme (match your system vibe)
  static const _bg = Color(0xFF0B0712);
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  bool _loading = true;
  String? _error;
  List<_BorrowReq> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    final t = (prefs.getString("asibook_token") ?? "").trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final t = await _token();
      if (t == null) {
        throw Exception("Missing token. Please logout and login again.");
      }

      final base = ApiConfig.baseUrl;
      final uri = Uri.parse("$base/api/client/borrow/my-requests");

      final res = await http.get(
        uri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $t",
        },
      );

      final body = res.body.isEmpty ? "[]" : res.body;

      dynamic decoded;
      try {
        decoded = jsonDecode(body);
      } catch (_) {
        decoded = [];
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        final msg = (decoded is Map && decoded["message"] != null)
            ? decoded["message"].toString()
            : "Failed to load activity (${res.statusCode})";
        throw Exception(msg);
      }

      final list = (decoded is List) ? decoded : [];
      final items = list
          .whereType<Map<String, dynamic>>()
          .map(_BorrowReq.fromApi)
          .toList();

      // newest first
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      setState(() {
        _rows = items;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst("Exception: ", "");
        _loading = false;
      });
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _HeaderCard(
              title: "Activity",
              subtitle: "Track your borrow requests (pending, approved, rejected, returned).",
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

            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 30),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _ErrorState(
                message: _error!,
                onRetry: _load,
              )
            else if (_rows.isEmpty)
              const _EmptyState(
                title: "No activity yet",
                subtitle: "Request a book from Browse, then come back here to see updates.",
              )
            else
              ..._rows.map((r) => _ReqTile(req: r)),
          ],
        ),
      ),
    );
  }
}

// ================= UI =================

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
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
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

class _ReqTile extends StatelessWidget {
  final _BorrowReq req;
  const _ReqTile({required this.req});

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  Color _aForStatus(String s) {
    switch (s) {
      case "approved":
        return _p3;
      case "rejected":
        return _pink;
      case "returned":
        return _p2;
      default:
        return _p1;
    }
  }

  Color _bForStatus(String s) {
    switch (s) {
      case "approved":
        return _p2;
      case "rejected":
        return _p1;
      case "returned":
        return _p3;
      default:
        return _p2;
    }
  }

  IconData _iconForStatus(String s) {
    switch (s) {
      case "approved":
        return Icons.check_circle_rounded;
      case "rejected":
        return Icons.cancel_rounded;
      case "returned":
        return Icons.assignment_turned_in_rounded;
      default:
        return Icons.hourglass_top_rounded;
    }
  }

  String _labelForStatus(String s) {
    switch (s) {
      case "approved":
        return "Approved";
      case "rejected":
        return "Rejected";
      case "returned":
        return "Returned";
      default:
        return "Pending";
    }
  }

  String _fmtDate(DateTime d) {
    final y = d.year.toString().padLeft(4, "0");
    final m = d.month.toString().padLeft(2, "0");
    final day = d.day.toString().padLeft(2, "0");
    return "$y-$m-$day";
  }

  @override
  Widget build(BuildContext context) {
    final a = _aForStatus(req.status);
    final b = _bForStatus(req.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
                gradient: LinearGradient(colors: [a.withOpacity(0.9), b.withOpacity(0.9)]),
              ),
              child: Icon(_iconForStatus(req.status), color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  req.bookTitle.isEmpty ? "Unknown book" : req.bookTitle,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "Requested: ${_fmtDate(req.createdAt)}  •  Req ID: ${req.id}",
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
                border: Border.all(color: a.withOpacity(0.45)),
                gradient: LinearGradient(colors: [a.withOpacity(0.18), b.withOpacity(0.10)]),
              ),
              child: Text(
                _labelForStatus(req.status),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.only(top: 18),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.history_rounded, color: Colors.white, size: 36),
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

// ================= MODEL =================

class _BorrowReq {
  final String id;
  final String status;
  final String bookTitle;
  final DateTime createdAt;

  _BorrowReq({
    required this.id,
    required this.status,
    required this.bookTitle,
    required this.createdAt,
  });

  static DateTime _parseDate(dynamic v) {
    try {
      return DateTime.parse(v.toString());
    } catch (_) {
      return DateTime.now();
    }
  }

  factory _BorrowReq.fromApi(Map<String, dynamic> m) {
    final id = (m["_id"] ?? "").toString();
    final status = (m["status"] ?? "pending").toString().toLowerCase();

    String title = "Unknown";
    final bookObj = m["bookId"];
    if (bookObj is Map) {
      title = (bookObj["title"] ?? "Unknown").toString();
    }

    final createdAt = _parseDate(m["createdAt"]);

    return _BorrowReq(
      id: id,
      status: status,
      bookTitle: title,
      createdAt: createdAt,
    );
  }
}

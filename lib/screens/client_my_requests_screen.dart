import 'package:flutter/material.dart';
import '../services/borrow_service.dart';

class ClientMyRequestsScreen extends StatefulWidget {
  const ClientMyRequestsScreen({super.key});

  @override
  State<ClientMyRequestsScreen> createState() => _ClientMyRequestsScreenState();
}

class _ClientMyRequestsScreenState extends State<ClientMyRequestsScreen> {
  // Theme (match your system)
  static const _bg = Color(0xFF0B0712);
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  final _api = BorrowService();

  bool _loading = true;
  String? _error;
  List<_BorrowReq> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final rows = await _api.fetchMyRequests();
      final items = rows.map(_BorrowReq.fromApi).toList();

      if (!mounted) return;
      setState(() {
        _items = items;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _panel,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text("My Requests", style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorState(message: _error!, onRetry: _load)
                : _items.isEmpty
                    ? const _EmptyState()
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (_, i) => _ReqTile(item: _items[i]),
                      ),
      ),
    );
  }
}

// ================== UI ==================

class _ReqTile extends StatelessWidget {
  final _BorrowReq item;
  const _ReqTile({required this.item});

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    final status = item.status.toLowerCase();

    final (label, icon, border) = switch (status) {
      "approved" => ("Approved", Icons.check_circle_rounded, Colors.greenAccent),
      "rejected" => ("Rejected", Icons.cancel_rounded, Colors.redAccent),
      _ => ("Pending", Icons.hourglass_top_rounded, Colors.amberAccent),
    };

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
                border: Border.all(color: border.withOpacity(0.4)),
                color: border.withOpacity(0.12),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  item.title.isEmpty ? "Unknown book" : item.title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  "${item.author.isEmpty ? "Unknown author" : item.author} • ${item.category}",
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
                border: Border.all(color: border.withOpacity(0.45)),
                color: border.withOpacity(0.12),
              ),
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.inbox_rounded, color: Colors.white, size: 44),
        const SizedBox(height: 10),
        const Text("No requests yet", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(
          "Borrow requests you send will appear here.",
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted.withOpacity(0.85), fontWeight: FontWeight.w600),
        ),
      ]),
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
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        TextButton(
          onPressed: onRetry,
          child: Text("Retry", style: TextStyle(color: _muted.withOpacity(0.95))),
        ),
      ]),
    );
  }
}

// ================== Model ==================

class _BorrowReq {
  final String id;
  final String status;

  final String title;
  final String author;
  final String category;

  _BorrowReq({
    required this.id,
    required this.status,
    required this.title,
    required this.author,
    required this.category,
  });

  factory _BorrowReq.fromApi(Map<String, dynamic> m) {
    // bookId may be populated object OR just an id
    final book = (m["bookId"] is Map) ? (m["bookId"] as Map).cast<String, dynamic>() : <String, dynamic>{};

    return _BorrowReq(
      id: (m["_id"] ?? "").toString(),
      status: (m["status"] ?? "pending").toString(),
      title: (book["title"] ?? "").toString(),
      author: (book["author"] ?? "").toString(),
      category: ((book["category"] ?? "").toString().trim().isEmpty)
          ? "Uncategorized"
          : (book["category"] ?? "").toString(),
    );
  }
}

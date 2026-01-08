import 'package:flutter/material.dart';
import '../services/admin_borrow_service.dart';

class AdminBorrowingScreen extends StatefulWidget {
  final String globalSearchText;

  const AdminBorrowingScreen({
    super.key,
    required this.globalSearchText,
  });

  @override
  State<AdminBorrowingScreen> createState() => _AdminBorrowingScreenState();
}

class _AdminBorrowingScreenState extends State<AdminBorrowingScreen> {
  // ===== Theme =====
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  final _api = AdminBorrowService();

  // Filters
  String _status = "All"; // All, Pending, Approved, Rejected, Returned, Overdue
  bool _onlyOverdue = false;

  // Data
  bool _loading = true;
  String? _error;
  bool _busy = false;
  List<_Borrow> _borrows = [];

  List<String> get _statusItems =>
      const ["All", "Pending", "Approved", "Rejected", "Returned", "Overdue"];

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
      // Fetch all and filter locally (Overdue is client-side logic)
      final rows = await _api.fetchRequests(status: "all");
      final items = rows.map(_Borrow.fromApi).toList();

      if (!mounted) return;
      setState(() {
        _borrows = items;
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

  Future<void> _approveApi(_Borrow b) async {
    if (_busy) return;
    if (b.status != BorrowStatus.pending) return;

    setState(() => _busy = true);
    try {
      await _api.approve(b.id);
      _toast("Approved ✅");
      await _load();
    } catch (e) {
      _toast(e.toString().replaceFirst("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rejectApi(_Borrow b) async {
    if (_busy) return;
    if (b.status != BorrowStatus.pending) return;

    setState(() => _busy = true);
    try {
      await _api.reject(b.id);
      _toast("Rejected ❌");
      await _load();
    } catch (e) {
      _toast(e.toString().replaceFirst("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _returnApi(_Borrow b) async {
    if (_busy) return;
    if (b.status != BorrowStatus.approved) return;

    setState(() => _busy = true);
    try {
      await _api.markReturned(b.id);
      _toast("Marked Returned ✅");
      await _load();
    } catch (e) {
      _toast(e.toString().replaceFirst("Exception: ", ""));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.globalSearchText.trim().toLowerCase();
    final now = DateTime.now();

    bool statusOk(_Borrow b) {
      if (_status == "All") return true;
      if (_status == "Pending") return b.status == BorrowStatus.pending;
      if (_status == "Approved") return b.status == BorrowStatus.approved;
      if (_status == "Rejected") return b.status == BorrowStatus.rejected;
      if (_status == "Returned") return b.status == BorrowStatus.returned;
      if (_status == "Overdue") {
        return b.status == BorrowStatus.approved && b.dueDate.isBefore(now);
      }
      return true;
    }

    final filtered = _borrows.where((b) {
      // ✅ Removed ReqID/BookID from search text (cleaner + matches your request)
      final text = "${b.bookTitle} ${b.userEmail}".toLowerCase();
      final searchOk = q.isEmpty || text.contains(q);

      final overdueOk =
          !_onlyOverdue || (b.status == BorrowStatus.approved && b.dueDate.isBefore(now));

      return searchOk && statusOk(b) && overdueOk;
    }).toList()
      ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

    final pendingCount = filtered.where((b) => b.status == BorrowStatus.pending).length;
    final approvedCount = filtered.where((b) => b.status == BorrowStatus.approved).length;
    final rejectedCount = filtered.where((b) => b.status == BorrowStatus.rejected).length;
    final returnedCount = filtered.where((b) => b.status == BorrowStatus.returned).length;
    final overdueCount = filtered
        .where((b) => b.status == BorrowStatus.approved && b.dueDate.isBefore(now))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle(
          title: "Borrowing",
          subtitle: "Approve requests, track due dates, and mark returns",
        ),
        const SizedBox(height: 12),

        _GlassCard(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ChipDropdown(
                value: _status,
                items: _statusItems,
                icon: Icons.filter_alt_rounded,
                onChanged: (v) => setState(() => _status = v),
              ),
              _ToggleChip(
                label: "Overdue only",
                icon: Icons.warning_rounded,
                value: _onlyOverdue,
                onChanged: (v) => setState(() => _onlyOverdue = v),
              ),
              _IconBtn(
                tooltip: "Refresh",
                icon: Icons.refresh_rounded,
                onTap: _load,
              ),
              const SizedBox(width: 6),

              _StatPill(icon: Icons.hourglass_top_rounded, label: "Pending", value: "$pendingCount", a: _p1, b: _p2),
              _StatPill(icon: Icons.check_circle_rounded, label: "Approved", value: "$approvedCount", a: _p3, b: _p2),
              _StatPill(icon: Icons.close_rounded, label: "Rejected", value: "$rejectedCount", a: _pink, b: _p1),
              _StatPill(icon: Icons.assignment_turned_in_rounded, label: "Returned", value: "$returnedCount", a: _p2, b: _pink),
              _StatPill(icon: Icons.warning_rounded, label: "Overdue", value: "$overdueCount", a: _pink, b: _p1),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : (_error != null)
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : (filtered.isEmpty)
                      ? _EmptyState(
                          title: "No borrow records found",
                          subtitle: q.isEmpty ? "Try changing filters." : "Try a different search keyword.",
                        )
                      : _BorrowTable(
                          rows: filtered,
                          busy: _busy,
                          onApprove: _approveApi,
                          onReject: _rejectApi,
                          onReturn: _returnApi,
                        ),
        ),
      ],
    );
  }
}

// ================= TABLE =================

class _BorrowTable extends StatelessWidget {
  final List<_Borrow> rows;
  final bool busy;
  final Future<void> Function(_Borrow) onApprove;
  final Future<void> Function(_Borrow) onReject;
  final Future<void> Function(_Borrow) onReturn;

  const _BorrowTable({
    required this.rows,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onReturn,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  // ✅ Fixed column flex to keep alignment perfect
  static const int _titleFlex = 44;
  static const int _clientFlex = 34;
  static const int _statusFlex = 14;
  static const int _dueFlex = 12;

  // ✅ Fixed actions column width so other columns NEVER shift
  static const double _actionsWidth = 56;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        children: [
          _headerRow(),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, __) =>
                  Divider(color: _stroke.withOpacity(0.6), height: 12),
              itemBuilder: (context, i) {
                final b = rows[i];
                final isOverdue = b.status == BorrowStatus.approved &&
                    b.dueDate.isBefore(DateTime.now());

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white.withOpacity(0.03),
                    border: Border.all(color: _stroke.withOpacity(0.55)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                          flex: _titleFlex,
                          child: _cell(b.bookTitle, bold: true)),
                      Expanded(
                          flex: _clientFlex, child: _cell(b.userEmail)),
                      Expanded(
                          flex: _statusFlex,
                          child: _statusChip(b, isOverdue)),
                      Expanded(
                          flex: _dueFlex,
                          child: _cell(_fmtDate(b.dueDate),
                              align: TextAlign.center)),

                      SizedBox(
                        width: _actionsWidth,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _ActionMenu(
                            borrow: b,
                            busy: busy,
                            onApprove: () => onApprove(b),
                            onReject: () => onReject(b),
                            onReturn: () => onReturn(b),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: _panel.withOpacity(0.60),
        border: Border.all(color: _stroke.withOpacity(0.65)),
      ),
      child: Row(
        children: [
          Expanded(flex: _titleFlex, child: _cell("Title", header: true)),
          Expanded(flex: _clientFlex, child: _cell("Client", header: true)),
          Expanded(
              flex: _statusFlex,
              child: _cell("Status", header: true, align: TextAlign.center)),
          Expanded(
              flex: _dueFlex,
              child: _cell("Due", header: true, align: TextAlign.center)),
          const SizedBox(width: _actionsWidth),
        ],
      ),
    );
  }

  Widget _statusChip(_Borrow b, bool overdue) {
    Color a;
    Color c;

    if (b.status == BorrowStatus.pending) {
      a = _p1;
      c = _p2;
    } else if (b.status == BorrowStatus.rejected) {
      a = _pink;
      c = _p1;
    } else if (b.status == BorrowStatus.returned) {
      a = _p2;
      c = _p3;
    } else if (overdue) {
      a = _pink;
      c = _p1;
    } else {
      a = _p3;
      c = _p2;
    }

    final text = overdue ? "Overdue" : b.status.label;

    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: a.withOpacity(0.45)),
          gradient:
              LinearGradient(colors: [a.withOpacity(0.18), c.withOpacity(0.10)]),
        ),
        child: Text(
          text,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
        ),
      ),
    );
  }

  Widget _cell(
    String text, {
    bool header = false,
    bool bold = false,
    TextAlign align = TextAlign.left,
  }) {
    return Text(
      text,
      textAlign: align,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Colors.white,
        fontWeight: header || bold ? FontWeight.w900 : FontWeight.w700,
        fontSize: header ? 12 : 13,
      ),
    );
  }

  String _fmtDate(DateTime d) {
    final y = d.year.toString().padLeft(4, "0");
    final m = d.month.toString().padLeft(2, "0");
    final day = d.day.toString().padLeft(2, "0");
    return "$y-$m-$day";
  }
}

enum _Action { approve, reject, returned }

class _ActionMenu extends StatelessWidget {
  final _Borrow borrow;
  final bool busy;
  final Future<void> Function() onApprove;
  final Future<void> Function() onReject;
  final Future<void> Function() onReturn;

  const _ActionMenu({
    required this.borrow,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onReturn,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  @override
  Widget build(BuildContext context) {
    final canApproveReject = borrow.status == BorrowStatus.pending;
    final canReturn = borrow.status == BorrowStatus.approved;

    final enabled = !busy && (canApproveReject || canReturn);

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: PopupMenuButton<_Action>(
        enabled: enabled,
        tooltip: "Actions",
        color: _panel,
        icon: Icon(Icons.more_vert_rounded, color: Colors.white.withOpacity(0.92)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: _stroke.withOpacity(0.8)),
        ),
        onSelected: (v) async {
          if (busy) return;
          if (v == _Action.approve) await onApprove();
          if (v == _Action.reject) await onReject();
          if (v == _Action.returned) await onReturn();
        },
        itemBuilder: (_) {
          final items = <PopupMenuEntry<_Action>>[];

          if (canApproveReject) {
            items.add(
              PopupMenuItem(
                value: _Action.approve,
                child: Row(
                  children: [
                    const Icon(Icons.check_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    const Text("Approve", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            );
            items.add(
              PopupMenuItem(
                value: _Action.reject,
                child: Row(
                  children: [
                    const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    const Text("Reject", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            );
          } else if (canReturn) {
            items.add(
              PopupMenuItem(
                value: _Action.returned,
                child: Row(
                  children: [
                    const Icon(Icons.assignment_turned_in_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    const Text("Mark Returned", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            );
          } else {
            items.add(
              PopupMenuItem(
                enabled: false,
                value: _Action.approve,
                child: Text(
                  "No actions available",
                  style: TextStyle(color: _muted.withOpacity(0.8), fontWeight: FontWeight.w700),
                ),
              ),
            );
          }

          return items;
        },
      ),
    );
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
                child: const Icon(Icons.search_off_rounded,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: _muted.withOpacity(0.80),
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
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
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          TextButton(
            onPressed: onRetry,
            child: Text("Retry",
                style: TextStyle(color: _muted.withOpacity(0.95))),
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
  static const _muted = Color(0xFFB8A7D9);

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
                  color: Colors.white, fontWeight: FontWeight.w800),
              items:
                  items.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.expand_more_rounded,
              color: _muted.withOpacity(0.8), size: 18),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleChip({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: value ? _p1.withOpacity(0.6) : _stroke.withOpacity(0.8),
          ),
          gradient: value
              ? LinearGradient(
                  colors: [_p1.withOpacity(0.22), _p2.withOpacity(0.14)])
              : null,
          color: value ? null : _panel.withOpacity(0.65),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900)),
          ],
        ),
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
        gradient: LinearGradient(colors: [a.withOpacity(0.18), b.withOpacity(0.10)]),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text("$label: ",
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn(
      {required this.tooltip, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white),
    );
  }
}

// ================= DATA MODEL =================

enum BorrowStatus { pending, approved, rejected, returned }

extension BorrowStatusX on BorrowStatus {
  String get label {
    switch (this) {
      case BorrowStatus.pending:
        return "Pending";
      case BorrowStatus.approved:
        return "Approved";
      case BorrowStatus.rejected:
        return "Rejected";
      case BorrowStatus.returned:
        return "Returned";
    }
  }

  static BorrowStatus fromApi(String s) {
    switch (s.toLowerCase()) {
      case "approved":
        return BorrowStatus.approved;
      case "rejected":
        return BorrowStatus.rejected;
      case "returned":
        return BorrowStatus.returned;
      default:
        return BorrowStatus.pending;
    }
  }
}

class _Borrow {
  final String id;
  final String bookId;
  final String bookTitle;
  final String userEmail;

  final BorrowStatus status;
  final DateTime requestedAt;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime? returnedAt;
  final DateTime dueDate;

  _Borrow({
    required this.id,
    required this.bookId,
    required this.bookTitle,
    required this.userEmail,
    required this.status,
    required this.requestedAt,
    required this.dueDate,
    this.approvedAt,
    this.rejectedAt,
    this.returnedAt,
  });

  static DateTime _parseDate(dynamic v, DateTime fallback) {
    if (v == null) return fallback;
    try {
      return DateTime.parse(v.toString());
    } catch (_) {
      return fallback;
    }
  }

  factory _Borrow.fromApi(Map<String, dynamic> m) {
    final id = (m["_id"] ?? "").toString();

    String bookId = "";
    String bookTitle = "Unknown";
    final bookObj = m["bookId"];

    if (bookObj is Map) {
      bookId = (bookObj["_id"] ?? "").toString();
      bookTitle = (bookObj["title"] ?? "Unknown").toString();
    } else {
      bookId = (bookObj ?? "").toString();
    }

    final email = (m["clientEmail"] ?? "").toString();

    final createdAt = _parseDate(m["createdAt"], DateTime.now());

    final approvedAt = m["approvedAt"];
    final approvedDate =
        approvedAt != null ? _parseDate(approvedAt, createdAt) : null;

    // dueDate rule: 7 days after approval or request time
    final dueBase = approvedDate ?? createdAt;
    final dueDate = dueBase.add(const Duration(days: 7));

    return _Borrow(
      id: id,
      bookId: bookId,
      bookTitle: bookTitle,
      userEmail: email,
      status: BorrowStatusX.fromApi((m["status"] ?? "pending").toString()),
      requestedAt: createdAt,
      approvedAt: approvedDate,
      rejectedAt:
          (m["rejectedAt"] != null) ? _parseDate(m["rejectedAt"], createdAt) : null,
      returnedAt:
          (m["returnedAt"] != null) ? _parseDate(m["returnedAt"], createdAt) : null,
      dueDate: dueDate,
    );
  }
}

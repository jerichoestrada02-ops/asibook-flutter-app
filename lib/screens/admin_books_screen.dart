import 'package:flutter/material.dart';

import '../services/books_service.dart';

class AdminBooksScreen extends StatefulWidget {
  final String globalSearchText;

  const AdminBooksScreen({
    super.key,
    required this.globalSearchText,
  });

  @override
  State<AdminBooksScreen> createState() => _AdminBooksScreenState();
}

class _AdminBooksScreenState extends State<AdminBooksScreen> {
  // ===== Theme (matches your Admin Dashboard palette) =====
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  final _api = BooksService();

  // API-loaded data
  List<_Book> _books = [];

  // UI state
  bool _loading = true;
  String? _error;

  // Filters
  String _category = "All";
  bool _onlyAvailable = false;

  @override
  void initState() {
    super.initState();
    _load(); // initial load
  }

  @override
  void didUpdateWidget(covariant AdminBooksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // If global search changes, reload from backend to keep it simple/consistent
    if (oldWidget.globalSearchText != widget.globalSearchText) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // combine global search with server-side search
      final search = widget.globalSearchText.trim();
      final rows = await _api.fetchBooks(search: search);

      final books = rows.map(_Book.fromApi).toList();

      setState(() {
        _books = books;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst("Exception: ", "");
        _loading = false;
      });
    }
  }

  List<String> get _categories {
    final set = <String>{"All"};
    for (final b in _books) {
      set.add(b.category.trim().isEmpty ? "Uncategorized" : b.category);
    }
    final list = set.toList();
    list.sort((a, b) => a == "All" ? -1 : a.compareTo(b));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    // local filtering (category + available)
    final filtered = _books.where((b) {
      final categoryOk = _category == "All" || b.category == _category;
      final availOk = !_onlyAvailable || b.available > 0;
      return categoryOk && availOk;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle(
          title: "Books",
          subtitle: "Add, edit, and manage your library inventory",
        ),
        const SizedBox(height: 12),

        _GlassCard(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ChipDropdown(
                value: _category,
                items: _categories,
                icon: Icons.category_rounded,
                onChanged: (v) => setState(() => _category = v),
              ),
              _ToggleChip(
                label: "Available only",
                icon: Icons.check_circle_rounded,
                value: _onlyAvailable,
                onChanged: (v) => setState(() => _onlyAvailable = v),
              ),
              const SizedBox(width: 6),

              _StatPill(
                icon: Icons.menu_book_rounded,
                label: "Total",
                value: "${filtered.length}",
                a: _p3,
                b: _p1,
              ),
              _StatPill(
                icon: Icons.inventory_2_rounded,
                label: "Copies",
                value: "${filtered.fold<int>(0, (s, b) => s + b.copies)}",
                a: _p1,
                b: _p2,
              ),
              _StatPill(
                icon: Icons.check_circle_rounded,
                label: "Available",
                value: "${filtered.fold<int>(0, (s, b) => s + b.available)}",
                a: _p2,
                b: _pink,
              ),
              const SpacerWidget(),

              _PrimaryButton(
                label: "Refresh",
                icon: Icons.refresh_rounded,
                onTap: _load,
              ),
              _PrimaryButton(
                label: "Add Book",
                icon: Icons.add_rounded,
                onTap: () => _openBookDialog(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Expanded(
          child: _loading
              ? const _LoadingState()
              : (_error != null)
                  ? _ErrorState(message: _error!, onRetry: _load)
                  : (filtered.isEmpty
                      ? _EmptyState(
                          title: "No books found",
                          subtitle: widget.globalSearchText.trim().isEmpty
                              ? "Try adding a book or changing filters."
                              : "Try a different search keyword.",
                        )
                      : _BooksTable(
                          books: filtered,
                          onEdit: (b) => _openBookDialog(edit: b),
                          onDelete: (b) => _confirmDelete(b),
                        )),
        ),
      ],
    );
  }

  Future<void> _openBookDialog({_Book? edit}) async {
    final isEdit = edit != null;

    final titleCtrl = TextEditingController(text: edit?.title ?? "");
    final authorCtrl = TextEditingController(text: edit?.author ?? "");
    final categoryCtrl = TextEditingController(text: edit?.category ?? "");
    final copiesCtrl = TextEditingController(text: edit?.copies.toString() ?? "1");
    final availableCtrl = TextEditingController(text: edit?.available.toString() ?? "1");

    final res = await showDialog<_BookDraft>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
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
              Text(
                isEdit ? "Edit Book" : "Add Book",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _Field(label: "Title", controller: titleCtrl),
                  _Field(label: "Author", controller: authorCtrl),
                  _Field(label: "Category", controller: categoryCtrl, hint: "e.g. Programming"),
                  Row(
                    children: [
                      Expanded(
                        child: _Field(
                          label: "Copies",
                          controller: copiesCtrl,
                          keyboard: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Field(
                          label: "Available",
                          controller: availableCtrl,
                          keyboard: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Available must be ≤ Copies.",
                      style: TextStyle(color: _muted.withOpacity(0.75), fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: Text("Cancel", style: TextStyle(color: _muted.withOpacity(0.9))),
            ),
            _DialogPrimary(
              label: isEdit ? "Save" : "Create",
              onTap: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) {
                  _toast("Title is required");
                  return;
                }

                final copies = int.tryParse(copiesCtrl.text.trim()) ?? 0;
                final available = int.tryParse(availableCtrl.text.trim()) ?? 0;

                if (copies <= 0) {
                  _toast("Copies must be at least 1");
                  return;
                }
                if (available < 0) {
                  _toast("Available cannot be negative");
                  return;
                }
                if (available > copies) {
                  _toast("Available cannot be greater than Copies");
                  return;
                }

                Navigator.pop(
                  ctx,
                  _BookDraft(
                    title: title,
                    author: authorCtrl.text.trim(),
                    category: categoryCtrl.text.trim().isEmpty ? "Uncategorized" : categoryCtrl.text.trim(),
                    copies: copies,
                    available: available,
                  ),
                );
              },
            ),
          ],
        );
      },
    );

    if (res == null) return;

    try {
      if (isEdit) {
        final updatedMap = await _api.updateBook(
          id: edit!.mongoId,
          title: res.title,
          author: res.author,
          category: res.category,
          copies: res.copies,
          available: res.available,
        );
        final updated = _Book.fromApi(updatedMap);

        setState(() {
          final idx = _books.indexWhere((b) => b.mongoId == edit.mongoId);
          if (idx != -1) _books[idx] = updated;
        });

        _toast("Book updated");
      } else {
        final createdMap = await _api.createBook(
          title: res.title,
          author: res.author,
          category: res.category,
          copies: res.copies,
          available: res.available,
        );
        final created = _Book.fromApi(createdMap);

        setState(() => _books.insert(0, created));
        _toast("Book added");
      }
    } catch (e) {
      _toast(e.toString().replaceFirst("Exception: ", ""));
    }
  }

  Future<void> _confirmDelete(_Book b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          "Delete book?",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        content: Text(
          "Delete “${b.title}”?\nThis can’t be undone.",
          style: TextStyle(color: _muted.withOpacity(0.9)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Cancel", style: TextStyle(color: _muted.withOpacity(0.9))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: _pink, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _api.deleteBook(id: b.mongoId);
      setState(() => _books.removeWhere((x) => x.mongoId == b.mongoId));
      _toast("Book deleted");
    } catch (e) {
      _toast(e.toString().replaceFirst("Exception: ", ""));
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

// ================= DATA MODEL =================

class _Book {
  final String mongoId; // real mongo _id
  final String title;
  final String author;
  final String category;
  final int copies;
  final int available;
  final DateTime createdAt;

  _Book({
    required this.mongoId,
    required this.title,
    required this.author,
    required this.category,
    required this.copies,
    required this.available,
    required this.createdAt,
  });

  factory _Book.fromApi(Map<String, dynamic> m) {
    return _Book(
      mongoId: (m["_id"] ?? "").toString(),
      title: (m["title"] ?? "").toString(),
      author: (m["author"] ?? "").toString(),
      category: ((m["category"] ?? "").toString().trim().isEmpty)
          ? "Uncategorized"
          : (m["category"] ?? "").toString(),
      copies: int.tryParse((m["copies"] ?? 1).toString()) ?? 1,
      available: int.tryParse((m["available"] ?? (m["copies"] ?? 1)).toString()) ??
          (int.tryParse((m["copies"] ?? 1).toString()) ?? 1),
      createdAt: DateTime.tryParse((m["createdAt"] ?? "").toString()) ?? DateTime.now(),
    );
  }

  // Optional: display a friendly ID like B-0001 (based on createdAt hash)
  String get displayId {
    final short = mongoId.isNotEmpty ? mongoId.substring(mongoId.length - 4) : "0000";
    return "B-$short".toUpperCase();
  }
}

class _BookDraft {
  final String title;
  final String author;
  final String category;
  final int copies;
  final int available;

  _BookDraft({
    required this.title,
    required this.author,
    required this.category,
    required this.copies,
    required this.available,
  });
}

// ================= UI HELPERS (same style) =================

class _BooksTable extends StatelessWidget {
  final List<_Book> books;
  final void Function(_Book) onEdit;
  final void Function(_Book) onDelete;

  const _BooksTable({
    required this.books,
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
      child: Column(
        children: [
          _row(
            isHeader: true,
            id: "ID",
            title: "Title",
            author: "Author",
            category: "Category",
            copies: "Copies",
            available: "Avail",
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.separated(
              itemCount: books.length,
              separatorBuilder: (_, __) => Divider(color: _stroke.withOpacity(0.6), height: 12),
              itemBuilder: (context, i) {
                final b = books[i];
                final ok = b.available > 0;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onEdit(b),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.white.withOpacity(0.03),
                      border: Border.all(color: _stroke.withOpacity(0.55)),
                    ),
                    child: Row(
                      children: [
                        Expanded(flex: 12, child: _cell(b.displayId)),
                        Expanded(flex: 26, child: _cell(b.title, bold: true)),
                        Expanded(flex: 18, child: _cell(b.author)),
                        Expanded(flex: 16, child: _cell(b.category)),
                        Expanded(flex: 10, child: _cell("${b.copies}", align: TextAlign.center)),
                        Expanded(
                          flex: 10,
                          child: Align(
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: (ok ? _p2 : Colors.redAccent).withOpacity(0.45),
                                ),
                                gradient: LinearGradient(
                                  colors: [
                                    (ok ? _p1 : Colors.redAccent).withOpacity(0.18),
                                    (ok ? _p2 : Colors.redAccent).withOpacity(0.10),
                                  ],
                                ),
                              ),
                              child: Text(
                                "${b.available}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: "Edit",
                          onPressed: () => onEdit(b),
                          icon: const Icon(Icons.edit_rounded, color: Colors.white),
                        ),
                        IconButton(
                          tooltip: "Delete",
                          onPressed: () => onDelete(b),
                          icon: Icon(Icons.delete_rounded, color: Colors.redAccent.withOpacity(0.95)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Tip: Click a row to edit quickly.",
              style: TextStyle(color: _muted.withOpacity(0.75), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row({
    required bool isHeader,
    required String id,
    required String title,
    required String author,
    required String category,
    required String copies,
    required String available,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.black.withOpacity(0.15),
        border: Border.all(color: _stroke.withOpacity(0.65)),
      ),
      child: Row(
        children: [
          Expanded(flex: 12, child: _cell(id, header: isHeader)),
          Expanded(flex: 26, child: _cell(title, header: isHeader)),
          Expanded(flex: 18, child: _cell(author, header: isHeader)),
          Expanded(flex: 16, child: _cell(category, header: isHeader)),
          Expanded(flex: 10, child: _cell(copies, header: isHeader, align: TextAlign.center)),
          Expanded(flex: 10, child: _cell(available, header: isHeader, align: TextAlign.center)),
          const SizedBox(width: 96),
        ],
      ),
    );
  }

  Widget _cell(String text,
      {bool header = false, bool bold = false, TextAlign align = TextAlign.left}) {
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
                child: const Icon(Icons.search_off_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted.withOpacity(0.80), fontWeight: FontWeight.w600),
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
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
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
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController controller;
  final TextInputType keyboard;
  final bool enabled;

  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboard = TextInputType.text,
    this.enabled = true,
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
            enabled: enabled,
            keyboardType: keyboard,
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
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: _stroke.withOpacity(0.45)),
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
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              items: items.map((x) => DropdownMenuItem<String>(value: x, child: Text(x))).toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.expand_more_rounded, color: _muted.withOpacity(0.8), size: 18),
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
              ? LinearGradient(colors: [_p1.withOpacity(0.22), _p2.withOpacity(0.14)])
              : null,
          color: value ? null : _panel.withOpacity(0.65),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            const Text(
              "Available only",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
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
          Text("$label: ", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class SpacerWidget extends StatelessWidget {
  const SpacerWidget({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox(width: 1);
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: onRetry, child: const Text("Retry")),
      ]),
    );
  }
}

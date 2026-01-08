// ignore_for_file: avoid_web_libraries_in_flutter

import 'dart:convert';
import 'dart:typed_data';
import 'dart:html' as html;

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

class AdminReportsScreen extends StatefulWidget {
  final String globalSearchText;

  const AdminReportsScreen({
    super.key,
    required this.globalSearchText,
  });

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  // ===== Theme (matches your Admin Dashboard palette) =====
  static const _panel = Color(0xFF120B1F);
  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  String _range = "7 Days"; // Today, 7 Days, 30 Days
  String _type = "All"; // All, Users, Books, Borrowing
  bool _onlyOverdue = false;

  // Demo rows (you can replace later with API logs)
  final List<_ReportRow> _rows = [
    _ReportRow(
      id: "R-0001",
      type: "Borrowing",
      title: "Borrow approved",
      detail: "BR-0002 approved for client2@mail.com",
      createdAt: DateTime.now().subtract(const Duration(hours: 4)),
      severity: ReportSeverity.info,
    ),
    _ReportRow(
      id: "R-0002",
      type: "Books",
      title: "Book added",
      detail: "B-0004 added to inventory",
      createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      severity: ReportSeverity.success,
    ),
    _ReportRow(
      id: "R-0003",
      type: "Borrowing",
      title: "Overdue detected",
      detail: "BR-0003 is overdue",
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      severity: ReportSeverity.warning,
    ),
    _ReportRow(
      id: "R-0004",
      type: "Users",
      title: "New user registered",
      detail: "client4@mail.com created account",
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
      severity: ReportSeverity.info,
    ),
  ];

  List<String> get _rangeItems => const ["Today", "7 Days", "30 Days"];
  List<String> get _typeItems => const ["All", "Users", "Books", "Borrowing"];

  @override
  Widget build(BuildContext context) {
    final q = widget.globalSearchText.trim().toLowerCase();

    final now = DateTime.now();
    DateTime start;
    if (_range == "Today") {
      start = DateTime(now.year, now.month, now.day);
    } else if (_range == "30 Days") {
      start = now.subtract(const Duration(days: 30));
    } else {
      start = now.subtract(const Duration(days: 7));
    }

    final filtered = _rows.where((r) {
      final inRange = r.createdAt.isAfter(start);
      final typeOk = _type == "All" || r.type == _type;
      final overdueOk = !_onlyOverdue || (r.title.toLowerCase().contains("overdue"));
      final searchOk =
          q.isEmpty || ("${r.id} ${r.type} ${r.title} ${r.detail}".toLowerCase().contains(q));

      return inRange && typeOk && overdueOk && searchOk;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final total = filtered.length;
    final users = filtered.where((x) => x.type == "Users").length;
    final books = filtered.where((x) => x.type == "Books").length;
    final borrows = filtered.where((x) => x.type == "Borrowing").length;
    final warnings = filtered.where((x) => x.severity == ReportSeverity.warning).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PageTitle(
          title: "Reports",
          subtitle: "Review logs, insights, and generate exports",
        ),
        const SizedBox(height: 12),

        _GlassCard(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ChipDropdown(
                value: _range,
                items: _rangeItems,
                icon: Icons.calendar_month_rounded,
                onChanged: (v) => setState(() => _range = v),
              ),
              _ChipDropdown(
                value: _type,
                items: _typeItems,
                icon: Icons.filter_alt_rounded,
                onChanged: (v) => setState(() => _type = v),
              ),
              _ToggleChip(
                label: "Overdue only",
                icon: Icons.warning_rounded,
                value: _onlyOverdue,
                onChanged: (v) => setState(() => _onlyOverdue = v),
              ),

              const SizedBox(width: 6),

              _StatPill(icon: Icons.receipt_long_rounded, label: "Total", value: "$total", a: _p3, b: _p1),
              _StatPill(icon: Icons.people_alt_rounded, label: "Users", value: "$users", a: _p1, b: _p2),
              _StatPill(icon: Icons.menu_book_rounded, label: "Books", value: "$books", a: _p2, b: _p3),
              _StatPill(icon: Icons.assignment_turned_in_rounded, label: "Borrowing", value: "$borrows", a: _p3, b: _p2),
              _StatPill(icon: Icons.warning_rounded, label: "Warnings", value: "$warnings", a: _pink, b: _p1),

              const SpacerWidget(),

              _PrimaryButton(
                label: "Export CSV",
                icon: Icons.table_view_rounded,
                onTap: () => _exportCsv(filtered),
              ),
              _PrimaryButton(
                label: "Export PDF",
                icon: Icons.picture_as_pdf_rounded,
                onTap: () => _exportPdf(filtered),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Expanded(
          child: filtered.isEmpty
              ? const _EmptyState(
                  title: "No reports found",
                  subtitle: "Try changing filters or search keywords.",
                )
              : _ReportList(rows: filtered),
        ),
      ],
    );
  }

  // ================= EXPORTS =================

  void _exportCsv(List<_ReportRow> rows) {
    if (rows.isEmpty) {
      _toast("Nothing to export (empty results).");
      return;
    }

    final headers = <String>["ID", "Type", "Title", "Detail", "Severity", "Created At"];
    final data = <List<dynamic>>[
      headers,
      ...rows.map((r) => [
            r.id,
            r.type,
            r.title,
            r.detail,
            r.severity.name,
            _fmt(r.createdAt),
          ]),
    ];

    final csv = const ListToCsvConverter().convert(data);
    final bytes = Uint8List.fromList(utf8.encode(csv));

    final file = _buildFilename(ext: "csv");
    _downloadBytes(bytes: bytes, filename: file, mime: "text/csv");

    _toast("CSV exported ✅ ($file)");
  }

  Future<void> _exportPdf(List<_ReportRow> rows) async {
    if (rows.isEmpty) {
      _toast("Nothing to export (empty results).");
      return;
    }

    final doc = pw.Document();

    final title = "AsiBook Reports";
    final subtitle = "Range: $_range • Type: $_type • Overdue only: ${_onlyOverdue ? "Yes" : "No"}";
    final headers = <String>["ID", "Type", "Title", "Detail", "Severity", "Created At"];

    final tableData = rows.map((r) {
      return <String>[
        r.id,
        r.type,
        r.title,
        r.detail,
        r.severity.name,
        _fmt(r.createdAt),
      ];
    }).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Text(title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Text(subtitle, style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 12),
          pw.Table.fromTextArray(
            headers: headers,
            data: tableData,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellAlignment: pw.Alignment.centerLeft,
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellHeight: 18,
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final file = _buildFilename(ext: "pdf");
    _downloadBytes(bytes: Uint8List.fromList(bytes), filename: file, mime: "application/pdf");

    _toast("PDF exported ✅ ($file)");
  }

  String _buildFilename({required String ext}) {
    final ts = DateFormat("yyyyMMdd_HHmmss").format(DateTime.now());
    final range = _range.replaceAll(" ", "");
    final type = _type.replaceAll(" ", "");
    final overdue = _onlyOverdue ? "OverdueOnly" : "All";
    return "asibook_reports_${range}_${type}_${overdue}_$ts.$ext";
  }

  void _downloadBytes({
    required Uint8List bytes,
    required String filename,
    required String mime,
  }) {
    final blob = html.Blob([bytes], mime);
    final url = html.Url.createObjectUrlFromBlob(blob);

    final a = html.AnchorElement(href: url)
      ..setAttribute("download", filename)
      ..click();

    html.Url.revokeObjectUrl(url);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  static String _fmt(DateTime d) {
    final y = d.year.toString().padLeft(4, "0");
    final m = d.month.toString().padLeft(2, "0");
    final day = d.day.toString().padLeft(2, "0");
    final hh = d.hour.toString().padLeft(2, "0");
    final mm = d.minute.toString().padLeft(2, "0");
    return "$y-$m-$day $hh:$mm";
  }
}

// ================= LIST UI =================

class _ReportList extends StatelessWidget {
  final List<_ReportRow> rows;

  const _ReportList({required this.rows});

  static const _stroke = Color(0xFF2A1B3D);
  static const _muted = Color(0xFFB8A7D9);

  static const _p1 = Color(0xFF7C3AED);
  static const _p2 = Color(0xFFA855F7);
  static const _p3 = Color(0xFF4F46E5);
  static const _pink = Color(0xFFDB2777);

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: ListView.separated(
        itemCount: rows.length,
        separatorBuilder: (_, __) => Divider(color: _stroke.withOpacity(0.6), height: 12),
        itemBuilder: (context, i) {
          final r = rows[i];

          Color a;
          Color b;
          IconData icon;

          switch (r.severity) {
            case ReportSeverity.success:
              a = _p2;
              b = _p3;
              icon = Icons.check_circle_rounded;
              break;
            case ReportSeverity.warning:
              a = _pink;
              b = _p1;
              icon = Icons.warning_rounded;
              break;
            case ReportSeverity.info:
            default:
              a = _p1;
              b = _p2;
              icon = Icons.info_rounded;
          }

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
                    gradient: LinearGradient(colors: [a.withOpacity(0.9), b.withOpacity(0.9)]),
                  ),
                  child: Icon(icon, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${r.type} • ${r.title}",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.detail,
                        style: TextStyle(color: _muted.withOpacity(0.80), fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "${r.id} • ${_DashboardFmt.fmt(r.createdAt)}",
                        style: TextStyle(color: _muted.withOpacity(0.60), fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardFmt {
  static String fmt(DateTime d) {
    final y = d.year.toString().padLeft(4, "0");
    final m = d.month.toString().padLeft(2, "0");
    final day = d.day.toString().padLeft(2, "0");
    final hh = d.hour.toString().padLeft(2, "0");
    final mm = d.minute.toString().padLeft(2, "0");
    return "$y-$m-$day $hh:$mm";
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
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              items: items
                  .map((x) => DropdownMenuItem<String>(
                        value: x,
                        child: Text(x),
                      ))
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
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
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
          Text(
            "$label: ",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
          ),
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

// ================= DATA MODEL =================

enum ReportSeverity { info, success, warning }

class _ReportRow {
  final String id;
  final String type; // Users, Books, Borrowing
  final String title;
  final String detail;
  final DateTime createdAt;
  final ReportSeverity severity;

  _ReportRow({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    required this.createdAt,
    required this.severity,
  });
}

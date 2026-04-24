import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light),
  );
  await Supabase.initialize(
    url: 'https://bpjnerzlacddgkkhqjdz.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJwam5lcnpsYWNkZGdra2hxamR6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM1NDc0MDEsImV4cCI6MjA4OTEyMzQwMX0.whoehM-eue7KeB9_q2LPq5-AgPLSy3v58zXTF4UEfoU',
  );
  runApp(const ClubMindApp());
}

final supabase = Supabase.instance.client;

// ── THEME COLORS ──────────────────────────────────────────────
const kBg0     = Color(0xFF050505);
const kBg1     = Color(0xFF0C0C0C);
const kBg2     = Color(0xFF141414);
const kBg3     = Color(0xFF1C1C1C);
const kBorder  = Color(0xFF1F1F1F);
const kBorder2 = Color(0xFF2A2A2A);
const kText1   = Color(0xFFF0EBE0);
const kText2   = Color(0xFF6A6A6A);
const kText3   = Color(0xFF333333);
const kGold    = Color(0xFFC8A96E);
const kGoldDim = Color(0xFF3D3020);
const kGreen   = Color(0xFF3D9970);
const kBlue    = Color(0xFF3D7AB5);
const kPurple  = Color(0xFF7C5CBF);
const kOrange  = Color(0xFFB57A3D);
const kRed     = Color(0xFFB54040);

// ── SESSION STORAGE ───────────────────────────────────────────
class _Session {
  static const _clubId   = 'clubId';
  static const _memberId = 'memberId';
  static const _clubName = 'clubName';
  static const _clubCode = 'clubCode';
  static const _isLead   = 'isLead';
  static const _myName   = 'myName';

  static Future<void> save({required String clubId, required String memberId, required String clubName, required String clubCode, required bool isLead, required String myName}) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_clubId, clubId); await p.setString(_memberId, memberId);
    await p.setString(_clubName, clubName); await p.setString(_clubCode, clubCode);
    await p.setBool(_isLead, isLead); await p.setString(_myName, myName);
  }

  static Future<Map<String, dynamic>?> load() async {
    final p = await SharedPreferences.getInstance();
    final clubId = p.getString(_clubId); if (clubId == null) return null;
    return {'clubId': clubId, 'memberId': p.getString(_memberId) ?? '', 'clubName': p.getString(_clubName) ?? '', 'clubCode': p.getString(_clubCode) ?? '', 'isLead': p.getBool(_isLead) ?? false, 'myName': p.getString(_myName) ?? ''};
  }

  static Future<void> clear() async { final p = await SharedPreferences.getInstance(); await p.clear(); }
}

const typeColors = {
  'vendor': kBlue, 'sponsor': kGreen, 'lesson': kGold, 'decision': kPurple,
  'link': kBlue, 'contact': kGreen, 'email': kGold, 'file': kPurple,
  'image': kOrange, 'event': kOrange, 'note': kText3,
};

const typeLabels = {
  'vendor': 'Vendor', 'sponsor': 'Sponsor', 'lesson': 'Lesson', 'decision': 'Decision',
  'link': 'Link', 'contact': 'Contact', 'email': 'Email', 'file': 'File',
  'image': 'Image', 'event': 'Event', 'note': 'Note',
};

// ── PDF GENERATOR ─────────────────────────────────────────────
class _PdfGenerator {
  static Future<Uint8List> generateHandover({
    required String clubName,
    required String clubCode,
    required Map<String, List<Map>> grouped,
    required Map<String, List<Map>> byYear,
    String? aiSummary,
  }) async {
    final pdf = pw.Document();

    const headerColor = PdfColor.fromInt(0xFFC8A96E);
    const bgColor     = PdfColor.fromInt(0xFF1C1C1C);
    const textDark    = PdfColor.fromInt(0xFF111111);
    const textMuted   = PdfColor.fromInt(0xFF555555);
    const divColor    = PdfColor.fromInt(0xFFDDDDDD);
    const goldColor   = PdfColor.fromInt(0xFFC8A96E);

    final allEntries = grouped.entries.toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => pw.Column(children: [
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('CLUBMIND', style: pw.TextStyle(fontSize: 8, color: textMuted, letterSpacing: 3)),
              pw.SizedBox(height: 4),
              pw.Text(clubName, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: textDark)),
              pw.Text('Handover Report · CODE: $clubCode', style: pw.TextStyle(fontSize: 9, color: textMuted)),
            ]),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Text('FOR NEXT BATCH', style: pw.TextStyle(fontSize: 8, color: textMuted, letterSpacing: 2)),
              pw.SizedBox(height: 4),
              pw.Text('${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', style: pw.TextStyle(fontSize: 12, color: textDark)),
            ]),
          ]),
          pw.SizedBox(height: 8),
          pw.Divider(color: divColor, thickness: 0.5),
          pw.SizedBox(height: 4),
        ]),
        footer: (ctx) => pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('$clubName — ClubMind Handover Report', style: pw.TextStyle(fontSize: 8, color: textMuted)),
          pw.Text('Page ${ctx.pageNumber} of ${ctx.pagesCount}', style: pw.TextStyle(fontSize: 8, color: textMuted)),
        ]),
        build: (ctx) {
          final widgets = <pw.Widget>[];
          final total = grouped.values.fold(0, (sum, list) => sum + list.length);

          // ── STATS SUMMARY ──
          widgets.add(pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF8F4ED), borderRadius: pw.BorderRadius.circular(8), border: pw.Border.all(color: PdfColor.fromInt(0xFFE8D9B8), width: 0.5)),
            child: pw.Row(children: [
              pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('KNOWLEDGE SUMMARY', style: pw.TextStyle(fontSize: 8, color: textMuted, letterSpacing: 2)),
                pw.SizedBox(height: 6),
                pw.Text('$total total entries across ${grouped.length} categories', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: textDark)),
                pw.Text('Spanning ${byYear.length} year(s): ${byYear.keys.toList().reversed.join(', ')}', style: pw.TextStyle(fontSize: 9, color: textMuted)),
              ])),
              ...grouped.entries.map((e) => pw.Container(
                margin: const pw.EdgeInsets.only(left: 16),
                child: pw.Column(children: [
                  pw.Text('${e.value.length}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: textDark)),
                  pw.Text((typeLabels[e.key] ?? e.key).toUpperCase(), style: pw.TextStyle(fontSize: 7, color: textMuted)),
                ]),
              )),
            ]),
          ));
          widgets.add(pw.SizedBox(height: 16));

          // ── AI ANALYSIS SECTION ──
          if (aiSummary != null && aiSummary.isNotEmpty) {
            widgets.add(pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFFFFBF0), borderRadius: pw.BorderRadius.circular(8), border: pw.Border.all(color: goldColor, width: 0.5)),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Row(children: [
                  pw.Container(width: 3, height: 12, color: goldColor),
                  pw.SizedBox(width: 8),
                  pw.Text('AI-GENERATED ANALYSIS', style: pw.TextStyle(fontSize: 8, color: goldColor, letterSpacing: 2, fontWeight: pw.FontWeight.bold)),
                ]),
                pw.SizedBox(height: 8),
                pw.Text(aiSummary, style: pw.TextStyle(fontSize: 10, color: textDark, lineSpacing: 4)),
              ]),
            ));
            widgets.add(pw.SizedBox(height: 20));
          }

          // ── YEAR-WISE SECTIONS ──
          for (final yearEntry in byYear.entries.toList().reversed) {
            final year = yearEntry.key;
            final yearEntries = yearEntry.value;

            // Year header
            widgets.add(pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: pw.BoxDecoration(color: bgColor, borderRadius: pw.BorderRadius.circular(6)),
              child: pw.Row(children: [
                pw.Container(width: 3, height: 16, color: goldColor),
                pw.SizedBox(width: 10),
                pw.Text(year, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                pw.SizedBox(width: 8),
                pw.Text('${yearEntries.length} entries', style: pw.TextStyle(fontSize: 9, color: PdfColor.fromInt(0xFFAAAAAA))),
              ]),
            ));
            widgets.add(pw.SizedBox(height: 10));

            // Group by type within year
            final byType = <String, List<Map>>{};
            for (final e in yearEntries) { final t = e['type'] ?? 'note'; byType.putIfAbsent(t, () => []).add(e); }

            for (final typeEntry in byType.entries) {
              final type = typeEntry.key;
              final items = typeEntry.value;
              final label = typeLabels[type] ?? type;

              widgets.add(pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFF2A2A2A)),
                child: pw.Row(children: [
                  pw.Container(width: 3, height: 12, color: headerColor),
                  pw.SizedBox(width: 8),
                  pw.Text('${label.toUpperCase()}S (${items.length})', style: pw.TextStyle(fontSize: 9, color: PdfColors.white, letterSpacing: 1)),
                ]),
              ));

              for (int i = 0; i < items.length; i++) {
                final e = items[i];
                final meta = e['metadata'] as Map? ?? {};
                final memberMap = e['members'] as Map? ?? {};
                final addedBy = memberMap['display_name'] ?? 'Unknown';
                final entryDate = e['created_at'] != null ? '${DateTime.parse(e['created_at']).day}/${DateTime.parse(e['created_at']).month}/$year' : '';

                widgets.add(pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(color: PdfColors.white, border: pw.Border.all(color: divColor, width: 0.5)),
                  child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                      pw.Expanded(child: pw.Text(e['title'] ?? e['body'] ?? '—', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: textDark))),
                      pw.Text('by $addedBy${entryDate.isNotEmpty ? ' · $entryDate' : ''}', style: pw.TextStyle(fontSize: 8, color: textMuted)),
                    ]),
                    if ((e['body'] ?? '').isNotEmpty) ...[pw.SizedBox(height: 3), pw.Text(e['body'], style: pw.TextStyle(fontSize: 9, color: textMuted))],
                    if (meta['phone'] != null) _pdfMetaRow('Phone', meta['phone']),
                    if (meta['email'] != null) _pdfMetaRow('Email', meta['email']),
                    if (meta['to']    != null) _pdfMetaRow('To', meta['to']),
                    if (meta['date']  != null) _pdfMetaRow('Date', '${meta['date']}${meta['time'] != null ? ' · ${meta['time']}' : ''}'),
                    if (meta['url']   != null) ...[
                      pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFFF0F4FF), borderRadius: pw.BorderRadius.circular(4), border: pw.Border.all(color: PdfColor.fromInt(0xFFBBCCEE), width: 0.5)),
                        child: pw.Row(children: [
                          pw.Text(meta['filename'] != null ? 'FILE: ${meta['filename']}' : 'LINK:', style: pw.TextStyle(fontSize: 8, color: PdfColor.fromInt(0xFF3355AA))),
                          pw.SizedBox(width: 6),
                          pw.Expanded(child: pw.Text(meta['url'], style: pw.TextStyle(fontSize: 8, color: PdfColor.fromInt(0xFF3355AA), decoration: pw.TextDecoration.underline))),
                        ]),
                      ),
                    ],
                  ]),
                ));
              }
              widgets.add(pw.SizedBox(height: 12));
            }
            widgets.add(pw.SizedBox(height: 8));
          }

          widgets.add(pw.Divider(color: divColor, thickness: 0.5));
          widgets.add(pw.SizedBox(height: 8));
          widgets.add(pw.Text('This report was auto-generated by ClubMind — Institutional Memory for College Clubs.', style: pw.TextStyle(fontSize: 8, color: textMuted, fontStyle: pw.FontStyle.italic)));

          return widgets;
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _pdfMetaRow(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 2),
    child: pw.Row(children: [
      pw.Text('$label: ', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF444444))),
      pw.Text(value, style: pw.TextStyle(fontSize: 8, color: PdfColor.fromInt(0xFF555555))),
    ]),
  );
}

// ── PDF PREVIEW SCREEN ────────────────────────────────────────
class _PdfPreviewScreen extends StatefulWidget {
  final Uint8List pdfBytes;
  final String clubName;
  final String? aiSummary;
  final Map<String, List<Map>> byYear;
  final Map<String, List<Map>> grouped;
  const _PdfPreviewScreen({required this.pdfBytes, required this.clubName, this.aiSummary, this.byYear = const {}, this.grouped = const {}});
  @override State<_PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<_PdfPreviewScreen> {
  bool _saving = false;
  String? _savedPath;

  Future<void> _saveToDevice() async {
    setState(() => _saving = true);
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = '${widget.clubName.replaceAll(' ', '_')}_Handover_$timestamp.pdf';
      // Save to Downloads folder on Android
      final dir = Directory('/storage/emulated/0/Download');
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(widget.pdfBytes);
      setState(() { _savedPath = file.path; _saving = false; });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('PDF saved to Downloads!\n$filename', style: const TextStyle(fontSize: 11)),
        backgroundColor: const Color(0xFF1A3A1A), duration: const Duration(seconds: 5),
      ));
    } catch (e) {
      // Fallback to app documents directory
      try {
        final dir = await getApplicationDocumentsDirectory();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final filename = '${widget.clubName.replaceAll(' ', '_')}_Handover_$timestamp.pdf';
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(widget.pdfBytes);
        setState(() { _savedPath = file.path; _saving = false; });
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Saved to app storage:\n${file.path}', style: const TextStyle(fontSize: 11)),
          backgroundColor: const Color(0xFF1A3A1A), duration: const Duration(seconds: 5),
        ));
      } catch (e2) {
        setState(() => _saving = false);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Save failed: $e2'), backgroundColor: Colors.redAccent,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.grouped.values.fold(0, (s, l) => s + l.length);
    final years = widget.byYear.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      backgroundColor: kBg0,
      appBar: _darkAppBar('${widget.clubName} — Report'),
      body: Column(children: [
        // ── Top action bar ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(color: kBg1, border: Border(bottom: BorderSide(color: kBorder))),
          child: Row(children: [
            const Icon(Icons.picture_as_pdf_outlined, color: kGold, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Report Ready', style: TextStyle(fontSize: 13, color: kText1, fontWeight: FontWeight.w500)),
              Text('${(widget.pdfBytes.length / 1024).toStringAsFixed(1)} KB · $total entries · ${years.length} year(s)', style: const TextStyle(fontSize: 10, color: kText2)),
            ])),
            GestureDetector(
              onTap: _saving ? null : _saveToDevice,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(color: _saving ? kGold.withOpacity(.4) : kGold, borderRadius: BorderRadius.circular(10)),
                child: _saving
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_savedPath != null ? Icons.check_circle_outline : Icons.download_rounded, size: 14, color: Colors.black),
                  const SizedBox(width: 5),
                  Text(_savedPath != null ? 'Saved!' : 'Save PDF', style: const TextStyle(fontSize: 12, color: Colors.black, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ]),
        ),

        // ── Preview content ──
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // AI Summary preview box
          if (widget.aiSummary != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: kGold.withOpacity(.05), border: Border.all(color: kGold.withOpacity(.25)), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.auto_awesome_outlined, size: 12, color: kGold), SizedBox(width: 6), Text('AI SUMMARY IN PDF', style: TextStyle(fontSize: 9, color: kGold, letterSpacing: 1.5, fontWeight: FontWeight.w600))]),
                const SizedBox(height: 8),
                Text(widget.aiSummary!, style: const TextStyle(fontSize: 12, color: kText2, height: 1.6)),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // Stats row
          Row(children: [
            _previewStat('$total', 'Total Entries'),
            const SizedBox(width: 8),
            _previewStat('${widget.grouped.length}', 'Categories'),
            const SizedBox(width: 8),
            _previewStat('${years.length}', 'Years'),
          ]),
          const SizedBox(height: 12),

          // Year-wise breakdown preview
          const Text('YEAR-WISE BREAKDOWN IN PDF', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          ...years.map((year) {
            final entries = widget.byYear[year] ?? [];
            final byType = <String, int>{};
            for (final e in entries) { final t = e['type'] ?? 'note'; byType[t] = (byType[t] ?? 0) + 1; }
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(10)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 3, height: 14, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(width: 8),
                  Text(year, style: const TextStyle(fontSize: 13, color: kGold, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text('${entries.length} entries', style: const TextStyle(fontSize: 10, color: kText3)),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: byType.entries.map((e) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: (typeColors[e.key] ?? kText3).withOpacity(.1), border: Border.all(color: (typeColors[e.key] ?? kText3).withOpacity(.25)), borderRadius: BorderRadius.circular(20)),
                  child: Text('${typeLabels[e.key] ?? e.key}: ${e.value}', style: TextStyle(fontSize: 9, color: typeColors[e.key] ?? kText3)),
                )).toList()),
              ]),
            );
          }),

          const SizedBox(height: 12),
          // What's in the PDF
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('PDF CONTENTS', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              for (final item in [
                '✓ AI-generated handover analysis',
                '✓ Year-wise entry breakdown',
                '✓ All entries grouped by type per year',
                '✓ Contact details, phone & email',
                '✓ Clickable URLs for all links & files',
                '✓ Event dates and venues',
                '✓ Who added each entry + date',
                '✓ Page numbers and club branding',
              ]) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text(item, style: const TextStyle(fontSize: 11, color: kText2))),
            ]),
          ),

          if (_savedPath != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kGreen.withOpacity(.05), border: Border.all(color: kGreen.withOpacity(.2)), borderRadius: BorderRadius.circular(10)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.check_circle_outline, size: 13, color: kGreen), SizedBox(width: 6), Text('SAVED TO DEVICE', style: TextStyle(fontSize: 9, color: kGreen, letterSpacing: 1.2, fontWeight: FontWeight.w600))]),
                const SizedBox(height: 6),
                Text(_savedPath!, style: const TextStyle(fontSize: 10, color: kText3)),
              ]),
            ),
          ],
          const SizedBox(height: 20),
        ]))),
      ]),
    );
  }

  Widget _previewStat(String val, String label) => Expanded(child: Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(10)),
    child: Column(children: [Text(val, style: const TextStyle(fontSize: 18, color: kText1, fontWeight: FontWeight.w600)), Text(label, style: const TextStyle(fontSize: 8, color: kText3))]),
  ));
}

// ── FILE PREVIEW SCREEN ───────────────────────────────────────
class _FilePreviewScreen extends StatelessWidget {
  final String url;
  final String filename;
  final String? filesize;

  const _FilePreviewScreen({required this.url, required this.filename, this.filesize});

  String get _ext => filename.contains('.') ? filename.split('.').last.toLowerCase() : '';

  bool get _isImage => ['png', 'jpg', 'jpeg', 'gif', 'webp'].contains(_ext);
  bool get _isPdf   => _ext == 'pdf';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg0,
      appBar: _darkAppBar(filename),
      body: Column(children: [
        // File info bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: kBg1,
          child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(color: kPurple.withOpacity(.15), borderRadius: BorderRadius.circular(8)),
                child: Center(child: Text(_ext.toUpperCase(), style: const TextStyle(fontSize: 9, color: kPurple, fontWeight: FontWeight.w700)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(filename, style: const TextStyle(fontSize: 13, color: kText1, fontWeight: FontWeight.w400), overflow: TextOverflow.ellipsis),
              if (filesize != null) Text(filesize!, style: const TextStyle(fontSize: 10, color: kText2)),
            ])),
            const SizedBox(width: 8),
            // Copy URL button
            GestureDetector(
              onTap: () { Clipboard.setData(ClipboardData(text: url)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('URL copied! Open in browser to download $filename'), backgroundColor: kBg2, duration: const Duration(seconds: 4))); },
              child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(8)),
                  child: const Row(children: [Icon(Icons.copy_rounded, size: 14, color: Colors.black), SizedBox(width: 4), Text('Copy URL', style: TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.w600))])),
            ),
          ]),
        ),
        // Preview area
        Expanded(
          child: _isImage
              ? InteractiveViewer(
            minScale: 0.5, maxScale: 4.0,
            child: Center(child: Image.network(url, fit: BoxFit.contain,
                loadingBuilder: (_, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5)),
                errorBuilder: (_, _, _) => _noPreview(context))),
          )
              : _noPreview(context),
        ),
        // URL display bar
        Container(
          padding: const EdgeInsets.all(12),
          color: kBg2,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('FILE URL', style: TextStyle(fontSize: 8, color: kText3, letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Text(url, style: const TextStyle(fontSize: 9, color: kBlue, decoration: TextDecoration.underline, decorationColor: kBlue), overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
    );
  }

  Widget _noPreview(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 80, height: 80, decoration: BoxDecoration(color: kPurple.withOpacity(.1), borderRadius: BorderRadius.circular(16)),
        child: Center(child: Text(_ext.toUpperCase(), style: const TextStyle(fontSize: 16, color: kPurple, fontWeight: FontWeight.w700)))),
    const SizedBox(height: 16),
    Text(filename, style: const TextStyle(fontSize: 14, color: kText1, fontWeight: FontWeight.w400), textAlign: TextAlign.center),
    const SizedBox(height: 8),
    Text(_isPdf ? 'PDF preview not available in app.\nCopy URL to open in browser.' : 'Preview not available for .$_ext files.\nCopy URL to open or download.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kText2, height: 1.5)),
    const SizedBox(height: 24),
    GestureDetector(
      onTap: () { Clipboard.setData(ClipboardData(text: url)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('URL copied! Paste in browser to open the file.'), backgroundColor: kBg2)); },
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), decoration: BoxDecoration(color: kPurple, borderRadius: BorderRadius.circular(10)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.open_in_browser_rounded, size: 16, color: Colors.white), SizedBox(width: 8), Text('Copy link to open', style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500))])),
    ),
  ]));
}

// ── APP ────────────────────────────────────────────────────────
class ClubMindApp extends StatelessWidget {
  const ClubMindApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ClubMind', debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: kBg0, colorScheme: const ColorScheme.dark(primary: kGold, surface: kBg1), fontFamily: 'Inter', useMaterial3: true),
      home: const WelcomeScreen(),
    );
  }
}

// ── WELCOME ────────────────────────────────────────────────────
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _spin;

  @override
  void initState() { super.initState(); _spin = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat(); _checkSession(); }

  Future<void> _checkSession() async {
    final session = await _Session.load();
    if (session != null && mounted) {
      try {
        final m = await supabase.from('members').select('status,is_lead').eq('id', session['memberId']).single();
        final status = m['status'] ?? 'approved';
        if (status == 'approved') { Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainShell(clubId: session['clubId'], memberId: session['memberId'], clubName: session['clubName'], clubCode: session['clubCode'], isLead: m['is_lead'] ?? session['isLead'], myName: session['myName']))); }
        else if (status == 'pending') { Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PendingApprovalScreen(memberName: session['myName'], clubName: session['clubName'], memberId: session['memberId'], clubId: session['clubId'], clubCode: session['clubCode']))); }
        else { await _Session.clear(); }
      } catch (_) { await _Session.clear(); }
    }
  }

  @override void dispose() { _spin.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Expanded(child: SingleChildScrollView(child: Column(children: [
        const SizedBox(height: 48),
        RotationTransition(turns: _spin, child: SizedBox(width: 80, height: 80, child: CustomPaint(painter: _LogoPainter()))),
        const SizedBox(height: 24),
        const Text('INSTITUTIONAL MEMORY', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w300, color: kText2, letterSpacing: 5)),
        const SizedBox(height: 14),
        RichText(text: const TextSpan(style: TextStyle(fontSize: 38, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -1, height: 1.1), children: [TextSpan(text: 'Club'), TextSpan(text: 'Mind', style: TextStyle(color: kGold, fontWeight: FontWeight.w400))])),
        const SizedBox(height: 8),
        const Text('Knowledge that outlives every\nleadership transition. Forever.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: kText2, height: 1.7)),
        const SizedBox(height: 28),
        Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
          for (final t in ['Links', 'Contacts', 'Files', 'Images', 'AI memory', 'Handover'])
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(20)), child: Text(t, style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: .8))),
        ]),
        const SizedBox(height: 40),
      ]))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 32), child: Column(children: [
        _GoldButton(label: 'Create club workspace', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateClubScreen()))),
        const SizedBox(height: 10),
        Row(children: [const Expanded(child: Divider(color: kBorder)), const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('OR', style: TextStyle(fontSize: 10, color: kText3, letterSpacing: 2))), const Expanded(child: Divider(color: kBorder))]),
        const SizedBox(height: 10),
        _GhostButton(label: 'Join with invite code', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JoinClubScreen()))),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeadLoginScreen())),
          child: Container(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16), decoration: BoxDecoration(color: kGold.withOpacity(.04), border: Border.all(color: kGold.withOpacity(.15)), borderRadius: BorderRadius.circular(12)),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.admin_panel_settings_outlined, size: 14, color: kGold), SizedBox(width: 8), Text('Already a lead? Sign back in', style: TextStyle(fontSize: 12, color: kGold, letterSpacing: .2)), SizedBox(width: 4), Icon(Icons.arrow_forward_ios_rounded, size: 10, color: kGold)])),
        ),
      ])),
    ])));
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    paint.color = kGold.withOpacity(.08); paint.strokeWidth = 1; canvas.drawCircle(c, 38, paint);
    paint.color = kGold.withOpacity(.9); paint.strokeWidth = 1.2;
    canvas.drawArc(Rect.fromCircle(center: c, radius: 36), -1.5708, 1.5708, false, paint);
    final dotPaint = Paint()..color = kGold..style = PaintingStyle.fill;
    canvas.drawCircle(c, 2.5, dotPaint); dotPaint.color = kGold.withOpacity(.8);
    canvas.drawCircle(Offset(c.dx, c.dy - 20), 2, dotPaint);
  }
  @override bool shouldRepaint(_) => false;
}

// ── CREATE CLUB ────────────────────────────────────────────────
class CreateClubScreen extends StatefulWidget {
  const CreateClubScreen({super.key});
  @override State<CreateClubScreen> createState() => _CreateClubScreenState();
}

class _CreateClubScreenState extends State<CreateClubScreen> {
  final _nameCtrl = TextEditingController(); final _leadCtrl = TextEditingController();
  final _passCtrl = TextEditingController(); final _emailCtrl = TextEditingController(); final _phoneCtrl = TextEditingController();
  bool _loading = false; String? _error;

  Future<void> _create() async {
    if (_nameCtrl.text.isEmpty || _leadCtrl.text.isEmpty || _passCtrl.text.isEmpty) { setState(() => _error = 'Club name, your name and password are required.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final code = List.generate(6, (_) => chars[Random().nextInt(chars.length)]).join();
      final club = await supabase.from('clubs').insert({'name': _nameCtrl.text.trim(), 'code': code, 'password_hash': _passCtrl.text}).select().single();
      final member = await supabase.from('members').insert({'club_id': club['id'], 'display_name': _leadCtrl.text.trim(), 'is_lead': true, 'status': 'approved', 'email': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(), 'phone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim()}).select().single();
      await supabase.from('clubs').update({'lead_member_id': member['id']}).eq('id', club['id']);
      await _Session.save(clubId: club['id'], memberId: member['id'], clubName: club['name'], clubCode: code, isLead: true, myName: _leadCtrl.text.trim());
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainShell(clubId: club['id'], memberId: member['id'], clubName: club['name'], clubCode: code, isLead: true, myName: _leadCtrl.text.trim())));
    } catch (e) { setState(() { _error = 'Could not create club. Try again.'; _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, appBar: _darkAppBar('Create your club'),
        body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text("You'll become the club lead and receive a unique invite code.", style: TextStyle(fontSize: 12, color: kText2, height: 1.6)),
          const SizedBox(height: 24),
          _DarkInput(label: 'Club name', hint: 'e.g. Photography Society', controller: _nameCtrl),
          const SizedBox(height: 14), _DarkInput(label: 'Your name', hint: 'Your display name', controller: _leadCtrl),
          const SizedBox(height: 14), _DarkInput(label: 'Password', hint: 'Protect your club', controller: _passCtrl, obscure: true),
          const SizedBox(height: 14), _DarkInput(label: 'Email (for password recovery)', hint: 'your@email.com', controller: _emailCtrl),
          const SizedBox(height: 14), _DarkInput(label: 'Phone (for password recovery)', hint: '+91 98765 43210', controller: _phoneCtrl),
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kGold.withOpacity(.04), border: Border.all(color: kGold.withOpacity(.12)), borderRadius: BorderRadius.circular(10)),
              child: const Text('You will receive a unique 6-character Club Code to share with members.', style: TextStyle(fontSize: 11, color: kGold, height: 1.5))),
          if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12))],
          const SizedBox(height: 24),
          _GoldButton(label: _loading ? 'Creating...' : 'Create club workspace', onTap: _loading ? null : _create),
        ])));
  }
}

// ── JOIN CLUB ──────────────────────────────────────────────────
class JoinClubScreen extends StatefulWidget {
  const JoinClubScreen({super.key});
  @override State<JoinClubScreen> createState() => _JoinClubScreenState();
}

class _JoinClubScreenState extends State<JoinClubScreen> {
  final _codeCtrl = TextEditingController(); final _nameCtrl = TextEditingController();
  bool _loading = false; String? _error; Map? _found;

  Future<void> _checkCode(String v) async {
    if (v.length != 6) { setState(() => _found = null); return; }
    final r = await supabase.from('clubs').select('id,name').eq('code', v.toUpperCase()).maybeSingle();
    setState(() => _found = r);
  }

  Future<void> _join() async {
    if (_codeCtrl.text.length != 6 || _nameCtrl.text.isEmpty) { setState(() => _error = 'Fill all fields.'); return; }
    if (_found == null) { setState(() => _error = 'Club not found.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      final existing = await supabase.from('members').select().eq('club_id', _found!['id']).eq('display_name', _nameCtrl.text.trim()).maybeSingle();
      if (existing != null) {
        final status = existing['status'] ?? 'approved';
        if (status == 'pending') { if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PendingApprovalScreen(memberName: _nameCtrl.text.trim(), clubName: _found!['name'], memberId: existing['id'], clubId: _found!['id'], clubCode: _codeCtrl.text.toUpperCase()))); return; }
        else if (status == 'approved') { await _Session.save(clubId: _found!['id'], memberId: existing['id'], clubName: _found!['name'], clubCode: _codeCtrl.text.toUpperCase(), isLead: existing['is_lead'] ?? false, myName: _nameCtrl.text.trim()); if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainShell(clubId: _found!['id'], memberId: existing['id'], clubName: _found!['name'], clubCode: _codeCtrl.text.toUpperCase(), isLead: existing['is_lead'] ?? false, myName: _nameCtrl.text.trim()))); return; }
      }
      final member = await supabase.from('members').insert({'club_id': _found!['id'], 'display_name': _nameCtrl.text.trim(), 'is_lead': false, 'status': 'pending'}).select().single();
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PendingApprovalScreen(memberName: _nameCtrl.text.trim(), clubName: _found!['name'], memberId: member['id'], clubId: _found!['id'], clubCode: _codeCtrl.text.toUpperCase())));
    } catch (e) { setState(() { _error = 'Could not join. Try again.'; _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, appBar: _darkAppBar('Join a club'),
        body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Enter the 6-character code your club lead shared.', style: TextStyle(fontSize: 12, color: kText2, height: 1.6)),
          const SizedBox(height: 24),
          const Text('CLUB CODE', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextField(controller: _codeCtrl, maxLength: 6, textCapitalization: TextCapitalization.characters, onChanged: _checkCode,
              style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w500, color: kGold, fontFamily: 'monospace'),
              decoration: InputDecoration(counterText: '', hintText: 'PHX4A2', hintStyle: const TextStyle(color: kText3, fontSize: 24, letterSpacing: 8), filled: true, fillColor: kBg1,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kGold)))),
          if (_found != null) ...[const SizedBox(height: 10), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: kGreen.withOpacity(.06), border: Border.all(color: kGreen.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.check_circle_outline, color: kGreen, size: 14), const SizedBox(width: 8), Text('${_found!['name']} — club found', style: const TextStyle(color: kGreen, fontSize: 11))]))],
          const SizedBox(height: 14), _DarkInput(label: 'Your name', hint: 'How members will see you', controller: _nameCtrl),
          const SizedBox(height: 8),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kGold.withOpacity(.04), border: Border.all(color: kGold.withOpacity(.1)), borderRadius: BorderRadius.circular(8)), child: const Row(children: [Icon(Icons.info_outline, size: 12, color: kGold), SizedBox(width: 8), Expanded(child: Text('Your request will be sent to the club lead for approval.', style: TextStyle(fontSize: 10, color: kGold, height: 1.4)))])),
          if (_error != null) ...[const SizedBox(height: 10), Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12))],
          const SizedBox(height: 24),
          _GoldButton(label: _loading ? 'Sending request...' : 'Request to join', onTap: _loading ? null : _join),
        ])));
  }
}

// ── LEAD LOGIN ─────────────────────────────────────────────────
class LeadLoginScreen extends StatefulWidget {
  const LeadLoginScreen({super.key});
  @override State<LeadLoginScreen> createState() => _LeadLoginScreenState();
}

class _LeadLoginScreenState extends State<LeadLoginScreen> {
  final _codeCtrl = TextEditingController(); final _passCtrl = TextEditingController();
  bool _loading = false; String? _error; Map? _found;

  Future<void> _checkCode(String v) async {
    if (v.length != 6) { setState(() => _found = null); return; }
    final r = await supabase.from('clubs').select('id,name,password_hash,lead_member_id').eq('code', v.toUpperCase()).maybeSingle();
    setState(() => _found = r);
  }

  Future<void> _login() async {
    if (_codeCtrl.text.length != 6) { setState(() => _error = 'Enter your club code.'); return; }
    if (_passCtrl.text.isEmpty) { setState(() => _error = 'Enter your password.'); return; }
    if (_found == null) { setState(() => _error = 'Club not found.'); return; }
    if (_found!['password_hash'] != _passCtrl.text) { setState(() => _error = 'Incorrect password.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      final leadId = _found!['lead_member_id']; if (leadId == null) throw Exception('No lead');
      final member = await supabase.from('members').select().eq('id', leadId).single();
      await _Session.save(clubId: _found!['id'], memberId: member['id'], clubName: _found!['name'], clubCode: _codeCtrl.text.toUpperCase(), isLead: true, myName: member['display_name'] ?? 'Lead');
      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainShell(clubId: _found!['id'], memberId: member['id'], clubName: _found!['name'], clubCode: _codeCtrl.text.toUpperCase(), isLead: true, myName: member['display_name'] ?? 'Lead')));
    } catch (e) { setState(() { _error = 'Login failed. Try again.'; _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, appBar: _darkAppBar('Lead sign in'),
        body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kGold.withOpacity(.04), border: Border.all(color: kGold.withOpacity(.15)), borderRadius: BorderRadius.circular(12)),
              child: const Row(children: [Icon(Icons.admin_panel_settings_outlined, size: 18, color: kGold), SizedBox(width: 12), Expanded(child: Text('Sign back in as the club lead using your club code and password.', style: TextStyle(fontSize: 11, color: kText2, height: 1.5)))])),
          const SizedBox(height: 28),
          const Text('CLUB CODE', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextField(controller: _codeCtrl, maxLength: 6, textCapitalization: TextCapitalization.characters, onChanged: _checkCode,
              style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w500, color: kGold, fontFamily: 'monospace'),
              decoration: InputDecoration(counterText: '', hintText: 'PHX4A2', hintStyle: const TextStyle(color: kText3, fontSize: 24, letterSpacing: 8), filled: true, fillColor: kBg1,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kGold)))),
          if (_found != null) ...[const SizedBox(height: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: kGreen.withOpacity(.06), border: Border.all(color: kGreen.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.check_circle_outline, color: kGreen, size: 14), const SizedBox(width: 8), Text('${_found!['name']} — found', style: const TextStyle(color: kGreen, fontSize: 11))]))],
          const SizedBox(height: 14), _DarkInput(label: 'Password', hint: 'Your club password', controller: _passCtrl, obscure: true),
          if (_error != null) ...[const SizedBox(height: 10), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: kRed.withOpacity(.06), border: Border.all(color: kRed.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.error_outline, size: 13, color: kRed), const SizedBox(width: 8), Text(_error!, style: const TextStyle(color: kRed, fontSize: 12))]))],
          const SizedBox(height: 24),
          _GoldButton(label: _loading ? 'Signing in...' : 'Sign in as lead', onTap: _loading ? null : _login),
          const SizedBox(height: 16),
          GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
              child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(border: Border.all(color: kBorder2), borderRadius: BorderRadius.circular(12)),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.lock_reset_outlined, size: 14, color: kText2), SizedBox(width: 8), Text('Forgot password? Reset via email or phone', style: TextStyle(fontSize: 12, color: kText2))]))),
        ])));
  }
}

// ── FORGOT PASSWORD ────────────────────────────────────────────
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _codeCtrl = TextEditingController(); final _contactCtrl = TextEditingController();
  final _otpCtrl = TextEditingController(); final _newPassCtrl = TextEditingController();
  bool _loading = false; String? _error; String? _success;
  bool _otpSent = false; bool _otpVerified = false;
  Map? _club; String? _generatedOtp;

  Future<void> _checkCode(String v) async {
    if (v.length != 6) { setState(() => _club = null); return; }
    final r = await supabase.from('clubs').select('id,name,lead_member_id').eq('code', v.toUpperCase()).maybeSingle();
    setState(() => _club = r);
  }

  Future<void> _sendOtp() async {
    if (_club == null) { setState(() => _error = 'Enter a valid club code first.'); return; }
    if (_contactCtrl.text.isEmpty) { setState(() => _error = 'Enter your email or phone number.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      final leadId = _club!['lead_member_id'];
      final member = await supabase.from('members').select('email,phone').eq('id', leadId).single();
      final contact = _contactCtrl.text.trim().toLowerCase();
      final memberEmail = (member['email'] ?? '').toString().toLowerCase();
      final memberPhone = (member['phone'] ?? '').toString();
      if (contact != memberEmail && contact != memberPhone) { setState(() { _error = 'This email/phone is not registered for this club lead.'; _loading = false; }); return; }
      _generatedOtp = (Random().nextInt(900000) + 100000).toString();
      await supabase.from('otp_codes').insert({'club_code': _codeCtrl.text.toUpperCase(), 'contact': contact, 'otp': _generatedOtp});
      setState(() { _otpSent = true; _loading = false; _success = 'OTP generated: $_generatedOtp\n(In production this is sent to your email/phone. Use this code to verify.)'; });
    } catch (e) { setState(() { _error = 'Failed. Try again.'; _loading = false; }); }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.trim() != _generatedOtp) { setState(() => _error = 'Incorrect OTP.'); return; }
    setState(() { _otpVerified = true; _error = null; _success = null; });
  }

  Future<void> _resetPassword() async {
    if (_newPassCtrl.text.isEmpty || _newPassCtrl.text.length < 4) { setState(() => _error = 'Password must be at least 4 characters.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await supabase.from('clubs').update({'password_hash': _newPassCtrl.text}).eq('code', _codeCtrl.text.toUpperCase());
      setState(() { _loading = false; _success = 'Password reset successfully!'; });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context);
    } catch (e) { setState(() { _error = 'Reset failed.'; _loading = false; }); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, appBar: _darkAppBar('Reset password'),
        body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [_StepDot(active: true, done: _otpSent, label: '1'), Expanded(child: Divider(color: _otpSent ? kGold : kBorder2)), _StepDot(active: _otpSent, done: _otpVerified, label: '2'), Expanded(child: Divider(color: _otpVerified ? kGold : kBorder2)), _StepDot(active: _otpVerified, done: false, label: '3')]),
          const SizedBox(height: 6),
          const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Club code', style: TextStyle(fontSize: 9, color: kText3)), Text('Verify OTP', style: TextStyle(fontSize: 9, color: kText3)), Text('New password', style: TextStyle(fontSize: 9, color: kText3))]),
          const SizedBox(height: 24),
          if (!_otpSent) ...[
            const Text('CLUB CODE', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: _codeCtrl, maxLength: 6, textCapitalization: TextCapitalization.characters, onChanged: _checkCode,
                style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w500, color: kGold, fontFamily: 'monospace'),
                decoration: InputDecoration(counterText: '', hintText: 'PHX4A2', hintStyle: const TextStyle(color: kText3, fontSize: 24, letterSpacing: 8), filled: true, fillColor: kBg1, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kGold)))),
            if (_club != null) ...[const SizedBox(height: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: kGreen.withOpacity(.06), border: Border.all(color: kGreen.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.check_circle_outline, color: kGreen, size: 14), const SizedBox(width: 8), Text('${_club!['name']} — found', style: const TextStyle(color: kGreen, fontSize: 11))]))],
            const SizedBox(height: 14),
            _DarkInput(label: 'Email or phone (registered when creating club)', hint: 'email@example.com or +91...', controller: _contactCtrl),
          ],
          if (_otpSent && !_otpVerified) _DarkInput(label: 'OTP Code', hint: '6-digit code', controller: _otpCtrl),
          if (_otpVerified) _DarkInput(label: 'New password', hint: 'Enter new password', controller: _newPassCtrl, obscure: true),
          if (_error != null) ...[const SizedBox(height: 12), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: kRed.withOpacity(.06), border: Border.all(color: kRed.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.error_outline, size: 13, color: kRed), const SizedBox(width: 8), Expanded(child: Text(_error!, style: const TextStyle(color: kRed, fontSize: 12)))]))],
          if (_success != null) ...[const SizedBox(height: 12), Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kGreen.withOpacity(.06), border: Border.all(color: kGreen.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.check_circle_outline, size: 13, color: kGreen), const SizedBox(width: 8), Expanded(child: Text(_success!, style: const TextStyle(color: kGreen, fontSize: 11, height: 1.5)))]))],
          const SizedBox(height: 24),
          if (!_otpSent) _GoldButton(label: _loading ? 'Sending OTP...' : 'Send OTP', onTap: _loading ? null : _sendOtp),
          if (_otpSent && !_otpVerified) _GoldButton(label: 'Verify OTP', onTap: _verifyOtp),
          if (_otpVerified) _GoldButton(label: _loading ? 'Resetting...' : 'Reset password', onTap: _loading ? null : _resetPassword),
        ])));
  }
}

class _StepDot extends StatelessWidget {
  final bool active, done; final String label;
  const _StepDot({required this.active, required this.done, required this.label});
  @override
  Widget build(BuildContext context) => Container(width: 24, height: 24, decoration: BoxDecoration(shape: BoxShape.circle, color: done ? kGold : active ? kGold.withOpacity(.2) : kBg2, border: Border.all(color: active || done ? kGold : kBorder2)), child: Center(child: done ? const Icon(Icons.check, size: 12, color: Colors.black) : Text(label, style: TextStyle(fontSize: 10, color: active ? kGold : kText3, fontWeight: FontWeight.w600))));
}

// ── PENDING APPROVAL ───────────────────────────────────────────
class PendingApprovalScreen extends StatefulWidget {
  final String memberName, clubName, memberId, clubId, clubCode;
  const PendingApprovalScreen({super.key, required this.memberName, required this.clubName, required this.memberId, required this.clubId, required this.clubCode});
  @override State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _polling = true;
  @override void initState() { super.initState(); _poll(); }
  @override void dispose() { _polling = false; super.dispose(); }

  Future<void> _poll() async {
    while (_polling && mounted) {
      await Future.delayed(const Duration(seconds: 5));
      if (!_polling || !mounted) return;
      try {
        final r = await supabase.from('members').select('status,is_lead').eq('id', widget.memberId).single();
        final status = r['status'] ?? 'pending';
        if (status == 'approved' && mounted) { _polling = false; await _Session.save(clubId: widget.clubId, memberId: widget.memberId, clubName: widget.clubName, clubCode: widget.clubCode, isLead: r['is_lead'] ?? false, myName: widget.memberName); Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainShell(clubId: widget.clubId, memberId: widget.memberId, clubName: widget.clubName, clubCode: widget.clubCode, isLead: r['is_lead'] ?? false, myName: widget.memberName))); }
        else if (status == 'rejected' && mounted) { _polling = false; await _Session.clear(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your request was declined.'), backgroundColor: kRed)); Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WelcomeScreen())); }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 72, height: 72, decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.08), border: Border.all(color: kGold.withOpacity(.3))), child: const Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5)))),
      const SizedBox(height: 28),
      const Text('AWAITING APPROVAL', style: TextStyle(fontSize: 9, color: kText2, letterSpacing: 4)),
      const SizedBox(height: 12),
      RichText(text: TextSpan(style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -.5, height: 1.3), children: [const TextSpan(text: 'Request sent to\n'), TextSpan(text: widget.clubName, style: const TextStyle(color: kGold, fontWeight: FontWeight.w400))])),
      const SizedBox(height: 12),
      Text('Hi ${widget.memberName}, the club lead will approve your request shortly.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kText2, height: 1.6)),
      const SizedBox(height: 32),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)), child: const Row(children: [Icon(Icons.info_outline, size: 14, color: kText3), SizedBox(width: 10), Expanded(child: Text('Checks every 5 seconds. Once approved you\'ll go straight to the feed.', style: TextStyle(fontSize: 10, color: kText3, height: 1.5)))])),
      const SizedBox(height: 20),
      _GhostButton(label: 'Cancel request', onTap: () async { _polling = false; await supabase.from('members').delete().eq('id', widget.memberId); await _Session.clear(); if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WelcomeScreen())); }),
    ])))));
  }
}

// ── MAIN SHELL ─────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  final String clubId, memberId, clubName, clubCode, myName; final bool isLead;
  const MainShell({super.key, required this.clubId, required this.memberId, required this.clubName, required this.clubCode, required this.isLead, required this.myName});
  @override State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    final screens = [
      FeedScreen(clubId: widget.clubId, memberId: widget.memberId, clubName: widget.clubName, clubCode: widget.clubCode, isLead: widget.isLead, myName: widget.myName, onAddTap: () => setState(() => _tab = 1)),
      AddEntryScreen(clubId: widget.clubId, memberId: widget.memberId, onSaved: () => setState(() => _tab = 0)),
      AskAIScreen(clubId: widget.clubId),
      StatsScreen(clubId: widget.clubId, clubName: widget.clubName),
      HandoverScreen(clubId: widget.clubId, clubName: widget.clubName),
    ];
    return Scaffold(backgroundColor: kBg0, body: screens[_tab], bottomNavigationBar: _TabBar(current: _tab, onTap: (i) => setState(() => _tab = i)));
  }
}

class _TabBar extends StatelessWidget {
  final int current; final ValueChanged<int> onTap;
  const _TabBar({required this.current, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final items = [(Icons.list_rounded, 'Feed'), (Icons.add_box_outlined, 'Add'), (Icons.auto_awesome_outlined, 'Ask'), (Icons.bar_chart_rounded, 'Stats'), (Icons.description_outlined, 'Report')];
    return Container(decoration: const BoxDecoration(color: kBg0, border: Border(top: BorderSide(color: kBorder))), padding: const EdgeInsets.fromLTRB(0, 6, 0, 8),
        child: Row(children: items.asMap().entries.map((e) { final active = e.key == current; return Expanded(child: GestureDetector(onTap: () => onTap(e.key), behavior: HitTestBehavior.opaque, child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(e.value.$1, size: 18, color: active ? kGold : kText3), const SizedBox(height: 3), Text(e.value.$2, style: TextStyle(fontSize: 8, color: active ? kGold : kText3, letterSpacing: .8))]))); }).toList()));
  }
}

// ── FEED SCREEN ────────────────────────────────────────────────
class FeedScreen extends StatefulWidget {
  final String clubId, memberId, clubName, clubCode, myName; final bool isLead; final VoidCallback onAddTap;
  const FeedScreen({super.key, required this.clubId, required this.memberId, required this.clubName, required this.clubCode, required this.isLead, required this.myName, required this.onAddTap});
  @override State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<Map> _all = [], _filtered = []; String _activeFilter = 'all', _search = ''; bool _loading = true; int _pendingCount = 0;
  final _filters = ['all', 'vendor', 'sponsor', 'link', 'contact', 'email', 'file', 'image', 'event', 'lesson', 'decision', 'note'];

  @override void initState() { super.initState(); _load(); if (widget.isLead) _loadPending(); }

  Future<void> _loadPending() async { try { final r = await supabase.from('members').select('id').eq('club_id', widget.clubId).eq('status', 'pending'); setState(() => _pendingCount = (r as List).length); } catch (_) {} }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await supabase.from('entries').select('id,type,title,body,metadata,created_at,likes,is_pinned,members(display_name,is_lead,status)').eq('club_id', widget.clubId).order('is_pinned', ascending: false).order('created_at', ascending: false).limit(100);
      final approved = (r as List).where((e) { final m = e['members'] as Map? ?? {}; return (m['status'] ?? 'approved') == 'approved'; }).toList();
      setState(() { _all = List<Map>.from(approved); _applyFilter(); _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  void _applyFilter() {
    var list = _all;
    if (_activeFilter != 'all') list = list.where((e) => e['type'] == _activeFilter).toList();
    if (_search.isNotEmpty) { final q = _search.toLowerCase(); list = list.where((e) => (e['title'] ?? '').toLowerCase().contains(q) || (e['body'] ?? '').toLowerCase().contains(q)).toList(); }
    setState(() => _filtered = list);
  }

  Future<void> _toggleLike(String id, int current) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'liked_${widget.memberId}_$id';
    if (prefs.getBool(key) == true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You already liked this ✓'), backgroundColor: Color(0xFF1e1e1e), duration: Duration(seconds: 1)));
      return;
    }
    await supabase.from('entries').update({'likes': current + 1}).eq('id', id);
    await prefs.setBool(key, true);
    _load();
  }
  String _timeAgo(String iso) { final d = DateTime.now().difference(DateTime.parse(iso)); if (d.inMinutes < 1) return 'just now'; if (d.inHours < 1) return '${d.inMinutes}m'; if (d.inDays < 1) return '${d.inHours}h'; return '${d.inDays}d'; }
  bool _isRecent(String iso) => DateTime.now().difference(DateTime.parse(iso)).inHours < 24;
  List<Map> get _pinnedEntries => _filtered.where((e) => e['is_pinned'] == true).toList();
  List<Map> get _recentEntries => _filtered.where((e) => e['is_pinned'] != true && _isRecent(e['created_at'])).toList();
  List<Map> get _olderEntries  => _filtered.where((e) => e['is_pinned'] != true && !_isRecent(e['created_at'])).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))), child: Column(children: [
        Row(children: [
          // Club logo
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MembersScreen(clubId: widget.clubId, memberId: widget.memberId, clubName: widget.clubName, isLead: widget.isLead))),
            child: Container(width: 38, height: 38, margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.1), border: Border.all(color: kGold.withOpacity(.3))),
                child: Center(child: Text(widget.clubName.isNotEmpty ? widget.clubName[0].toUpperCase() : 'C', style: const TextStyle(fontSize: 15, color: kGold, fontWeight: FontWeight.w600)))),
          ),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.clubName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -.5)),
            Text('${_all.length} entries · CODE: ${widget.clubCode}', style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: .5)),
          ])),
          GestureDetector(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(clubId: widget.clubId, memberId: widget.memberId, myName: widget.myName, isLead: widget.isLead)));
              if (widget.isLead) _loadPending();
            },
            child: Stack(children: [
              Container(width: 34, height: 34, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kGold), color: kGoldDim), child: Center(child: Text(widget.myName.isNotEmpty ? widget.myName[0].toUpperCase() : '?', style: const TextStyle(fontSize: 11, color: kGold, fontWeight: FontWeight.w500)))),
              if (widget.isLead && _pendingCount > 0) Positioned(right: 0, top: 0, child: Container(width: 14, height: 14, decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle), child: Center(child: Text('$_pendingCount', style: const TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.w700))))),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => showModalBottomSheet(context: context, backgroundColor: kBg1, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => _SearchSheet(onSearch: (q) { setState(() => _search = q); _applyFilter(); })),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [const Icon(Icons.search, size: 14, color: kText3), const SizedBox(width: 8), Text(_search.isEmpty ? 'Search ${_all.length} entries...' : 'Search: $_search', style: const TextStyle(fontSize: 12, color: kText3)), if (_search.isNotEmpty) ...[const Spacer(), GestureDetector(onTap: () { setState(() => _search = ''); _applyFilter(); }, child: const Icon(Icons.close, size: 14, color: kText3))]])),
        ),
      ])),
      SizedBox(height: 36, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5), children: _filters.map((f) {
        final on = f == _activeFilter;
        return GestureDetector(onTap: () { setState(() => _activeFilter = f); _applyFilter(); }, child: Container(margin: const EdgeInsets.only(right: 6), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: on ? kGold : Colors.transparent, border: Border.all(color: on ? kGold : kBorder), borderRadius: BorderRadius.circular(20)), child: Text(f == 'all' ? 'All' : typeLabels[f] ?? f, style: TextStyle(fontSize: 9, color: on ? Colors.black : kText3, fontWeight: on ? FontWeight.w500 : FontWeight.w400, letterSpacing: .3))));
      }).toList())),
      const Divider(height: 1, color: kBorder),
      Expanded(
        child: _loading ? const Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5))
            : _filtered.isEmpty
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.library_books_outlined, color: kText3, size: 32), const SizedBox(height: 12), Text(_all.isEmpty ? 'No entries yet.\nTap Add to share the first one.' : 'No entries match this filter.', textAlign: TextAlign.center, style: const TextStyle(color: kText2, fontSize: 13, height: 1.5))]))
            : RefreshIndicator(onRefresh: _load, color: kGold, child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), children: [
          // ── PINNED ──
          if (_pinnedEntries.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.only(bottom: 8, top: 2), child: Row(children: [Container(width: 3, height: 12, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(2))), const SizedBox(width: 8), const Icon(Icons.push_pin, size: 10, color: kGold), const SizedBox(width: 4), const Text('PINNED', style: TextStyle(fontSize: 9, color: kGold, letterSpacing: 2, fontWeight: FontWeight.w600))])),
            ..._pinnedEntries.map((e) => _EntryCard(entry: e, onLike: () => _toggleLike(e['id'], e['likes'] ?? 0), timeAgo: _timeAgo(e['created_at']), isRecent: false, onDeleted: _load, onUpdated: _load)),
            const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(color: kBorder)),
          ],
          if (_recentEntries.isNotEmpty) ...[
            Padding(padding: const EdgeInsets.only(bottom: 8, top: 2), child: Row(children: [Container(width: 3, height: 12, decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(2))), const SizedBox(width: 8), const Text('RECENT', style: TextStyle(fontSize: 9, color: kGreen, letterSpacing: 2, fontWeight: FontWeight.w600)), const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), decoration: BoxDecoration(color: kGreen.withOpacity(.12), borderRadius: BorderRadius.circular(4)), child: Text('${_recentEntries.length} new', style: const TextStyle(fontSize: 8, color: kGreen, fontWeight: FontWeight.w500)))])),
            ..._recentEntries.map((e) => _EntryCard(entry: e, onLike: () => _toggleLike(e['id'], e['likes'] ?? 0), timeAgo: _timeAgo(e['created_at']), isRecent: true, onDeleted: _load, onUpdated: _load)),
            if (_olderEntries.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [const Expanded(child: Divider(color: kBorder)), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('EARLIER', style: const TextStyle(fontSize: 8, color: kText3, letterSpacing: 1.5))), const Expanded(child: Divider(color: kBorder))])),
          ],
          ..._olderEntries.map((e) => _EntryCard(entry: e, onLike: () => _toggleLike(e['id'], e['likes'] ?? 0), timeAgo: _timeAgo(e['created_at']), isRecent: false, onDeleted: _load, onUpdated: _load)),
        ])),
      ),
    ])));
  }
}

class _SearchSheet extends StatefulWidget {
  final ValueChanged<String> onSearch;
  const _SearchSheet({required this.onSearch});
  @override State<_SearchSheet> createState() => _SearchSheetState();
}
class _SearchSheetState extends State<_SearchSheet> {
  final _ctrl = TextEditingController();
  @override Widget build(BuildContext context) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom), child: Container(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 40, height: 3, decoration: BoxDecoration(color: kText3, borderRadius: BorderRadius.circular(2))), const SizedBox(height: 16), TextField(controller: _ctrl, autofocus: true, style: const TextStyle(color: kText1, fontSize: 14), decoration: InputDecoration(hintText: 'Search entries...', hintStyle: const TextStyle(color: kText3), filled: true, fillColor: kBg2, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder2)), prefixIcon: const Icon(Icons.search, color: kText3, size: 18), suffixIcon: IconButton(icon: const Icon(Icons.send_rounded, color: kGold, size: 18), onPressed: () { widget.onSearch(_ctrl.text.trim()); Navigator.pop(context); })), onSubmitted: (v) { widget.onSearch(v.trim()); Navigator.pop(context); }), const SizedBox(height: 8)])));
}

// ── ENTRY CARD ─────────────────────────────────────────────────
class _EntryCard extends StatefulWidget {
  final Map entry; final VoidCallback onLike; final String timeAgo; final bool isRecent;
  final VoidCallback? onDeleted; final VoidCallback? onUpdated;
  const _EntryCard({required this.entry, required this.onLike, required this.timeAgo, required this.isRecent, this.onDeleted, this.onUpdated});
  @override State<_EntryCard> createState() => _EntryCardState();
}

class _EntryCardState extends State<_EntryCard> {
  bool _actioning = false;

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: const Color(0xFF1A1A1A),
      title: const Text('Delete entry?', style: TextStyle(color: Color(0xFFEEEEEE), fontSize: 16)),
      content: const Text('This cannot be undone.', style: TextStyle(color: Color(0xFF888888), fontSize: 13)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel', style: TextStyle(color: Color(0xFF888888)))),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Color(0xFFE05555)))),
      ],
    ));
    if (confirm != true) return;
    setState(() => _actioning = true);
    try {
      await supabase.from('entries').delete().eq('id', widget.entry['id']);
      widget.onDeleted?.call();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent));
    }
    if (mounted) setState(() => _actioning = false);
  }

  Future<void> _togglePin() async {
    final pinned = widget.entry['is_pinned'] == true;
    await supabase.from('entries').update({'is_pinned': !pinned}).eq('id', widget.entry['id']);
    widget.onUpdated?.call();
  }

  Future<void> _showEditSheet() async {
    final titleCtrl = TextEditingController(text: widget.entry['title'] ?? '');
    final bodyCtrl  = TextEditingController(text: widget.entry['body'] ?? '');
    await showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: const Color(0xFF141414), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 3, decoration: BoxDecoration(color: kText3, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Align(alignment: Alignment.centerLeft, child: Text('Edit Entry', style: TextStyle(fontSize: 16, color: kText1, fontWeight: FontWeight.w500))),
        const SizedBox(height: 14),
        _DarkInput(label: 'Title', hint: 'Title...', controller: titleCtrl),
        const SizedBox(height: 8),
        _DarkInput(label: 'Notes', hint: 'Notes...', controller: bodyCtrl, lines: 3),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: () async {
            await supabase.from('entries').update({'title': titleCtrl.text.trim(), 'body': bodyCtrl.text.trim()}).eq('id', widget.entry['id']);
            if (context.mounted) Navigator.pop(context);
            widget.onUpdated?.call();
          },
          child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(12)), child: const Center(child: Text('Save changes', style: TextStyle(fontSize: 13, color: Colors.black, fontWeight: FontWeight.w600)))),
        ),
      ])),
    ));
  }

  void _showOptions() {
    final pinned = widget.entry['is_pinned'] == true;
    showModalBottomSheet(context: context, backgroundColor: const Color(0xFF141414), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => Container(padding: const EdgeInsets.symmetric(vertical: 16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 3, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: kText3, borderRadius: BorderRadius.circular(2))),
      ListTile(leading: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined, color: kGold, size: 20), title: Text(pinned ? 'Unpin entry' : 'Pin to top', style: const TextStyle(color: kText1, fontSize: 14)), onTap: () { Navigator.pop(context); _togglePin(); }),
      ListTile(leading: const Icon(Icons.edit_outlined, color: kBlue, size: 20), title: const Text('Edit entry', style: TextStyle(color: kText1, fontSize: 14)), onTap: () { Navigator.pop(context); _showEditSheet(); }),
      ListTile(leading: const Icon(Icons.delete_outline, color: Color(0xFFE05555), size: 20), title: const Text('Delete entry', style: TextStyle(color: Color(0xFFE05555), fontSize: 14)), onTap: () { Navigator.pop(context); _delete(); }),
    ])));
  }

  @override
  Widget build(BuildContext context) {
    final entry  = widget.entry;
    final type   = entry['type'] ?? 'note';
    final color  = typeColors[type] ?? kText3;
    final member = entry['members'] as Map? ?? {};
    final name   = (member['display_name'] ?? 'Unknown').toString();
    final isLead = member['is_lead'] == true;
    final likes  = entry['likes'] ?? 0;
    final meta   = entry['metadata'] as Map? ?? {};
    final title  = (entry['title'] ?? '').toString();
    final body   = (entry['body'] ?? '').toString();
    final isPinned = entry['is_pinned'] == true;
    final borderColor = isPinned ? kGold : (widget.isRecent ? kGreen : color);

    if (_actioning) return Container(margin: const EdgeInsets.only(bottom: 10), height: 60, decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(14)), child: const Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1)));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        border: Border.all(color: borderColor.withOpacity(isPinned ? .4 : .15)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Stack(children: [
        Positioned(left: 0, top: 0, bottom: 0, child: Container(width: widget.isRecent ? 3 : 2.5, color: borderColor)),
        Container(color: const Color(0xFF111111), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // ── TOP ROW ──
          Padding(padding: const EdgeInsets.fromLTRB(13, 12, 8, 0), child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: color.withOpacity(.15), border: Border.all(color: color.withOpacity(.35)), borderRadius: BorderRadius.circular(20)),
              child: Text((typeLabels[type] ?? type).toUpperCase(), style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w700, letterSpacing: .8)),
            ),
            if (widget.isRecent) ...[const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: kGreen.withOpacity(.15), border: Border.all(color: kGreen.withOpacity(.4)), borderRadius: BorderRadius.circular(4)), child: const Text('NEW', style: TextStyle(fontSize: 7, color: kGreen, fontWeight: FontWeight.w700, letterSpacing: .8)))],
            if (isPinned) ...[const SizedBox(width: 6), const Icon(Icons.push_pin, size: 11, color: kGold)],
            const Spacer(),
            Text('${name.split(' ').first}${isLead ? ' ★' : ''}', style: const TextStyle(fontSize: 10, color: kText2)),
            const SizedBox(width: 4),
            Text(widget.timeAgo, style: const TextStyle(fontSize: 9, color: kText3)),
            const SizedBox(width: 4),
            GestureDetector(onTap: _showOptions, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.more_vert, size: 16, color: kText3))),
          ])),

          const SizedBox(height: 9),

          // ── TITLE — large and prominent like design image ──
          if (title.isNotEmpty)
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
                child: Text(title, style: const TextStyle(fontSize: 15, color: kText1, fontWeight: FontWeight.w500, letterSpacing: -.3, height: 1.3))),

          // ── BODY — full text, no truncation ──
          if (body.isNotEmpty) ...[
            const SizedBox(height: 5),
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
                child: Text(body, style: const TextStyle(fontSize: 12, color: kText2, height: 1.65))),
          ],

          const SizedBox(height: 10),

          // ── CONTACT / VENDOR / SPONSOR — phone + email pills ──
          if ((type == 'contact' || type == 'vendor' || type == 'sponsor') &&
              (meta['phone'] != null || meta['email'] != null)) ...[
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0), child: Wrap(spacing: 6, runSpacing: 6, children: [
              if (meta['phone'] != null) _pill(Icons.phone_outlined, meta['phone'].toString(), kGreen),
              if (meta['email'] != null) _pill(Icons.email_outlined, meta['email'].toString(), kGreen),
            ])),
            const SizedBox(height: 10),
          ],

          // ── EMAIL — to address pill ──
          if (type == 'email' && meta['to'] != null) ...[
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0), child: _pill(Icons.email_outlined, 'To: ${meta['to']}', kGold)),
            const SizedBox(height: 10),
          ],

          // ── LINK — tappable URL bar ──
          if (type == 'link' && meta['url'] != null) ...[
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
                child: GestureDetector(onTap: () async {
                  final url = meta['url'].toString();
                  final uri = Uri.tryParse(url);
                  if (uri != null) {
                    try { await launchUrl(uri, mode: LaunchMode.externalApplication); } catch (_) { _copyUrl(context, url); }
                  } else { _copyUrl(context, url); }
                },
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        decoration: BoxDecoration(color: kBlue.withOpacity(.06), border: Border.all(color: kBlue.withOpacity(.25)), borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [const Icon(Icons.open_in_new_rounded, size: 13, color: kBlue), const SizedBox(width: 8), Expanded(child: Text(meta['url'].toString(), style: const TextStyle(fontSize: 10, color: kBlue, decoration: TextDecoration.underline, decorationColor: kBlue), overflow: TextOverflow.ellipsis)), const Text('Open ↗', style: TextStyle(fontSize: 9, color: kBlue, fontWeight: FontWeight.w500))])))),
            const SizedBox(height: 10),
          ],

          // ── FILE — download card ──
          if (type == 'file' && meta['filename'] != null) ...[
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
                child: GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FilePreviewScreen(url: meta['url']?.toString() ?? '', filename: meta['filename'].toString(), filesize: meta['filesize'] != null ? _formatBytes(meta['filesize']) : null))),
                    child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(color: kPurple.withOpacity(.06), border: Border.all(color: kPurple.withOpacity(.25)), borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [
                          Container(width: 40, height: 40, decoration: BoxDecoration(color: kPurple.withOpacity(.15), borderRadius: BorderRadius.circular(8)), child: Center(child: Text(_fileExt(meta['filename'].toString()).toUpperCase(), style: const TextStyle(fontSize: 9, color: kPurple, fontWeight: FontWeight.w700, letterSpacing: .5)))),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(meta['filename'].toString(), style: const TextStyle(fontSize: 11, color: kText1), overflow: TextOverflow.ellipsis),
                            if (meta['filesize'] != null) Text(_formatBytes(meta['filesize']), style: const TextStyle(fontSize: 8, color: kText3)),
                            const Text('Tap to view / download', style: TextStyle(fontSize: 8, color: kPurple)),
                          ])),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: kPurple.withOpacity(.15), border: Border.all(color: kPurple.withOpacity(.35)), borderRadius: BorderRadius.circular(6)),
                              child: const Row(children: [Icon(Icons.visibility_outlined, size: 13, color: kPurple), SizedBox(width: 4), Text('View', style: TextStyle(fontSize: 9, color: kPurple, fontWeight: FontWeight.w500))])),
                        ])))),
            const SizedBox(height: 10),
          ],

          // ── IMAGE — inline preview with tap to fullscreen ──
          if (type == 'image' && meta['url'] != null) ...[
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
                child: GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FilePreviewScreen(url: meta['url'].toString(), filename: meta['filename']?.toString() ?? 'image.png'))),
                    child: Stack(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(meta['url'].toString(), fit: BoxFit.cover, width: double.infinity, height: 185,
                          loadingBuilder: (_, child, progress) => progress == null ? child : Container(height: 185, color: kBg2, child: const Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1))),
                          errorBuilder: (_, _, _) => Container(height: 60, color: kBg2, child: const Center(child: Icon(Icons.broken_image_outlined, color: kText3, size: 20))))),
                      Positioned(bottom: 8, right: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.black.withOpacity(.6), borderRadius: BorderRadius.circular(6)), child: const Row(children: [Icon(Icons.fullscreen, size: 12, color: Colors.white), SizedBox(width: 4), Text('View', style: TextStyle(fontSize: 9, color: Colors.white))]))),
                    ]))),
            if (meta['filename'] != null) Padding(padding: const EdgeInsets.fromLTRB(13, 4, 13, 0), child: Text(meta['filename'].toString(), style: const TextStyle(fontSize: 9, color: kText3))),
            const SizedBox(height: 10),
          ],

          // ── EVENT — date + time badge ──
          if (type == 'event' && meta['date'] != null) ...[
            Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 0),
                child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(color: kOrange.withOpacity(.08), border: Border.all(color: kOrange.withOpacity(.2)), borderRadius: BorderRadius.circular(8)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.calendar_today_outlined, size: 12, color: kOrange), const SizedBox(width: 6),
                      Text(meta['date'].toString(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kOrange)),
                      if (meta['time'] != null) ...[const Text('  ·  ', style: TextStyle(fontSize: 10, color: kText3)), Text(meta['time'].toString(), style: const TextStyle(fontSize: 10, color: kText2))],
                    ]))),
            const SizedBox(height: 10),
          ],

          // ── BOTTOM BAR: likes + action chips ──
          Padding(padding: const EdgeInsets.fromLTRB(13, 0, 13, 12), child: Row(children: [
            GestureDetector(onTap: widget.onLike, child: Row(children: [
              Icon(likes > 0 ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 13, color: likes > 0 ? kRed : kText3),
              const SizedBox(width: 4),
              Text(likes > 0 ? '$likes' : 'Like', style: TextStyle(fontSize: 9, color: likes > 0 ? kRed : kText3)),
            ])),
            const Spacer(),
            if (type == 'contact' && meta['phone'] != null) _chip('Copy phone', kGreen, () => _copy(context, meta['phone'].toString())),
            if ((type == 'contact' || type == 'email') && (meta['email'] != null || meta['to'] != null)) _chip('Copy email', kGold, () => _copy(context, (meta['email'] ?? meta['to'] ?? '').toString())),
            if (type == 'link') _chip('Copy link', kBlue, () => _copy(context, meta['url']?.toString() ?? '')),
            if (type == 'event') _chip('RSVP', kOrange, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('RSVP recorded!'), backgroundColor: kBg2))),
            if (type == 'file' && meta['url'] != null) _chip('View file', kPurple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FilePreviewScreen(url: meta['url'].toString(), filename: meta['filename']?.toString() ?? 'file')))),
            if (type == 'image' && meta['url'] != null) _chip('Full view', kOrange, () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FilePreviewScreen(url: meta['url'].toString(), filename: meta['filename']?.toString() ?? 'image.png')))),
          ])),

        ])),
      ])),
    );
  }

  Widget _pill(IconData icon, String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: color.withOpacity(.08), border: Border.all(color: color.withOpacity(.2)), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 11, color: color.withOpacity(.8)), const SizedBox(width: 5), Text(text, style: TextStyle(fontSize: 10, color: color.withOpacity(.9)))]),
  );

  Widget _chip(String label, Color color, VoidCallback onTap) => GestureDetector(onTap: onTap,
      child: Container(margin: const EdgeInsets.only(left: 6), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(.08), border: Border.all(color: color.withOpacity(.25)), borderRadius: BorderRadius.circular(6)),
          child: Text(label, style: TextStyle(fontSize: 8, color: color, fontWeight: FontWeight.w500))));

  void _copyUrl(BuildContext ctx, String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('URL copied! Paste in browser:\n$url', style: const TextStyle(fontSize: 11)), backgroundColor: kBg2, duration: const Duration(seconds: 4)));
    }
  }
  void _copy(BuildContext ctx, String v) { Clipboard.setData(ClipboardData(text: v)); ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Copied: $v'), backgroundColor: kBg2, duration: const Duration(seconds: 2))); }
  String _fileExt(String filename) { final p = filename.split('.'); return p.length > 1 ? p.last : 'bin'; }
  String _formatBytes(dynamic bytes) { if (bytes == null) return ''; final b = bytes is int ? bytes : int.tryParse(bytes.toString()) ?? 0; if (b < 1024) return '${b}B'; if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(1)}KB'; return '${(b / (1024 * 1024)).toStringAsFixed(1)}MB'; }
}

class _TypeBadge extends StatelessWidget {
  final String type; final Color color;
  const _TypeBadge({required this.type, required this.color});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: color.withOpacity(.1), border: Border.all(color: color.withOpacity(.2)), borderRadius: BorderRadius.circular(20)), child: Text((typeLabels[type] ?? type).toUpperCase(), style: TextStyle(fontSize: 8, color: color, fontWeight: FontWeight.w500, letterSpacing: .5)));
}

// ── ADD ENTRY SCREEN ───────────────────────────────────────────
class AddEntryScreen extends StatefulWidget {
  final String clubId, memberId; final VoidCallback onSaved;
  const AddEntryScreen({super.key, required this.clubId, required this.memberId, required this.onSaved});
  @override State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  String _type = 'link'; bool _saving = false; String? _uploadStatus;
  final _title = TextEditingController(); final _body = TextEditingController();
  final _url = TextEditingController(); final _phone = TextEditingController();
  final _emailTo = TextEditingController(); final _date = TextEditingController(); final _time = TextEditingController();
  PlatformFile? _pickedFile;

  final _types = [('link', Icons.link_rounded, 'Link'), ('contact', Icons.person_outline, 'Contact'), ('email', Icons.email_outlined, 'Email'), ('file', Icons.insert_drive_file_outlined, 'File'), ('image', Icons.image_outlined, 'Image'), ('event', Icons.event_outlined, 'Event'), ('vendor', Icons.store_outlined, 'Vendor'), ('sponsor', Icons.star_outline_rounded, 'Sponsor'), ('note', Icons.notes_rounded, 'Note')];

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: _type == 'image' ? FileType.image : FileType.any, withData: true);
    if (result == null || result.files.isEmpty) return;
    setState(() { _pickedFile = result.files.first; _uploadStatus = 'Ready: ${_pickedFile!.name}'; });
  }

  Future<String?> _uploadToSupabase(PlatformFile file) async {
    try {
      setState(() => _uploadStatus = 'Uploading...');
      final bytes = file.bytes; if (bytes == null) throw Exception('No file bytes');
      final ext = file.extension ?? 'bin'; final path = '${widget.clubId}/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final bucket = _type == 'image' ? 'club-images' : 'club-files';
      await supabase.storage.from(bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _mimeType(ext), upsert: true));
      final url = supabase.storage.from(bucket).getPublicUrl(path);
      setState(() => _uploadStatus = 'Upload complete ✓'); return url;
    } catch (e) { setState(() => _uploadStatus = 'Upload failed: $e'); return null; }
  }

  String _mimeType(String ext) { const map = {'pdf': 'application/pdf', 'doc': 'application/msword', 'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'xls': 'application/vnd.ms-excel', 'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'ppt': 'application/vnd.ms-powerpoint', 'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation', 'zip': 'application/zip', 'png': 'image/png', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'gif': 'image/gif', 'webp': 'image/webp', 'mp4': 'video/mp4', 'mp3': 'audio/mpeg', 'txt': 'text/plain', 'csv': 'text/csv'}; return map[ext.toLowerCase()] ?? 'application/octet-stream'; }

  Future<void> _save() async {
    final hasContent = _title.text.isNotEmpty || _body.text.isNotEmpty || _pickedFile != null || _url.text.isNotEmpty;
    if (!hasContent) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a title, note, URL, or pick a file.'), backgroundColor: kRed)); return; }
    setState(() => _saving = true);
    String? fileUrl;
    if (_pickedFile != null && (_type == 'file' || _type == 'image')) { fileUrl = await _uploadToSupabase(_pickedFile!); if (fileUrl == null) { setState(() => _saving = false); return; } }
    final meta = <String, dynamic>{};
    if (_type == 'link') meta['url'] = _url.text.trim();
    if (_type == 'contact' || _type == 'vendor' || _type == 'sponsor') { if (_phone.text.trim().isNotEmpty) meta['phone'] = _phone.text.trim(); if (_emailTo.text.trim().isNotEmpty) meta['email'] = _emailTo.text.trim(); }
    if (_type == 'email') meta['to'] = _emailTo.text.trim();
    if (_type == 'event') { meta['date'] = _date.text.trim(); meta['time'] = _time.text.trim(); }
    if ((_type == 'file' || _type == 'image') && _pickedFile != null) { meta['filename'] = _pickedFile!.name; meta['filesize'] = _pickedFile!.size; meta['url'] = fileUrl; }
    try {
      await supabase.from('entries').insert({'club_id': widget.clubId, 'member_id': widget.memberId, 'type': _type, 'title': _title.text.trim(), 'body': _body.text.trim(), 'metadata': meta, 'likes': 0});
      _title.clear(); _body.clear(); _url.clear(); _phone.clear(); _emailTo.clear(); _date.clear(); _time.clear();
      setState(() { _saving = false; _pickedFile = null; _uploadStatus = null; });
      widget.onSaved();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved to club memory ✓'), backgroundColor: kBg2));
    } catch (e) { setState(() => _saving = false); if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.redAccent)); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Add to club', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -.5)), const Text('LINKS · FILES · IMAGES · CONTACTS · MORE', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: .5))])),
      Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('WHAT ARE YOU SHARING?', style: TextStyle(fontSize: 8, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.2, children: _types.map((t) { final sel = t.$1 == _type; final color = typeColors[t.$1] ?? kText3; return GestureDetector(onTap: () => setState(() { _type = t.$1; _pickedFile = null; _uploadStatus = null; }), child: Container(decoration: BoxDecoration(color: sel ? color.withOpacity(.08) : kBg2, border: Border.all(color: sel ? color : kBorder), borderRadius: BorderRadius.circular(10)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(t.$2, size: 14, color: sel ? color : kText2), const SizedBox(width: 5), Text(t.$3, style: TextStyle(fontSize: 9, color: sel ? color : kText2, letterSpacing: .3))]))); }).toList()),
        const SizedBox(height: 14),
        if (_type == 'file' || _type == 'image') ...[
          GestureDetector(onTap: _pickedFile == null ? _pickFile : null, child: AnimatedContainer(duration: const Duration(milliseconds: 200), width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(color: _pickedFile != null ? kPurple.withOpacity(.06) : kBg2, border: Border.all(color: _pickedFile != null ? kPurple.withOpacity(.4) : kBorder2, width: _pickedFile != null ? 1.5 : 1), borderRadius: BorderRadius.circular(12)),
              child: _pickedFile == null ? Column(children: [Icon(_type == 'image' ? Icons.add_photo_alternate_outlined : Icons.upload_file_outlined, size: 28, color: kText3), const SizedBox(height: 8), Text(_type == 'image' ? 'Tap to pick an image' : 'Tap to pick any file', style: const TextStyle(fontSize: 13, color: kText2)), const SizedBox(height: 4), Text(_type == 'image' ? 'PNG · JPG · GIF · WEBP' : 'PDF · DOC · XLS · PPT · ZIP · and more', style: const TextStyle(fontSize: 9, color: kText3))])
                  : Row(children: [Container(width: 40, height: 40, decoration: BoxDecoration(color: kPurple.withOpacity(.1), borderRadius: BorderRadius.circular(8)), child: Center(child: Text((_pickedFile!.extension ?? 'bin').toUpperCase(), style: const TextStyle(fontSize: 8, color: kPurple, fontWeight: FontWeight.w700)))), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_pickedFile!.name, style: const TextStyle(fontSize: 11, color: kText1), overflow: TextOverflow.ellipsis), Text(_formatSize(_pickedFile!.size), style: const TextStyle(fontSize: 9, color: kText3))])), GestureDetector(onTap: () => setState(() { _pickedFile = null; _uploadStatus = null; }), child: const Icon(Icons.close, size: 16, color: kText3))]))),
          if (_pickedFile == null) ...[const SizedBox(height: 8), _GhostButton(label: 'Browse ${_type == 'image' ? 'images' : 'files'}', onTap: _pickFile)],
          if (_uploadStatus != null) ...[const SizedBox(height: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: _uploadStatus!.contains('✓') ? kGreen.withOpacity(.06) : kGold.withOpacity(.06), border: Border.all(color: _uploadStatus!.contains('✓') ? kGreen.withOpacity(.2) : kGold.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: Row(children: [Icon(_uploadStatus!.contains('✓') ? Icons.check_circle_outline : Icons.hourglass_top_rounded, size: 12, color: _uploadStatus!.contains('✓') ? kGreen : kGold), const SizedBox(width: 8), Expanded(child: Text(_uploadStatus!, style: TextStyle(fontSize: 10, color: _uploadStatus!.contains('✓') ? kGreen : kGold)))]))],
          const SizedBox(height: 14),
        ],
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kBg2, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)), child: Column(children: [
          _DarkInput(label: 'Title', hint: _titleHint(), controller: _title), const SizedBox(height: 8),
          if (_type == 'link') _DarkInput(label: 'URL', hint: 'https://...', controller: _url),
          if (_type == 'contact' || _type == 'vendor' || _type == 'sponsor') ...[_DarkInput(label: 'Phone', hint: '+91 98765 43210', controller: _phone), const SizedBox(height: 8), _DarkInput(label: 'Email', hint: 'name@company.com', controller: _emailTo)],
          if (_type == 'email') _DarkInput(label: 'To (email address)', hint: 'name@company.com', controller: _emailTo),
          if (_type == 'event') ...[_DarkInput(label: 'Date', hint: 'Apr 5, 2025', controller: _date), const SizedBox(height: 8), _DarkInput(label: 'Time & venue', hint: '10:00 AM — Main Auditorium', controller: _time)],
          const SizedBox(height: 8), _DarkInput(label: 'Notes', hint: 'Add context for the club...', controller: _body, lines: 3),
        ])),
        const SizedBox(height: 12),
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kGold.withOpacity(.04), border: Border.all(color: kGold.withOpacity(.1)), borderRadius: BorderRadius.circular(10)), child: Row(children: [const Icon(Icons.auto_awesome_outlined, size: 12, color: kGold), const SizedBox(width: 7), Expanded(child: Text('AI will index this entry. It will appear in Ask memory answers.', style: TextStyle(fontSize: 10, color: kGold.withOpacity(.5), height: 1.5)))])),
        const SizedBox(height: 16),
        _GoldButton(label: _saving ? 'Saving...' : 'Save to club memory', onTap: _saving ? null : _save),
      ]))),
    ])));
  }

  String _formatSize(int bytes) { if (bytes < 1024) return '${bytes}B'; if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB'; return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB'; }
  String _titleHint() { switch (_type) { case 'link': return 'e.g. Sponsorship deck template'; case 'contact': return 'Name — Company / Role'; case 'email': return 'Subject of the email thread'; case 'file': return 'What is this file about?'; case 'image': return 'What does this image show?'; case 'event': return 'Event name'; case 'vendor': return 'Vendor name — service'; case 'sponsor': return 'Sponsor name — amount'; default: return 'Title (optional)'; } }
}

// ── ASK AI ─────────────────────────────────────────────────────
class AskAIScreen extends StatefulWidget {
  final String clubId;
  const AskAIScreen({super.key, required this.clubId});
  @override State<AskAIScreen> createState() => _AskAIScreenState();
}

class _AskAIScreenState extends State<AskAIScreen> {
  final _ctrl = TextEditingController(); final _scroll = ScrollController();
  final List<Map<String, String>> _messages = []; bool _thinking = false; int _entryCount = 0;
  static const _apiKey = 'YOUR_GROQ_API_KEY_HERE';

  @override void initState() { super.initState(); _loadCount(); }
  Future<void> _loadCount() async { try { final r = await supabase.from('entries').select('id').eq('club_id', widget.clubId); setState(() => _entryCount = (r as List).length); } catch (_) {} }

  Future<void> _ask() async {
    final q = _ctrl.text.trim(); if (q.isEmpty) return; _ctrl.clear();
    setState(() { _messages.add({'role': 'user', 'text': q}); _thinking = true; }); _scrollDown();
    try {
      final entries = await supabase.from('entries').select('type,title,body,metadata,members(display_name)').eq('club_id', widget.clubId).limit(50);
      final context = _buildContext(List<Map>.from(entries));
      final answer = await _askGroq(q, context);
      setState(() { _messages.add({'role': 'ai', 'text': answer}); _thinking = false; }); _scrollDown();
    } catch (e) { setState(() { _messages.add({'role': 'ai', 'text': 'Error: $e'}); _thinking = false; }); }
  }

  String _buildContext(List<Map> entries) {
    return entries.map((e) {
      final m = e['members'] as Map? ?? {};
      final meta = e['metadata'] as Map? ?? {};
      final name = m['display_name'] ?? 'unknown';
      final type = (e['type'] ?? 'note').toUpperCase();
      final parts = <String>[];
      if ((e['title'] ?? '').isNotEmpty) parts.add('Title: ${e['title']}');
      if ((e['body'] ?? '').isNotEmpty) parts.add('Notes: ${e['body']}');
      if (meta['phone'] != null) parts.add('Phone: ${meta['phone']}');
      if (meta['email'] != null) parts.add('Email: ${meta['email']}');
      if (meta['url'] != null && meta['filename'] == null) parts.add('URL: ${meta['url']}');
      if (meta['filename'] != null) parts.add('File: ${meta['filename']}');
      if (meta['date'] != null) parts.add('Date: ${meta['date']}');
      return '[$type by $name] ${parts.join(' | ')}';
    }).join('\n');
  }

  Future<String> _askGroq(String question, String context) async {
    final res = await http.post(
      Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
      headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $_apiKey'},
      body: jsonEncode({
        'model': 'llama-3.1-8b-instant',
        'max_tokens': 400,
        'messages': [
          {'role': 'system', 'content': 'You are a helpful assistant for a student club app called ClubMind. Answer questions using only the club entries below. Be concise. If a URL is relevant, include it.\n\nClub entries:\n$context'},
          {'role': 'user', 'content': question},
        ],
      }),
    );
    if (res.statusCode != 200) throw Exception('Groq error ${res.statusCode}: ${res.body}');
    final data = jsonDecode(res.body);
    return data['choices'][0]['message']['content'].toString().trim();
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) { if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut); });

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))), child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Ask memory', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -.5)), Text('$_entryCount ENTRIES INDEXED', style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: .5))])), Row(children: [Container(width: 5, height: 5, decoration: const BoxDecoration(color: kGreen, shape: BoxShape.circle)), const SizedBox(width: 5), const Text('LIVE', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: .8))])])),
      Expanded(child: _messages.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.auto_awesome_outlined, color: kText3, size: 28), const SizedBox(height: 10), const Text('Ask anything about your club', style: TextStyle(color: kText2, fontSize: 13)), const SizedBox(height: 4), const Text('"Who handled stage at Techfest?"\n"Which sponsor paid last year?"\n"Any vendor for banners?"', textAlign: TextAlign.center, style: TextStyle(color: kText3, fontSize: 11, height: 1.6))])) : ListView.builder(controller: _scroll, padding: const EdgeInsets.all(14), itemCount: _messages.length + (_thinking ? 1 : 0), itemBuilder: (_, i) {
        if (_thinking && i == _messages.length) return const Padding(padding: EdgeInsets.only(bottom: 10), child: Row(children: [SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1, color: kGold)), SizedBox(width: 8), Text('Searching memory...', style: TextStyle(fontSize: 11, color: kText3))]));
        final msg = _messages[i]; final isUser = msg['role'] == 'user';
        if (isUser) return Align(alignment: Alignment.centerRight, child: Container(margin: const EdgeInsets.only(bottom: 10, left: 40), padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), decoration: BoxDecoration(color: kGold.withOpacity(.06), border: Border.all(color: kGold.withOpacity(.1)), borderRadius: const BorderRadius.only(topLeft: Radius.circular(14), topRight: Radius.circular(14), bottomLeft: Radius.circular(14), bottomRight: Radius.circular(4))), child: Text(msg['text'] ?? '', style: TextStyle(fontSize: 12, color: kGold.withOpacity(.7)))));
        return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: Colors.black.withOpacity(.9), border: Border.all(color: kBorder), borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), topRight: Radius.circular(14), bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14))), child: _AiMessageBody(text: msg['text'] ?? ''));
      })),
      Container(padding: const EdgeInsets.fromLTRB(14, 10, 14, 10), decoration: const BoxDecoration(color: kBg1, border: Border(top: BorderSide(color: kBorder))), child: Row(children: [Expanded(child: TextField(controller: _ctrl, style: const TextStyle(color: kText1, fontSize: 12), onSubmitted: (_) => _ask(), decoration: InputDecoration(hintText: 'Ask anything about your club...', hintStyle: const TextStyle(color: kText3, fontSize: 12), filled: true, fillColor: kBg2, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kBorder)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9)))), const SizedBox(width: 8), GestureDetector(onTap: _ask, child: Container(width: 36, height: 36, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.send_rounded, size: 16, color: Colors.black)))])),
    ])));
  }
}

// ── AI MESSAGE BODY — renders URLs as tappable links ───────────
class _AiMessageBody extends StatelessWidget {
  final String text;
  const _AiMessageBody({required this.text});

  static final _urlRegex = RegExp(r'https?://[^\s]+', caseSensitive: false);

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    int last = 0;
    for (final match in _urlRegex.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }
      final url = match.group(0)!;
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: GestureDetector(
          onTap: () async {
            final uri = Uri.tryParse(url);
            if (uri != null) {
              try { await launchUrl(uri, mode: LaunchMode.externalApplication); }
              catch (_) { Clipboard.setData(ClipboardData(text: url)); }
            }
          },
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: kBlue.withOpacity(.1), border: Border.all(color: kBlue.withOpacity(.3)), borderRadius: BorderRadius.circular(6)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.open_in_new_rounded, size: 11, color: kBlue),
              const SizedBox(width: 5),
              Flexible(child: Text(url, style: const TextStyle(fontSize: 10, color: kBlue, decoration: TextDecoration.underline, decorationColor: kBlue), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
      ));
      last = match.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return RichText(text: TextSpan(style: const TextStyle(fontSize: 12, color: Color(0xFFC8C0A8), height: 1.65), children: spans));
  }
}

// ── STATS SCREEN ───────────────────────────────────────────────
class StatsScreen extends StatefulWidget {
  final String clubId, clubName;
  const StatsScreen({super.key, required this.clubId, required this.clubName});
  @override State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Map<String, int> _counts = {}; List<Map> _contributors = []; int _total = 0, _members = 0; bool _loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final entries = await supabase.from('entries').select('type,member_id,members(display_name)').eq('club_id', widget.clubId);
      final mems = await supabase.from('members').select('id').eq('club_id', widget.clubId).eq('status', 'approved');
      final counts = <String, int>{}; final contribs = <String, Map>{};
      for (final e in (entries as List)) { final t = e['type'] ?? 'note'; counts[t] = (counts[t] ?? 0) + 1; final mid = e['member_id'] ?? ''; final mname = (e['members'] as Map?)?['display_name'] ?? 'Unknown'; if (!contribs.containsKey(mid)) contribs[mid] = {'name': mname, 'count': 0}; contribs[mid]!['count'] = (contribs[mid]!['count'] as int) + 1; }
      final sortedC = contribs.values.toList()..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
      setState(() { _counts = counts; _total = (entries).length; _members = (mems as List).length; _contributors = sortedC.take(5).toList(); _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Knowledge health', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -.5)), Text('${widget.clubName.toUpperCase()} · ${DateTime.now().year}', style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: .5))])),
      _loading ? const Expanded(child: Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5))) : Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(children: [
        Row(children: [Expanded(child: _BentoCard(num: '$_total', label: 'Entries', glow: true)), const SizedBox(width: 8), Expanded(child: _BentoCard(num: '$_members', label: 'Members'))]),
        const SizedBox(height: 8),
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(14)), child: Column(children: [const Align(alignment: Alignment.centerLeft, child: Text('BREAKDOWN', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500))), const SizedBox(height: 10), ...typeColors.entries.where((e) => (_counts[e.key] ?? 0) > 0).map((e) => _BarRow(label: typeLabels[e.key] ?? e.key, count: _counts[e.key] ?? 0, max: _total == 0 ? 1 : _total, color: e.value))])),
        const SizedBox(height: 8),
        if (_contributors.isNotEmpty) Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('CONTRIBUTORS', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)), const SizedBox(height: 10), ..._contributors.map((c) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.08), border: Border.all(color: kGold.withOpacity(.2))), child: Center(child: Text((c['name'] as String)[0], style: const TextStyle(fontSize: 10, color: kGold)))), const SizedBox(width: 10), Expanded(child: Text(c['name'] as String, style: const TextStyle(fontSize: 12, color: kText1))), Text('${c['count']} entries', style: const TextStyle(fontSize: 10, color: kText3))])))])),
      ]))),
    ])));
  }
}

class _BentoCard extends StatelessWidget {
  final String num, label; final bool glow;
  const _BentoCard({required this.num, required this.label, this.glow = false});
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(num, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w200, color: kGold, letterSpacing: -1)), const SizedBox(height: 4), Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: 1))]));
}

class _BarRow extends StatelessWidget {
  final String label; final int count, max; final Color color;
  const _BarRow({required this.label, required this.count, required this.max, required this.color});
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [SizedBox(width: 56, child: Text(label.toUpperCase(), textAlign: TextAlign.right, style: const TextStyle(fontSize: 8, color: kText3, letterSpacing: .5))), const SizedBox(width: 8), Expanded(child: Container(height: 4, decoration: BoxDecoration(color: kBg3, borderRadius: BorderRadius.circular(2)), child: FractionallySizedBox(widthFactor: count / max, alignment: Alignment.centerLeft, child: Container(decoration: BoxDecoration(color: color.withOpacity(.75), borderRadius: BorderRadius.circular(2)))))), const SizedBox(width: 6), SizedBox(width: 16, child: Text('$count', style: const TextStyle(fontSize: 9, color: kText3)))]));
}

// ── HANDOVER SCREEN — with real PDF generation ─────────────────
class HandoverScreen extends StatefulWidget {
  final String clubId, clubName;
  const HandoverScreen({super.key, required this.clubId, required this.clubName});
  @override State<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends State<HandoverScreen> {
  Map<String, List<Map>> _grouped = {};
  Map<String, List<Map>> _byYear = {};
  bool _loading = true; bool _generatingPdf = false;
  String? _aiSummary; bool _generatingSummary = false;
  static const _groqKey = 'YOUR_GROQ_API_KEY_HERE';

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final r = await supabase.from('entries').select('type,title,body,metadata,created_at,members(display_name)').eq('club_id', widget.clubId).order('created_at', ascending: false);
      final g = <String, List<Map>>{};
      final y = <String, List<Map>>{};
      for (final e in (r as List)) {
        final t = e['type'] ?? 'note';
        g.putIfAbsent(t, () => []).add(Map<String, dynamic>.from(e));
        final year = DateTime.parse(e['created_at']).year.toString();
        y.putIfAbsent(year, () => []).add(Map<String, dynamic>.from(e));
      }
      setState(() { _grouped = g; _byYear = y; _loading = false; });
      _generateAiSummary(List<Map>.from(r));
    } catch (_) { setState(() => _loading = false); }
  }

  Future<void> _generateAiSummary(List<Map> entries) async {
    setState(() => _generatingSummary = true);
    try {
      final context = entries.map((e) {
        final meta = e['metadata'] as Map? ?? {};
        final year = DateTime.parse(e['created_at']).year;
        final type = (e['type'] ?? 'note').toUpperCase();
        final parts = <String>[];
        if ((e['title'] ?? '').isNotEmpty) parts.add(e['title']);
        if ((e['body'] ?? '').isNotEmpty) parts.add(e['body']);
        if (meta['phone'] != null) parts.add('Phone: ${meta['phone']}');
        if (meta['url'] != null && meta['filename'] == null) parts.add('URL: ${meta['url']}');
        return '[$year][$type] ${parts.join(' | ')}';
      }).join('\n');

      final res = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $_groqKey'},
        body: jsonEncode({
          'model': 'llama-3.1-8b-instant',
          'max_tokens': 600,
          'messages': [
            {'role': 'system', 'content': 'You are an analyst for a student club. Given the club entries, write a concise handover report summary in 4-6 sentences covering: what the club did, key contacts, important resources, and recommendations for the next batch. Be specific and practical.'},
            {'role': 'user', 'content': 'Club entries:\n$context\n\nWrite the handover summary:'},
          ],
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() { _aiSummary = data['choices'][0]['message']['content'].toString().trim(); _generatingSummary = false; });
      } else { setState(() => _generatingSummary = false); }
    } catch (_) { setState(() => _generatingSummary = false); }
  }

  Future<void> _generatePdf() async {
    setState(() => _generatingPdf = true);
    try {
      final pdfBytes = await _PdfGenerator.generateHandover(
        clubName: widget.clubName, clubCode: '',
        grouped: _grouped, byYear: _byYear, aiSummary: _aiSummary,
      );
      if (mounted) {
        setState(() => _generatingPdf = false);
        Navigator.push(context, MaterialPageRoute(builder: (_) => _PdfPreviewScreen(pdfBytes: pdfBytes, clubName: widget.clubName, aiSummary: _aiSummary, byYear: _byYear, grouped: _grouped)));
      }
    } catch (e) {
      setState(() => _generatingPdf = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PDF generation failed: $e'), backgroundColor: kRed));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Handover report', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w200, color: kText1, letterSpacing: -.5)), const Text('FOR NEXT BATCH', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: .5))])),
      _loading ? const Expanded(child: Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5)))
          : Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: Column(children: [

        // ── AI SUMMARY BOX ──
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: kGold.withOpacity(.05), border: Border.all(color: kGold.withOpacity(.2)), borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.auto_awesome_outlined, size: 12, color: kGold), const SizedBox(width: 6), const Text('AI ANALYSIS', style: TextStyle(fontSize: 9, color: kGold, letterSpacing: 1.5, fontWeight: FontWeight.w600)), if (_generatingSummary) ...[const Spacer(), const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1, color: kGold))]]),
            const SizedBox(height: 8),
            _generatingSummary
                ? const Text('Generating AI summary...', style: TextStyle(fontSize: 11, color: kText3))
                : Text(_aiSummary ?? 'No entries to analyze yet.', style: const TextStyle(fontSize: 12, color: kText2, height: 1.6)),
          ]),
        ),

        // ── YEAR-WISE SECTIONS ──
        ..._byYear.entries.toList().reversed.map((yearEntry) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
            Container(width: 3, height: 14, decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            Text(yearEntry.key, style: const TextStyle(fontSize: 11, color: kGold, fontWeight: FontWeight.w600, letterSpacing: 1)),
            const SizedBox(width: 8),
            Text('${yearEntry.value.length} entries', style: const TextStyle(fontSize: 9, color: kText3)),
          ])),
          ...(() {
            final byType = <String, List<Map>>{};
            for (final e in yearEntry.value) { final t = e['type'] ?? 'note'; byType.putIfAbsent(t, () => []).add(e); }
            return byType.entries.map((e) => _HandoverSection(type: e.key, items: e.value));
          })(),
          const SizedBox(height: 8),
        ])),

        if (_grouped.isNotEmpty) ...[
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _generatingPdf ? null : _generatePdf,
            child: Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(color: _generatingPdf ? kGold.withOpacity(.4) : kGold, borderRadius: BorderRadius.circular(14)),
              child: _generatingPdf
                  ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)), SizedBox(width: 10), Text('Generating PDF...', style: TextStyle(fontSize: 13, color: Colors.black, fontWeight: FontWeight.w500))])
                  : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.picture_as_pdf_outlined, size: 16, color: Colors.black), SizedBox(width: 8), Text('Generate PDF Report', style: TextStyle(fontSize: 13, color: Colors.black, fontWeight: FontWeight.w500))]),
            ),
          ),
          const SizedBox(height: 10),
          _GhostButton(label: 'Share with new leadership', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Share link copied!'), backgroundColor: kBg2))),
        ],
      ]))),
    ])));
  }
}

class _HandoverSection extends StatelessWidget {
  final String type; final List<Map> items;
  const _HandoverSection({required this.type, required this.items});
  static const _icons = {'contact': Icons.person_outline, 'vendor': Icons.store_outlined, 'sponsor': Icons.star_outline_rounded, 'link': Icons.link_rounded, 'file': Icons.insert_drive_file_outlined, 'image': Icons.image_outlined, 'event': Icons.event_outlined, 'email': Icons.email_outlined, 'lesson': Icons.lightbulb_outline, 'decision': Icons.gavel_outlined, 'note': Icons.notes_rounded};
  @override
  Widget build(BuildContext context) {
    final color = typeColors[type] ?? kText3; final icon = _icons[type] ?? Icons.circle_outlined;
    return Container(decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(14)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.all(12), child: Row(children: [Container(width: 22, height: 22, decoration: BoxDecoration(color: color.withOpacity(.08), border: Border.all(color: color.withOpacity(.15)), borderRadius: BorderRadius.circular(7)), child: Icon(icon, size: 12, color: color)), const SizedBox(width: 8), Text('${typeLabels[type] ?? type}s'.toUpperCase(), style: const TextStyle(fontSize: 10, color: Color(0xFFC8C0A8), letterSpacing: .3))])),
      const Divider(height: 1, color: kBorder),
      ...items.take(5).map((e) {
        final meta = e['metadata'] as Map? ?? {}; var text = e['title'] ?? e['body'] ?? '';
        if (meta['phone']    != null) text += ' · ${meta['phone']}';
        if (meta['filename'] != null) {
          text += ' · ${meta['filename']}';
        } else if (meta['url'] != null) text += ' · ${meta['url']}';
        if (meta['to']       != null) text += ' · ${meta['to']}';
        return Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBorder))), child: Text(text, style: const TextStyle(fontSize: 11, color: kText2, height: 1.5)));
      }),
    ]));
  }
}

// ── LEAD CONTROLS ──────────────────────────────────────────────
class LeadControlsScreen extends StatefulWidget {
  final String clubId, memberId, clubCode; final bool isLead;
  const LeadControlsScreen({super.key, required this.clubId, required this.memberId, required this.clubCode, required this.isLead});
  @override State<LeadControlsScreen> createState() => _LeadControlsScreenState();
}

class _LeadControlsScreenState extends State<LeadControlsScreen> {
  List<Map> _members = [];
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { final r = await supabase.from('members').select().eq('club_id', widget.clubId).order('joined_at'); setState(() => _members = List<Map>.from(r)); }
  Future<void> _remove(String id, String name) async { final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(backgroundColor: kBg2, title: const Text('Remove member?', style: TextStyle(color: kText1, fontSize: 15)), content: Text('$name will lose access.', style: const TextStyle(color: kText2)), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel', style: TextStyle(color: kText2))), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove', style: TextStyle(color: Colors.redAccent)))])); if (ok == true) { await supabase.from('members').delete().eq('id', id); _load(); } }
  Future<void> _approve(String id) async { await supabase.from('members').update({'status': 'approved'}).eq('id', id); _load(); }
  Future<void> _reject(String id) async { await supabase.from('members').update({'status': 'rejected'}).eq('id', id); await Future.delayed(const Duration(seconds: 2)); await supabase.from('members').delete().eq('id', id); _load(); }

  @override
  Widget build(BuildContext context) {
    final pending  = _members.where((m) => (m['status'] ?? 'approved') == 'pending').toList();
    final approved = _members.where((m) => (m['status'] ?? 'approved') == 'approved').toList();
    return Scaffold(backgroundColor: kBg0, appBar: _darkAppBar('Club controls'), body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
      Container(width: double.infinity, padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1E1040), Color(0xFF3D1060)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF4A2090))), child: Column(children: [
        const Text('CLUB INVITE CODE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0x88C8A96E), letterSpacing: 2)), const SizedBox(height: 10),
        Text(widget.clubCode, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: kGold, letterSpacing: 10, fontFamily: 'monospace')), const SizedBox(height: 12),
        GestureDetector(onTap: () { Clipboard.setData(ClipboardData(text: widget.clubCode)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copied!'), backgroundColor: kBg2)); }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: kGold.withOpacity(.2), border: Border.all(color: kGold.withOpacity(.4)), borderRadius: BorderRadius.circular(20)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.share_outlined, color: kGold, size: 14), SizedBox(width: 6), Text('Copy & share', style: TextStyle(fontSize: 12, color: kGold, fontWeight: FontWeight.w500))]))),
      ])),
      const SizedBox(height: 20),
      if (pending.isNotEmpty) ...[
        Row(children: [const Text('PENDING REQUESTS', style: TextStyle(fontSize: 9, color: kOrange, letterSpacing: 1.5, fontWeight: FontWeight.w500)), const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: kOrange.withOpacity(.1), border: Border.all(color: kOrange.withOpacity(.3)), borderRadius: BorderRadius.circular(20)), child: Text('${pending.length}', style: const TextStyle(fontSize: 10, color: kOrange, fontWeight: FontWeight.w600)))]),
        const SizedBox(height: 8),
        ...pending.map((m) { final name = m['display_name'] as String? ?? '?'; return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kGold.withOpacity(.03), border: Border.all(color: kOrange.withOpacity(.25)), borderRadius: BorderRadius.circular(12)), child: Column(children: [Row(children: [Container(width: 32, height: 32, decoration: BoxDecoration(shape: BoxShape.circle, color: kOrange.withOpacity(.1), border: Border.all(color: kOrange.withOpacity(.3))), child: Center(child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 12, color: kOrange, fontWeight: FontWeight.w500)))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 13, color: kText1)), const Text('Wants to join', style: TextStyle(fontSize: 10, color: kOrange))]))]), const SizedBox(height: 10), Row(children: [Expanded(child: GestureDetector(onTap: () => _approve(m['id']), child: Container(padding: const EdgeInsets.symmetric(vertical: 9), decoration: BoxDecoration(color: kGreen.withOpacity(.1), border: Border.all(color: kGreen.withOpacity(.4)), borderRadius: BorderRadius.circular(8)), child: const Center(child: Text('✓  Approve', style: TextStyle(fontSize: 12, color: kGreen, fontWeight: FontWeight.w500)))))), const SizedBox(width: 8), Expanded(child: GestureDetector(onTap: () => _reject(m['id']), child: Container(padding: const EdgeInsets.symmetric(vertical: 9), decoration: BoxDecoration(color: kRed.withOpacity(.08), border: Border.all(color: kRed.withOpacity(.3)), borderRadius: BorderRadius.circular(8)), child: const Center(child: Text('✕  Reject', style: TextStyle(fontSize: 12, color: kRed, fontWeight: FontWeight.w500))))))])])); }),
        const SizedBox(height: 12), const Divider(color: kBorder), const SizedBox(height: 12),
      ],
      Row(children: [const Text('MEMBERS', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)), const SizedBox(width: 8), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: kGold.withOpacity(.08), border: Border.all(color: kGold.withOpacity(.2)), borderRadius: BorderRadius.circular(20)), child: Text('${approved.length}', style: const TextStyle(fontSize: 10, color: kGold, fontWeight: FontWeight.w600)))]),
      const SizedBox(height: 8),
      ...approved.map((m) { final isLead = m['is_lead'] == true; final isSelf = m['id'] == widget.memberId; final name = m['display_name'] as String? ?? '?'; return Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)), child: Row(children: [Container(width: 32, height: 32, decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.08), border: Border.all(color: kGold.withOpacity(.2))), child: Center(child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 12, color: kGold, fontWeight: FontWeight.w500)))), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 13, color: kText1, fontWeight: FontWeight.w400)), Text(isLead ? 'Club lead' : isSelf ? 'You' : 'Member', style: TextStyle(fontSize: 10, color: isLead ? kGold : kText3))])), if (isLead) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: kGold.withOpacity(.08), border: Border.all(color: kGold.withOpacity(.2)), borderRadius: BorderRadius.circular(20)), child: const Text('★ Lead', style: TextStyle(fontSize: 10, color: kGold, fontWeight: FontWeight.w600))), if (!isLead && !isSelf && widget.isLead) GestureDetector(onTap: () => _remove(m['id'], name), child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: Colors.red.withOpacity(.06), border: Border.all(color: Colors.red.withOpacity(.2)), borderRadius: BorderRadius.circular(20)), child: const Text('Remove', style: TextStyle(fontSize: 10, color: Colors.redAccent, fontWeight: FontWeight.w500))))])); }),
      const SizedBox(height: 20),
      _GhostButton(label: 'Leave this club', onTap: () async { await _Session.clear(); if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false); }),
    ])));
  }
}

// ── SHARED WIDGETS ─────────────────────────────────────────────
PreferredSizeWidget _darkAppBar(String title) => AppBar(backgroundColor: kBg0, elevation: 0, iconTheme: const IconThemeData(color: kText1), title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: kText1)), bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1, color: kBorder)));

class _GoldButton extends StatelessWidget {
  final String label; final VoidCallback? onTap;
  const _GoldButton({required this.label, required this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(color: onTap == null ? kGold.withOpacity(.4) : kGold, borderRadius: BorderRadius.circular(14)), child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black, letterSpacing: .3))));
}

class _GhostButton extends StatelessWidget {
  final String label; final VoidCallback? onTap;
  const _GhostButton({required this.label, required this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(onTap: onTap, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(color: kBg2, border: Border.all(color: kGoldDim), borderRadius: BorderRadius.circular(14)), child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: kGold, letterSpacing: .3))));
}

class _DarkInput extends StatelessWidget {
  final String label, hint; final TextEditingController controller; final bool obscure; final int lines;
  const _DarkInput({required this.label, required this.hint, required this.controller, this.obscure = false, this.lines = 1});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label.toUpperCase(), style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5, fontWeight: FontWeight.w500)), const SizedBox(height: 5),
    TextField(controller: controller, obscureText: obscure, maxLines: lines, style: const TextStyle(color: kText1, fontSize: 13),
        decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: kText3, fontSize: 13), filled: true, fillColor: kBg1,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kBorder2)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kBorder2)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kGold, width: 1)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9))),
  ]);
}

// ── PROFILE SCREEN ─────────────────────────────────────────────
class ProfileScreen extends StatefulWidget {
  final String clubId, memberId, myName; final bool isLead;
  const ProfileScreen({super.key, required this.clubId, required this.memberId, required this.myName, required this.isLead});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map? _member; int _entryCount = 0; bool _loading = true;
  final _bioCtrl = TextEditingController();
  bool _editingBio = false;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final m = await supabase.from('members').select('id,display_name,is_lead,email,phone,bio,joined_at').eq('id', widget.memberId).single();
      final e = await supabase.from('entries').select('id').eq('club_id', widget.clubId).eq('member_id', widget.memberId);
      setState(() { _member = m; _entryCount = (e as List).length; _bioCtrl.text = m['bio'] ?? ''; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  Future<void> _saveBio() async {
    await supabase.from('members').update({'bio': _bioCtrl.text.trim()}).eq('id', widget.memberId);
    setState(() { _editingBio = false; if (_member != null) _member!['bio'] = _bioCtrl.text.trim(); });
  }

  Future<void> _logout() async {
    await _Session.clear();
    if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.myName;
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))),
          child: Row(children: [GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: kText2)), const SizedBox(width: 12), const Expanded(child: Text('My Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w300, color: kText1))),
            GestureDetector(onTap: _logout, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: kRed.withOpacity(.08), border: Border.all(color: kRed.withOpacity(.2)), borderRadius: BorderRadius.circular(8)), child: const Text('Logout', style: TextStyle(fontSize: 11, color: kRed)))),
          ])),
      _loading ? const Expanded(child: Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5)))
          : Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: Column(children: [

        // Avatar + name
        Center(child: Column(children: [
          Container(width: 72, height: 72, decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.1), border: Border.all(color: kGold, width: 2)),
              child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: const TextStyle(fontSize: 28, color: kGold, fontWeight: FontWeight.w600)))),
          const SizedBox(height: 12),
          Text(name, style: const TextStyle(fontSize: 20, color: kText1, fontWeight: FontWeight.w400, letterSpacing: -.3)),
          const SizedBox(height: 4),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: widget.isLead ? kGold.withOpacity(.1) : kBg2, border: Border.all(color: widget.isLead ? kGold.withOpacity(.3) : kBorder), borderRadius: BorderRadius.circular(20)),
              child: Text(widget.isLead ? '★ Club Lead' : 'Member', style: TextStyle(fontSize: 10, color: widget.isLead ? kGold : kText3, fontWeight: FontWeight.w500))),
        ])),
        const SizedBox(height: 20),

        // Stats row
        Row(children: [
          _statBox('$_entryCount', 'Entries Added'),
          const SizedBox(width: 10),
          _statBox(_member?['joined_at'] != null ? '${DateTime.parse(_member!['joined_at']).day}/${DateTime.parse(_member!['joined_at']).month}/${DateTime.parse(_member!['joined_at']).year}' : '—', 'Joined'),
        ]),
        const SizedBox(height: 14),

        // Bio
        Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [const Text('BIO', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5)), const Spacer(),
            GestureDetector(onTap: () => setState(() => _editingBio = !_editingBio), child: Text(_editingBio ? 'Cancel' : 'Edit', style: const TextStyle(fontSize: 10, color: kGold)))],
          ),
          const SizedBox(height: 8),
          if (_editingBio) ...[
            TextField(controller: _bioCtrl, maxLines: 3, style: const TextStyle(color: kText1, fontSize: 12), decoration: InputDecoration(hintText: 'Write something about yourself...', hintStyle: const TextStyle(color: kText3, fontSize: 12), filled: true, fillColor: kBg2, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kBorder2)), contentPadding: const EdgeInsets.all(10))),
            const SizedBox(height: 8),
            GestureDetector(onTap: _saveBio, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(8)), child: const Center(child: Text('Save Bio', style: TextStyle(fontSize: 12, color: Colors.black, fontWeight: FontWeight.w600))))),
          ] else
            Text(_member?['bio']?.toString().isNotEmpty == true ? _member!['bio'] : 'No bio yet. Tap Edit to add one.', style: TextStyle(fontSize: 12, color: _member?['bio']?.toString().isNotEmpty == true ? kText2 : kText3, height: 1.6)),
        ])),
        const SizedBox(height: 14),

        // Contact info
        if (_member?['email'] != null || _member?['phone'] != null)
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('CONTACT', style: TextStyle(fontSize: 9, color: kText3, letterSpacing: 1.5)),
            const SizedBox(height: 10),
            if (_member?['email'] != null) Row(children: [const Icon(Icons.email_outlined, size: 13, color: kText3), const SizedBox(width: 8), Text(_member!['email'], style: const TextStyle(fontSize: 12, color: kText2))]),
            if (_member?['phone'] != null) ...[const SizedBox(height: 6), Row(children: [const Icon(Icons.phone_outlined, size: 13, color: kText3), const SizedBox(width: 8), Text(_member!['phone'], style: const TextStyle(fontSize: 12, color: kText2))])],
          ])),

        if (widget.isLead) ...[
          const SizedBox(height: 14),
          GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LeadControlsScreen(clubId: widget.clubId, memberId: widget.memberId, clubCode: '', isLead: widget.isLead))),
              child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 13), decoration: BoxDecoration(color: kGold.withOpacity(.06), border: Border.all(color: kGold.withOpacity(.2)), borderRadius: BorderRadius.circular(12)),
                  child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.admin_panel_settings_outlined, size: 14, color: kGold), SizedBox(width: 8), Text('Lead Controls', style: TextStyle(fontSize: 13, color: kGold))]))),
        ],
      ]))),
    ])));
  }

  Widget _statBox(String value, String label) => Expanded(child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: kBorder), borderRadius: BorderRadius.circular(12)), child: Column(children: [Text(value, style: const TextStyle(fontSize: 18, color: kText1, fontWeight: FontWeight.w600)), const SizedBox(height: 2), Text(label, style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: .5))])));
}

// ── MEMBERS SCREEN ─────────────────────────────────────────────
class MembersScreen extends StatefulWidget {
  final String clubId, memberId, clubName; final bool isLead;
  const MembersScreen({super.key, required this.clubId, required this.memberId, required this.clubName, required this.isLead});
  @override State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  List<Map> _members = []; Map<String, int> _entryCounts = {}; bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final m = await supabase.from('members').select('id,display_name,is_lead,bio,joined_at').eq('club_id', widget.clubId).eq('status', 'approved').order('is_lead', ascending: false);
      final e = await supabase.from('entries').select('member_id').eq('club_id', widget.clubId);
      final counts = <String, int>{};
      for (final entry in (e as List)) { final mid = entry['member_id'] as String; counts[mid] = (counts[mid] ?? 0) + 1; }
      setState(() { _members = List<Map>.from(m as List); _entryCounts = counts; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: kBg0, body: SafeArea(child: Column(children: [
      Container(padding: const EdgeInsets.fromLTRB(18, 14, 18, 12), decoration: const BoxDecoration(color: kBg0, border: Border(bottom: BorderSide(color: kBorder))),
          child: Row(children: [GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: kText2)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w300, color: kText1)), Text('${widget.clubName} · ${_members.length} members', style: const TextStyle(fontSize: 9, color: kText3, letterSpacing: .5))]))])),
      _loading ? const Expanded(child: Center(child: CircularProgressIndicator(color: kGold, strokeWidth: 1.5)))
          : Expanded(child: ListView.builder(padding: const EdgeInsets.all(14), itemCount: _members.length, itemBuilder: (_, i) {
        final m = _members[i];
        final name = m['display_name'] as String? ?? '?';
        final isLead = m['is_lead'] == true;
        final isSelf = m['id'] == widget.memberId;
        final count = _entryCounts[m['id']] ?? 0;
        final bio = m['bio']?.toString() ?? '';
        return GestureDetector(
          onTap: () => showModalBottomSheet(context: context, backgroundColor: const Color(0xFF141414), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => Container(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 3, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(color: kText3, borderRadius: BorderRadius.circular(2))),
            Container(width: 60, height: 60, decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.1), border: Border.all(color: kGold, width: 2)), child: Center(child: Text(name[0].toUpperCase(), style: const TextStyle(fontSize: 22, color: kGold, fontWeight: FontWeight.w600)))),
            const SizedBox(height: 12),
            Text(name, style: const TextStyle(fontSize: 18, color: kText1, fontWeight: FontWeight.w400)),
            const SizedBox(height: 4),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: isLead ? kGold.withOpacity(.1) : kBg2, border: Border.all(color: isLead ? kGold.withOpacity(.3) : kBorder), borderRadius: BorderRadius.circular(20)), child: Text(isLead ? '★ Club Lead' : isSelf ? 'You' : 'Member', style: TextStyle(fontSize: 10, color: isLead ? kGold : kText3))),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.library_books_outlined, size: 13, color: kText3), const SizedBox(width: 6), Text('$count entries added', style: const TextStyle(fontSize: 12, color: kText2))]),
            if (bio.isNotEmpty) ...[const SizedBox(height: 10), Text(bio, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kText3, height: 1.5))],
            const SizedBox(height: 16),
          ]))),
          child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: kBg1, border: Border.all(color: isLead ? kGold.withOpacity(.2) : kBorder), borderRadius: BorderRadius.circular(12)), child: Row(children: [
            Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, color: kGold.withOpacity(.08), border: Border.all(color: isLead ? kGold.withOpacity(.3) : kBorder)), child: Center(child: Text(name[0].toUpperCase(), style: TextStyle(fontSize: 15, color: isLead ? kGold : kText2, fontWeight: FontWeight.w600)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text(name, style: const TextStyle(fontSize: 13, color: kText1, fontWeight: FontWeight.w400)), if (isSelf) ...[const SizedBox(width: 6), Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: kBlue.withOpacity(.1), borderRadius: BorderRadius.circular(4)), child: const Text('You', style: TextStyle(fontSize: 8, color: kBlue)))]]),
              const SizedBox(height: 2),
              Text(bio.isNotEmpty ? bio : (isLead ? 'Club Lead' : 'Member'), style: const TextStyle(fontSize: 10, color: kText3), overflow: TextOverflow.ellipsis),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (isLead) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: kGold.withOpacity(.08), border: Border.all(color: kGold.withOpacity(.2)), borderRadius: BorderRadius.circular(20)), child: const Text('★ Lead', style: TextStyle(fontSize: 9, color: kGold, fontWeight: FontWeight.w600))),
              const SizedBox(height: 4),
              Text('$count entries', style: const TextStyle(fontSize: 9, color: kText3)),
            ]),
          ])),
        );
      })),
    ])));
  }
}

import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/health_profile.dart';
import '../utils/app_dates.dart';
import 'cycle_report.dart';

const _plum = PdfColor.fromInt(0xFF5B2C5F);
const _rose = PdfColor.fromInt(0xFFC0567A);
const _muted = PdfColor.fromInt(0xFF6E6170);
const _line = PdfColor.fromInt(0xFFE6D9E6);
const _wash = PdfColor.fromInt(0xFFFBF5F8);

/// Lays out [data] as an A4 PDF a doctor can read in a minute: summary
/// numbers first, then the period table, symptoms, contraception and
/// (only if she chose to include them) diary notes.
Future<Uint8List> buildCycleReportPdf(CycleReportData data) async {
  Future<pw.Font?> font(String path) async {
    try {
      return pw.Font.ttf(await rootBundle.load(path));
    } catch (_) {
      return null; // falls back to the built-in Helvetica
    }
  }

  final regular = await font('assets/fonts/Montserrat-Regular.ttf');
  final bold = await font('assets/fonts/Montserrat-SemiBold.ttf');
  final urdu = await font('assets/fonts/NotoNaskhArabic-Regular.ttf');

  final doc = pw.Document(
    title: 'Cycle report - ${data.name}',
    author: 'Wellness Saheli',
  );

  final theme = pw.ThemeData.withFont(
    base: regular,
    bold: bold,
    fontFallback: [?urdu],
  );

  pw.Widget heading(String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
    child: pw.Text(
      t.toUpperCase(),
      style: pw.TextStyle(
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        color: _plum,
        letterSpacing: 1,
      ),
    ),
  );

  pw.Widget stat(String label, String value) => pw.Expanded(
    child: pw.Container(
      margin: const pw.EdgeInsets.only(right: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _wash,
        border: pw.Border.all(color: _line),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: _muted)),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: _plum,
            ),
          ),
        ],
      ),
    ),
  );

  String fmt(double? v, {String unit = ''}) =>
      v == null ? '-' : '${v.toStringAsFixed(v % 1 == 0 ? 0 : 1)}$unit';

  final patient = <String>[
    data.name.isEmpty ? 'Name not set' : data.name,
    if (data.ageYrs != null) '${data.ageYrs} years',
    if (data.bmi != null) 'BMI ${data.bmi!.toStringAsFixed(1)}',
  ].join('  ·  ');

  doc.addPage(
    pw.MultiPage(
      theme: theme,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Self-reported data from the Wellness Saheli app. Not a diagnosis.',
            style: const pw.TextStyle(fontSize: 7, color: _muted),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: _muted),
          ),
        ],
      ),
      build: (context) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Menstrual cycle report',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: _plum,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(patient, style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  '${formatShortDate(data.from)} to ${formatShortDate(data.to)}',
                  style: const pw.TextStyle(fontSize: 9, color: _muted),
                ),
                pw.Text(
                  'Created ${formatShortDate(data.generatedOn)}',
                  style: const pw.TextStyle(fontSize: 9, color: _muted),
                ),
              ],
            ),
          ],
        ),
        pw.Divider(color: _rose, thickness: 1.2, height: 18),

        heading('Summary'),
        pw.Row(
          children: [
            stat('Periods recorded', '${data.periods.length}'),
            stat('Average cycle', fmt(data.averageCycleLength, unit: ' days')),
            stat(
              'Cycle range',
              data.shortestCycle == null
                  ? '-'
                  : '${data.shortestCycle}-${data.longestCycle} days',
            ),
            stat(
              'Average period',
              fmt(data.averagePeriodLength, unit: ' days'),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Tracker settings: ${data.settingsCycleLength}-day cycle, '
          '${data.settingsPeriodLength}-day period. Days with any log: '
          '${data.loggedDays}.',
          style: const pw.TextStyle(fontSize: 8, color: _muted),
        ),

        if (data.notes.isNotEmpty) ...[
          heading('Worth discussing'),
          for (final n in data.notes)
            pw.Bullet(text: n, style: const pw.TextStyle(fontSize: 10)),
        ],

        heading('Periods'),
        if (data.periods.isEmpty)
          pw.Text(
            'No periods were logged in this time.',
            style: const pw.TextStyle(fontSize: 10, color: _muted),
          )
        else
          pw.TableHelper.fromTextArray(
            headers: ['Start date', 'Period length', 'Cycle length'],
            data: [
              for (final p in data.periods.reversed)
                [
                  formatFullWeekdayDate(p.start),
                  '${p.days} day${p.days == 1 ? '' : 's'}',
                  p.cycleLength == null ? 'current' : '${p.cycleLength} days',
                ],
            ],
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: _plum),
            cellStyle: const pw.TextStyle(fontSize: 9),
            rowDecoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _line)),
            ),
            cellAlignment: pw.Alignment.centerLeft,
          ),

        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  heading('Most logged symptoms'),
                  if (data.topSymptoms.isEmpty)
                    pw.Text(
                      'None logged.',
                      style: const pw.TextStyle(fontSize: 10, color: _muted),
                    )
                  else
                    for (final s in data.topSymptoms)
                      pw.Text(
                        '${s.key}: ${s.value} day${s.value == 1 ? '' : 's'}',
                        style: const pw.TextStyle(fontSize: 10),
                      ),
                ],
              ),
            ),
            pw.SizedBox(width: 16),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  heading('Flow'),
                  if (data.flowDays.isEmpty)
                    pw.Text(
                      'Not logged.',
                      style: const pw.TextStyle(fontSize: 10, color: _muted),
                    )
                  else
                    for (final level in const [
                      'Spotting',
                      'Light',
                      'Medium',
                      'Heavy',
                    ])
                      if (data.flowDays[level] != null)
                        pw.Text(
                          '$level: ${data.flowDays[level]} days',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                  heading('Mood'),
                  if (data.moods.isEmpty)
                    pw.Text(
                      'Not logged.',
                      style: const pw.TextStyle(fontSize: 10, color: _muted),
                    )
                  else
                    pw.Text(
                      data.moods
                          .take(5)
                          .map((m) => '${m.key} ${m.value}')
                          .join(', '),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (data.stressLevel != null)
                    pw.Text(
                      'Self-rated stress: ${data.stressLevel} of 5',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                ],
              ),
            ),
          ],
        ),

        heading('Contraception'),
        pw.Text(
          'Current method: ${data.currentContraception ?? 'none recorded'}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        for (final c in data.contraceptionChanges)
          pw.Text(
            '${formatShortDate(c.date)}: ${c.method}'
            '${c.note == null || c.note!.isEmpty ? '' : ' (${c.note})'}',
            style: const pw.TextStyle(fontSize: 9, color: _muted),
          ),

        if (data.latestPcosCheck != null) ...[
          heading('PCOS screening in the app'),
          pw.Text(
            '${formatShortDate(data.latestPcosCheck!.date)}: '
            '${PcosBand.of(data.latestPcosCheck!.pcosProbability).label} '
            '(model probability '
            '${(data.latestPcosCheck!.pcosProbability * 100).round()}%). '
            'This is a screening estimate, not a diagnosis.',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],

        if (data.diaryNotes.isNotEmpty) ...[
          heading('Diary notes she chose to share'),
          for (final e in data.diaryNotes.take(20))
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    formatFullWeekdayDate(e.date),
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: _muted,
                    ),
                  ),
                  pw.Text(e.text, style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
        ],
      ],
    ),
  );

  return doc.save();
}

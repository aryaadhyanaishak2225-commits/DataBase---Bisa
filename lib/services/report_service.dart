import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/customer.dart';

class ReportService {
  static final NumberFormat _money = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final DateFormat _date = DateFormat('dd/MM/yyyy');

  static Future<Uint8List> createPdf({
    required List<Customer> customers,
    required String title,
    required DateTime start,
    required DateTime endExclusive,
  }) async {
    final pdf = pw.Document();
    final totalLimit = customers.fold<int>(0, (sum, item) => sum + item.limitAmount);
    final vasCounts = <String, int>{
      'Aman+': 0,
      'Santai 12': 0,
      'Santai 24': 0,
      'TECPRO': 0,
    };
    for (final customer in customers) {
      for (final item in customer.vas) {
        vasCounts[item] = (vasCounts[item] ?? 0) + 1;
      }
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: PdfColors.indigo, width: 2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('DATA BISA', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
                pw.Text('Laporan data pengajuan konsumen', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              ]),
              pw.Text(title, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text('Halaman ${context.pageNumber} dari ${context.pagesCount}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
        ),
        build: (context) => [
          pw.SizedBox(height: 12),
          pw.Text(
            '${_date.format(start)} - ${_date.format(endExclusive.subtract(const Duration(days: 1)))}',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 10),
          pw.Row(children: [
            _summaryBox('Total pengajuan', '${customers.length} konsumen'),
            pw.SizedBox(width: 10),
            _summaryBox('Total limit', _money.format(totalLimit)),
            pw.SizedBox(width: 10),
            _summaryBox('Rata-rata limit', _money.format(customers.isEmpty ? 0 : totalLimit ~/ customers.length)),
          ]),
          pw.SizedBox(height: 14),
          pw.Text('Ringkasan VAS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
          pw.SizedBox(height: 5),
          pw.Wrap(
            spacing: 16,
            children: vasCounts.entries.map((entry) => pw.Text('${entry.key}: ${entry.value}', style: const pw.TextStyle(fontSize: 9))).toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Text('Daftar konsumen', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
          pw.SizedBox(height: 6),
          if (customers.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.all(12),
              child: pw.Text('Tidak ada data pengajuan pada periode ini.', style: const pw.TextStyle(fontSize: 10)),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.5),
                1: const pw.FlexColumnWidth(1.15),
                2: const pw.FlexColumnWidth(1.35),
                3: const pw.FlexColumnWidth(0.9),
                4: const pw.FlexColumnWidth(1.2),
                5: const pw.FlexColumnWidth(1.25),
                6: const pw.FlexColumnWidth(1.15),
                7: const pw.FlexColumnWidth(0.8),
                8: const pw.FlexColumnWidth(0.8),
                9: const pw.FlexColumnWidth(1.2),
              },
              children: [
                _tableRow(['Nama', 'No. Telepon', 'No. Kontrak', 'Tanggal', 'Limit', 'Promo', 'VAS', 'Tenor', 'Sisa', 'HP'], header: true),
                ...customers.map((c) => _tableRow([
                      c.name,
                      c.phone,
                      c.contractNumber,
                      _date.format(c.submissionDate),
                      _money.format(c.limitAmount),
                      c.promo.isEmpty ? '-' : c.promo,
                      c.vas.isEmpty ? '-' : c.vas.join(', '),
                      '${c.tenorMonths} bln',
                      '${c.remainingMonthsAt(DateTime.now())} bln',
                      c.device.isEmpty ? '-' : c.device,
                    ])),
              ],
            ),
          pw.SizedBox(height: 12),
          pw.Text('Catatan: Sisa cicilan merupakan estimasi berdasarkan tanggal pengajuan dan tenor yang diinput.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          pw.Text('Dibuat pada ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        ],
      ),
    );
    return pdf.save();
  }

  static pw.Widget _summaryBox(String label, String value) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.indigo50,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: PdfColors.indigo100),
          ),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.indigo900)),
          ]),
        ),
      );

  static pw.TableRow _tableRow(List<String> values, {bool header = false}) => pw.TableRow(
        decoration: pw.BoxDecoration(color: header ? PdfColors.indigo100 : PdfColors.white),
        children: values
            .map((value) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                  child: pw.Text(
                    value,
                    style: pw.TextStyle(fontSize: header ? 7.5 : 7, fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal),
                  ),
                ))
            .toList(),
      );
}

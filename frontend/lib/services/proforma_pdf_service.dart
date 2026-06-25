import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/config/app_env.dart';
import '../domain/models/proforma.dart';

class ProformaPdfService {
  Future<Uint8List> buildPdf({
    required String customerName,
    required String note,
    required List<ProformaItem> items,
    required double total,
    String currencyLocale = 'es_PE',
    String currencySymbol = 'S/',
  }) async {
    final doc = pw.Document();
    final currency = NumberFormat.currency(
      locale: currencyLocale,
      symbol: currencySymbol,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(
                AppEnv.storeName,
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Text('Proforma: ${DateTime.now().toIso8601String()}'),
            pw.SizedBox(height: 8),
            pw.Text('Cliente: ${customerName.isEmpty ? 'Consumidor final' : customerName}'),
            if (note.isNotEmpty) pw.Text('Nota: $note'),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: const ['Producto', 'Cant.', 'Precio', 'Subtotal'],
              data: items
                  .map(
                    (e) => [
                      e.name,
                      e.qty.toString(),
                      currency.format(e.price),
                      currency.format(e.subtotal),
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 20),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Total: ${currency.format(total)}',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ];
        },
      ),
    );

    return doc.save();
  }
}

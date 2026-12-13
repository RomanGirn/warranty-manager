import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../l10n/app_localizations.dart';
import '../models/warranty_item.dart';
import 'file_downloader.dart';

class ExportOptions {
  final bool isPdf;
  final String fileName;
  final String ownerName;
  final bool includeReceiptScans;
  final bool includeTechDetails;
  final bool fieldTitleCategory;
  final bool fieldDatePrice;
  final bool fieldWarrantyStatus;
  final bool fieldSerialBrand;

  const ExportOptions({
    required this.isPdf,
    required this.fileName,
    required this.ownerName,
    this.includeReceiptScans = true,
    this.includeTechDetails = true,
    this.fieldTitleCategory = true,
    this.fieldDatePrice = true,
    this.fieldWarrantyStatus = true,
    this.fieldSerialBrand = true,
  });
}

/// Generates real PDF (with Cyrillic-capable Roboto font) and UTF-8 CSV files
/// and triggers browser download / local file save.
class ExportService {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<(pw.Font, pw.Font)> _loadFonts() async {
    if (_regularFont != null && _boldFont != null) {
      return (_regularFont!, _boldFont!);
    }
    final regularData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
    _regularFont = pw.Font.ttf(regularData);
    _boldFont = pw.Font.ttf(boldData);
    return (_regularFont!, _boldFont!);
  }

  /// Ensures filename ends with the expected extension.
  static String normalizeFileName(String raw, {required bool isPdf}) {
    final ext = isPdf ? '.pdf' : '.csv';
    var name = raw.trim();
    if (name.isEmpty) {
      name = 'Warranty_Report$ext';
    } else if (!name.toLowerCase().endsWith(ext)) {
      final dot = name.lastIndexOf('.');
      if (dot > 0) {
        name = '${name.substring(0, dot)}$ext';
      } else {
        name = '$name$ext';
      }
    }
    return name;
  }

  /// Generates and downloads the full warranty report (PDF or CSV).
  static Future<String> exportReport({
    required List<WarrantyItem> items,
    required ExportOptions options,
    required AppLocalizations l10n,
  }) async {
    final fileName = normalizeFileName(options.fileName, isPdf: options.isPdf);
    final Uint8List bytes;
    final String mimeType;

    if (options.isPdf) {
      bytes = await buildPdfReport(
        items: items,
        options: options,
        l10n: l10n,
      );
      mimeType = 'application/pdf';
    } else {
      bytes = buildCsvReport(
        items: items,
        options: options,
        l10n: l10n,
      );
      mimeType = 'text/csv;charset=utf-8';
    }

    return downloadFileBytes(
      bytes: bytes,
      fileName: fileName,
      mimeType: mimeType,
    );
  }

  /// Generates and downloads a single receipt/warranty document PDF.
  static Future<String> exportSingleDocument({
    required WarrantyItem item,
    required WarrantyDocument document,
    required AppLocalizations l10n,
  }) async {
    final bytes = await buildSingleDocumentPdf(
      item: item,
      document: document,
      l10n: l10n,
    );
    final fileName = normalizeFileName(document.title, isPdf: true);
    return downloadFileBytes(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
    );
  }

  /// Builds a styled multi-page PDF document with full Ukrainian & English support.
  static Future<Uint8List> buildPdfReport({
    required List<WarrantyItem> items,
    required ExportOptions options,
    required AppLocalizations l10n,
  }) async {
    final (regular, bold) = await _loadFonts();
    final isEn = l10n.isEnglish;
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}';

    final doc = pw.Document(
      title: l10n.get('app.title'),
      author: options.ownerName,
    );

    final accentColor = PdfColor.fromHex('#4F46E5');
    final lightBg = PdfColor.fromHex('#F4F6FA');
    final borderColor = PdfColor.fromHex('#E2E8F0');
    final textPrimary = PdfColor.fromHex('#0F172A');
    final textSecondary = PdfColor.fromHex('#64748B');

    final activeCount =
        items.where((i) => i.status == WarrantyStatus.active).length;
    final expiredCount =
        items.where((i) => i.status == WarrantyStatus.expired).length;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(
          base: regular,
          bold: bold,
        ),
        header: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 16),
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            color: lightBg,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            border: pw.Border.all(color: borderColor),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    l10n.get('app.title'),
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 18,
                      color: accentColor,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    l10n.get('export.preview.archive'),
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 11,
                      color: textPrimary,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    l10n.get('export.preview.owner', params: {
                      'owner': options.ownerName,
                      'count': '${items.length}',
                    }),
                    style: pw.TextStyle(fontSize: 9.5, color: textSecondary),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    isEn ? 'Generated: $dateStr' : 'Сформовано: $dateStr',
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 9.5,
                      color: textPrimary,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    '${l10n.get('summary.active', params: {'count': '$activeCount'})}  |  '
                    '${l10n.get('summary.expired', params: {'count': '$expiredCount'})}',
                    style: pw.TextStyle(fontSize: 9, color: textSecondary),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    l10n.get('export.preview.encryption'),
                    style: pw.TextStyle(fontSize: 8.5, color: accentColor),
                  ),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 12),
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: borderColor)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${l10n.get('app.title')} • SafeBox',
                style: pw.TextStyle(fontSize: 8.5, color: textSecondary),
              ),
              pw.Text(
                isEn
                    ? 'Page ${context.pageNumber} of ${context.pagesCount}'
                    : 'Сторінка ${context.pageNumber} з ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8.5, color: textSecondary),
              ),
            ],
          ),
        ),
        build: (context) {
          if (items.isEmpty) {
            return [
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                alignment: pw.Alignment.center,
                child: pw.Text(
                  l10n.get('filter.empty'),
                  style: pw.TextStyle(fontSize: 12, color: textSecondary),
                ),
              ),
            ];
          }

          return items.map((item) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                border: pw.Border.all(color: borderColor),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (options.fieldTitleCategory) ...[
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            item.title,
                            style: pw.TextStyle(
                              font: bold,
                              fontSize: 12,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 8),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: pw.BoxDecoration(
                            color: lightBg,
                            borderRadius:
                                const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                          child: pw.Text(
                            l10n.category(item.category),
                            style: pw.TextStyle(
                              font: bold,
                              fontSize: 8.5,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                  ],
                  if (options.fieldDatePrice)
                    pw.Text(
                      '${isEn ? 'Purchase Date' : 'Дата придбання'}: ${item.purchaseDate}  •  '
                      '${isEn ? 'Store' : 'Магазин'}: ${item.store}  •  '
                      '${isEn ? 'Price' : 'Вартість'}: ${item.price}',
                      style: pw.TextStyle(fontSize: 9.5, color: textPrimary),
                    ),
                  if (options.fieldWarrantyStatus) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      '${isEn ? 'Warranty' : 'Гарантія'}: ${l10n.warrantyStatusLabel(item)} '
                      '(${l10n.warrantyEndLabel(item)}, ${item.warrantyDuration} ${l10n.warrantyUnit(item.warrantyUnit)})',
                      style: pw.TextStyle(
                        font: bold,
                        fontSize: 9.5,
                        color: accentColor,
                      ),
                    ),
                  ],
                  if (options.fieldSerialBrand && options.includeTechDetails) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'S/N: ${item.serialNumber}  •  '
                      '${isEn ? 'Manufacturer' : 'Виробник'}: ${item.manufacturer}  •  '
                      '${isEn ? 'Model' : 'Модель'}: ${item.model}',
                      style: pw.TextStyle(fontSize: 9, color: textSecondary),
                    ),
                  ],
                  if (options.includeReceiptScans &&
                      item.documents.isNotEmpty) ...[
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: pw.BoxDecoration(
                        color: lightBg,
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(4)),
                      ),
                      child: pw.Text(
                        '${isEn ? 'Attached documents' : 'Прикріплені документи'}: '
                        '${item.documents.map((d) => '${d.title} (${l10n.docTypeBadge(d.typeBadge)}, ${d.fileSize})').join('; ')}',
                        style: pw.TextStyle(fontSize: 8.5, color: textSecondary),
                      ),
                    ),
                  ],
                  if (item.notes.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      l10n.get('detail.notes', params: {'notes': item.notes}),
                      style: pw.TextStyle(fontSize: 8.5, color: textSecondary),
                    ),
                  ],
                ],
              ),
            );
          }).toList();
        },
      ),
    );

    return doc.save();
  }

  /// Builds a UTF-8 CSV (with BOM for Excel Cyrillic compatibility).
  static Uint8List buildCsvReport({
    required List<WarrantyItem> items,
    required ExportOptions options,
    required AppLocalizations l10n,
  }) {
    final isEn = l10n.isEnglish;
    final headers = <String>[];
    if (options.fieldTitleCategory) {
      headers.addAll(isEn ? ['Title', 'Category'] : ['Назва товару', 'Категорія']);
    }
    if (options.fieldDatePrice) {
      headers.addAll(isEn
          ? ['Purchase Date', 'Store', 'Price']
          : ['Дата придбання', 'Магазин', 'Вартість']);
    }
    if (options.fieldWarrantyStatus) {
      headers.addAll(isEn
          ? ['Warranty Status', 'Valid Until', 'Duration']
          : ['Статус гарантії', 'Діє до', 'Термін']);
    }
    if (options.fieldSerialBrand && options.includeTechDetails) {
      headers.addAll(isEn
          ? ['Manufacturer', 'Model', 'Serial Number']
          : ['Виробник', 'Модель', 'Серійний номер']);
    }
    if (options.includeReceiptScans) {
      headers.add(isEn ? 'Receipts' : 'Чеки');
    }

    final buffer = StringBuffer();
    buffer.writeln(headers.map(_escapeCsv).join(','));

    for (final item in items) {
      final row = <String>[];
      if (options.fieldTitleCategory) {
        row.addAll([item.title, l10n.category(item.category)]);
      }
      if (options.fieldDatePrice) {
        row.addAll([item.purchaseDate, item.store, item.price]);
      }
      if (options.fieldWarrantyStatus) {
        row.addAll([
          l10n.warrantyStatusLabel(item),
          l10n.warrantyEndLabel(item),
          '${item.warrantyDuration} ${l10n.warrantyUnit(item.warrantyUnit)}',
        ]);
      }
      if (options.fieldSerialBrand && options.includeTechDetails) {
        row.addAll([item.manufacturer, item.model, item.serialNumber]);
      }
      if (options.includeReceiptScans) {
        row.add(item.documents.map((d) => d.title).join('; '));
      }
      buffer.writeln(row.map(_escapeCsv).join(','));
    }

    // UTF-8 BOM + CSV text so Excel opens Ukrainian characters properly.
    final bom = [0xEF, 0xBB, 0xBF];
    final body = utf8.encode(buffer.toString());
    return Uint8List.fromList([...bom, ...body]);
  }

  /// Builds a clean PDF copy of a single receipt / warranty card document.
  static Future<Uint8List> buildSingleDocumentPdf({
    required WarrantyItem item,
    required WarrantyDocument document,
    required AppLocalizations l10n,
  }) async {
    final (regular, bold) = await _loadFonts();
    final doc = pw.Document(title: document.title);
    final accentColor = PdfColor.fromHex('#4F46E5');
    final lightBg = PdfColor.fromHex('#F4F6FA');
    final borderColor = PdfColor.fromHex('#E2E8F0');
    final textPrimary = PdfColor.fromHex('#0F172A');
    final textSecondary = PdfColor.fromHex('#64748B');

    pw.Widget row(String label, String value, {bool isBold = false}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 2,
              child: pw.Text(label,
                  style: pw.TextStyle(fontSize: 10.5, color: textSecondary)),
            ),
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                value,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  font: isBold ? bold : regular,
                  fontSize: isBold ? 12 : 10.5,
                  color: textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  l10n.get('app.title'),
                  style: pw.TextStyle(
                      font: bold, fontSize: 18, color: accentColor),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: pw.BoxDecoration(
                    color: lightBg,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Text(
                    l10n.docTypeBadge(document.typeBadge),
                    style: pw.TextStyle(
                        font: bold, fontSize: 9.5, color: accentColor),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              document.title,
              style:
                  pw.TextStyle(font: bold, fontSize: 15, color: textPrimary),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              '${l10n.get('detail.doc_added', params: {'date': document.addedDate})}  •  ${document.fileSize}',
              style: pw.TextStyle(fontSize: 10, color: textSecondary),
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(18),
              decoration: pw.BoxDecoration(
                color: lightBg,
                borderRadius:
                    const pw.BorderRadius.all(pw.Radius.circular(10)),
                border: pw.Border.all(color: borderColor),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Center(
                    child: pw.Text(
                      item.store,
                      style: pw.TextStyle(
                          font: bold, fontSize: 13, color: textPrimary),
                    ),
                  ),
                  pw.Divider(height: 20, color: borderColor),
                  row(l10n.get('detail.preview.product'), item.title),
                  row(l10n.get('detail.preview.model'), item.model),
                  row(l10n.get('detail.preview.serial'), item.serialNumber),
                  row(l10n.get('detail.preview.date'), item.purchaseDate),
                  row(
                    l10n.get('detail.preview.warranty'),
                    '${item.warrantyDuration} ${l10n.warrantyUnit(item.warrantyUnit)} (${l10n.warrantyEndLabel(item)})',
                  ),
                  pw.Divider(height: 20, color: borderColor),
                  row(l10n.get('detail.preview.total'), item.price,
                      isBold: true),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              '✓ ${l10n.docVerificationNote(document.verificationNote)}',
              style: pw.TextStyle(
                font: bold,
                fontSize: 10.5,
                color: PdfColor.fromHex('#059669'),
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static String _escapeCsv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}

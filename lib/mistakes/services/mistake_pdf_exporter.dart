import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/mistake_item.dart';
import '../models/mistake_subject.dart';

typedef MistakeSubjectLabeler = String Function(MistakeSubject subject);

class MistakePdfExporter {
  const MistakePdfExporter();

  static const chineseFontAsset = 'assets/fonts/NotoSansSC-VF.ttf';

  Future<File> exportSubjectPdf({
    required List<MistakeItem> items,
    required MistakeSubject subject,
    required MistakeSubjectLabeler subjectLabel,
  }) async {
    final fontData = await rootBundle.load(chineseFontAsset);
    final chineseFont = pw.Font.ttf(fontData);
    final document = pw.Document(
      theme: pw.ThemeData.withFont(
        base: chineseFont,
        bold: chineseFont,
        italic: chineseFont,
        boldItalic: chineseFont,
      ),
    );
    final titleStyle = pw.TextStyle(font: chineseFont, fontSize: 18);

    for (final item in items) {
      final file = File(item.imagePath);
      if (!await file.exists()) {
        continue;
      }

      final bytes = await file.readAsBytes();
      final image = pw.MemoryImage(bytes);

      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('${subjectLabel(item.subject)}错题', style: titleStyle),
                pw.SizedBox(height: 8),
                pw.Text(
                  '记录时间：${item.createdAt.year}-${item.createdAt.month.toString().padLeft(2, '0')}-${item.createdAt.day.toString().padLeft(2, '0')}',
                ),
                pw.SizedBox(height: 16),
                pw.Expanded(
                  child: pw.Center(
                    child: pw.Image(image, fit: pw.BoxFit.contain),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    final appDir = await getApplicationDocumentsDirectory();
    final exportDir = Directory('${appDir.path}/exports');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    final pdfPath =
        '${exportDir.path}/${subjectLabel(subject)}错题集_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final pdfFile = File(pdfPath);
    await pdfFile.writeAsBytes(await document.save());
    return pdfFile;
  }
}

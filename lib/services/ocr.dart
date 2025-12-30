import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Future<void> extract_text(File inputFile) async {
  try {
    final PdfDocument document = PdfDocument(inputBytes: inputFile.readAsBytesSync());
    String extracted = PdfTextExtractor(document).extractText();
    print('Extracted text: $extracted');
  } catch (e) {
    print('Error: $e');
  }
}

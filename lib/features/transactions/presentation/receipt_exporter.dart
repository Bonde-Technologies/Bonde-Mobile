import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

final _receiptOwnerKey = Object();
Future<T> withReceiptExportOwner<T>(
  bool Function() active,
  Future<T> Function() action,
) => runZoned(action, zoneValues: {_receiptOwnerKey: active});

/// Uses a raster of the receipt so all currencies and app fonts survive export.
class ReceiptExporter {
  Future<void> share(
    Uint8List png, {
    required String id,
    required bool pdf,
    required Rect origin,
  }) async {
    final active = Zone.current[_receiptOwnerKey] as bool Function()?;
    if (active?.call() == false) return;
    final bytes = pdf ? await createPdf(png) : png;
    if (active?.call() == false) return;
    final extension = pdf ? 'pdf' : 'png';
    final name =
        'bonde-receipt-${id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.$extension';
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            mimeType: pdf ? 'application/pdf' : 'image/png',
          ),
        ],
        fileNameOverrides: [name],
        sharePositionOrigin: origin,
        title: 'Bonde transaction receipt',
      ),
    );
  }

  Future<Uint8List> createPdf(Uint8List png) async {
    final image = pw.MemoryImage(png);
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(400, 400 * image.height! / image.width!),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(image, fit: pw.BoxFit.contain),
      ),
    );
    return document.save();
  }
}

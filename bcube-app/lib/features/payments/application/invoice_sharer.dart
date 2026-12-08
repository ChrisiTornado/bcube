import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a downloaded invoice PDF to the system share sheet (save to Files, mail, print, ...).
/// An interface so widget tests do without the platform plugins.
abstract interface class InvoiceSharer {
  /// [origin]: where the sheet points to on iPad (the tapped button), in global coordinates.
  /// [mimeType]: a PDF unless said otherwise (the data export is JSON).
  Future<void> share(Uint8List pdf, {required String fileName, Rect? origin, String mimeType = 'application/pdf'});
}

class SystemInvoiceSharer implements InvoiceSharer {
  @override
  Future<void> share(
    Uint8List pdf, {
    required String fileName,
    Rect? origin,
    String mimeType = 'application/pdf',
  }) async {
    // The temporary directory is cleared by the OS; the user keeps the copy they share or save.
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(pdf, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        sharePositionOrigin: origin,
      ),
    );
  }
}

final invoiceSharerProvider = Provider<InvoiceSharer>((ref) => SystemInvoiceSharer());

/// `Rechnung-<number>.pdf`, the backend's own attachment name.
String invoiceFileName(int paymentId, String? invoiceNumber) =>
    'Rechnung-${(invoiceNumber ?? '$paymentId').replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.pdf';

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a finished report to the phone: the share sheet, or the print dialog
/// (which can also save a PDF). Kept behind an interface so tests can use a fake.
abstract class ReportExporter {
  /// Opens the share sheet with a PDF file named [fileName].
  Future<void> sharePdf(Uint8List bytes, {required String fileName});

  /// Opens the share sheet with a CSV file named [fileName].
  Future<void> shareCsv(String csv, {required String fileName});

  /// Opens the print preview, where the report can be printed or saved as PDF.
  Future<void> printPdf(Uint8List bytes, {required String name});

  /// Deletes report files left from earlier exports.
  Future<void> cleanUp();
}

/// The real thing, using the share sheet and print dialog of the phone.
///
/// Files go in the app's private cache and are deleted at the next export and
/// when the app starts, so child data does not linger there.
class SystemReportExporter implements ReportExporter {
  const SystemReportExporter();

  static const _folder = 'reports';

  Future<Directory> _dir() async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, _folder));
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<void> cleanUp() async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, _folder));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> _share(List<int> bytes, String fileName, String mimeType) async {
    await cleanUp();
    final file = File(p.join((await _dir()).path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mimeType, name: fileName)]));
  }

  @override
  Future<void> sharePdf(Uint8List bytes, {required String fileName}) => _share(bytes, fileName, 'application/pdf');

  @override
  Future<void> shareCsv(String csv, {required String fileName}) =>
      _share(utf8.encode(csv), fileName, 'text/csv');

  @override
  Future<void> printPdf(Uint8List bytes, {required String name}) async {
    await Printing.layoutPdf(name: name, onLayout: (_) async => bytes);
  }
}

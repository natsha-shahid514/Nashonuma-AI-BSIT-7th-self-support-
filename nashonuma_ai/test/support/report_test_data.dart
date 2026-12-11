import 'dart:typed_data';

import 'package:nashonuma_ai/services/report_exporter.dart';

/// Remembers what would have been shared or printed.
class FakeReportExporter implements ReportExporter {
  final pdfs = <({String fileName, Uint8List bytes})>[];
  final csvs = <({String fileName, String csv})>[];
  final prints = <({String name, Uint8List bytes})>[];
  var cleanUps = 0;

  /// Makes the next export fail, to test the error message.
  bool failNext = false;

  void _maybeFail() {
    if (failNext) {
      failNext = false;
      throw Exception('share failed');
    }
  }

  @override
  Future<void> sharePdf(Uint8List bytes, {required String fileName}) async {
    _maybeFail();
    pdfs.add((fileName: fileName, bytes: bytes));
  }

  @override
  Future<void> shareCsv(String csv, {required String fileName}) async {
    _maybeFail();
    csvs.add((fileName: fileName, csv: csv));
  }

  @override
  Future<void> printPdf(Uint8List bytes, {required String name}) async {
    _maybeFail();
    prints.add((name: name, bytes: bytes));
  }

  @override
  Future<void> cleanUp() async => cleanUps++;
}

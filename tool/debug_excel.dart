import 'dart:io';
import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Usage: dart run tool/debug_excel.dart <xlsx-file>');
    exit(1);
  }
  final file = File(args.first);
  if (!file.existsSync()) {
    stderr.writeln('File not found: ${file.path}');
    exit(1);
  }
  final bytes = file.readAsBytesSync();
  final excel = SpreadsheetDecoder.decodeBytes(bytes, update: false);
  stdout.writeln('Sheets: ${excel.tables.keys.toList()}');
  for (final entry in excel.tables.entries) {
    final name = entry.key;
    final sheet = entry.value;
    stdout.writeln('Sheet "$name": rows=${sheet.rows.length}');
    final maxRows = sheet.rows.length < 5 ? sheet.rows.length : 5;
    for (var i = 0; i < maxRows; i++) {
      final row = sheet.rows[i];
      final values = row.map((c) => (c ?? '').toString()).toList();
      stdout.writeln('  row[$i] => $values');
    }
  }
}

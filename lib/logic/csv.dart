/// Minimal RFC-4180 CSV reader/writer (quotes, escaped quotes, CRLF, BOM).
List<List<String>> parseCsv(String text, {String? delimiter}) {
  if (text.startsWith('﻿')) text = text.substring(1);
  final d = delimiter ?? _detectDelimiter(text);
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var i = 0;
  while (i < text.length) {
    final c = text[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      inQuotes = true;
    } else if (c == d) {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      row.add(field.toString());
      field.clear();
      if (!(row.length == 1 && row[0].isEmpty)) rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
    i++;
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

String _detectDelimiter(String text) {
  final nl = text.indexOf('\n');
  final header = nl < 0 ? text : text.substring(0, nl);
  return ';'.allMatches(header).length > ','.allMatches(header).length
      ? ';'
      : ',';
}

String toCsv(List<List<Object?>> rows) => rows
    .map((r) => r.map((v) {
          final s = v?.toString() ?? '';
          return s.contains(RegExp(r'[",\n\r]'))
              ? '"${s.replaceAll('"', '""')}"'
              : s;
        }).join(','))
    .join('\r\n');

// F1 Export: GET /api/export.csv with the API key gives every answer as a CSV file (opens in any spreadsheet).
import 'feature.dart';
import 'store.dart';

final export = Feature('GET', '/api/export.csv', true, 'Every answer as a CSV file (opens in any spreadsheet)', _handle);

/// A text cell that starts with = + - or @ could run as a formula in a spreadsheet: put a ' in front. Quotes keep commas safe.
String cell(Object? v) {
  var s = v == null ? '' : '$v';
  if (s.isNotEmpty && '=+-@'.contains(s[0])) s = "'$s";
  return s.contains(',') || s.contains('"') || s.contains('\n') ? '"${s.replaceAll('"', '""')}"' : s;
}

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final rows = store.recent(1 << 30).reversed.toList();               // oldest first, like a ledger
  final names = {for (final r in rows) ...(r['input'] as Map).keys.map((k) => '$k')}.toList()..sort();
  final b = StringBuffer('id${names.map((n) => ',$n').join()},label,score\n');
  for (final r in rows) {
    final input = r['input'] as Map, output = r['output'] as Map;
    b.write('${r['id']}${names.map((n) => ',${cell(input[n])}').join()},${cell(output['label'])},${cell(output['score'])}\n');
  }
  return (200, 'text/csv; charset=utf-8', b.toString());
}

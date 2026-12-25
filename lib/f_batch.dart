// F4 Batch: POST /api/batch with the API key and a JSON list of up to 20 inputs gives one answer (or the errors) for each.
import 'dart:convert';
import 'check.dart';
import 'core.dart';
import 'feature.dart';
import 'store.dart';
import 'web.dart' as web;

const maxItems = 20;
final batch = Feature('POST', '/api/batch', true, 'Up to 20 inputs in one call, one answer or the errors for each', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  Object? items;
  try { items = jsonDecode(utf8.decode(body)); } on FormatException { return reply(400, {'error': 'the body is not JSON'}); }
  if (items is! List || items.isEmpty) return reply(400, {'error': 'send a JSON list of inputs'});
  if (items.length > maxItems) return reply(400, {'error': 'at most $maxItems inputs in one batch'});
  final out = <Map<String, Object?>>[];
  for (final raw in items) {
    final (clean, errs) = validate(raw, fields);
    if (errs.isNotEmpty) { out.add({'ok': false, 'errors': errs}); continue; }
    final ans = Map<String, Object>.from(web.predictor(clean));
    ans['id'] = store.add(clean, ans); ans['ok'] = true; out.add(ans);
  }
  final done = out.where((x) => x['ok'] == true).length;
  return reply(200, {'done': done, 'failed': out.length - done, 'results': out});
}

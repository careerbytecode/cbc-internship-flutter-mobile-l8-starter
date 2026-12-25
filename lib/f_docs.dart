// F6 API docs: GET /api/docs lists every route of the app (v1 and v2), whether it needs the key, and what it does.
import 'feature.dart';
import 'store.dart';
import 'v2.dart' as v2;

final docs = Feature('GET', '/api/docs', false, 'Every route of the app, whether it needs the key, what it does', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final rows = [
    for (final (m, p, k, d) in v2.v1Routes) {'method': m, 'path': p, 'key': k, 'does': d},
    for (final f in v2.features) {'method': f.method, 'path': f.path, 'key': f.needKey, 'does': f.does},   // docs from the code never go stale
  ];
  return reply(200, {'routes': rows, 'count': rows.length});
}

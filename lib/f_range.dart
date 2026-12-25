// Team feature (Asha's PR 1, fixed after review): GET /api/range?from=1&to=10 gives the answers with ids from..to (at most 50).
import 'feature.dart';
import 'store.dart';

const maxRows = 50;
final range = Feature('GET', '/api/range', false, 'The answers with ids from..to (at most 50 rows)', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final a = int.tryParse(query['from'] ?? '1'), b = int.tryParse(query['to'] ?? '10');
  if (a == null || b == null) return reply(400, {'error': 'from and to must be whole numbers'});
  if (a < 1 || b < a || b - a + 1 > maxRows) return reply(400, {'error': 'from must be 1 or more, to at least from, at most $maxRows rows'});
  final res = [
    for (final r in store.recent(1 << 30).reversed)                      // recent() is newest first: reversed = id order
      if ((r['id'] as int) >= a && (r['id'] as int) <= b) {'id': r['id'], 'input': r['input'], 'output': r['output']}
  ];
  return reply(200, {'count': res.length, 'results': res});
}

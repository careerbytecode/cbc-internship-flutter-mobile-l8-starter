// F2 Search: GET /api/search?label=...&limit=... gives the newest answers, only one label if you ask (limit 1 to 100).
import 'feature.dart';
import 'store.dart';

final search = Feature('GET', '/api/search', false, 'The newest answers, one label if you ask (limit 1 to 100)', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final limit = int.tryParse(query['limit'] ?? '10');
  if (limit == null) return reply(400, {'error': 'limit must be a whole number'});
  if (limit < 1 || limit > 100) return reply(400, {'error': 'limit must be between 1 and 100'});
  final label = query['label'];                                      // plain text: compared with ==, never a pattern
  final res = [
    for (final r in store.recent(1 << 30)) if (label == null || r['label'] == label) {'id': r['id'], 'input': r['input'], 'output': r['output']}
  ].take(limit).toList();                                            // recent() = newest first
  return reply(200, {'count': res.length, 'results': res});
}

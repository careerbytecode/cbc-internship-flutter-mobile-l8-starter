// F3 Stats: GET /api/stats gives how many answers there are, how many of each label, and the average score.
import 'feature.dart';
import 'store.dart';

final stats = Feature('GET', '/api/stats', false, 'How many answers, how many of each label, the average score', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final rows = store.recent(1 << 30); final labels = <String, int>{};
  for (final r in rows) { labels['${r['label']}'] = (labels['${r['label']}'] ?? 0) + 1; }
  final scores = [for (final r in rows) if ((r['output'] as Map)['score'] is num) (r['output'] as Map)['score'] as num];
  final avg = scores.isEmpty ? null : (scores.reduce((a, b) => a + b) / scores.length * 10).round() / 10;   // an empty store is not an error
  final keys = labels.keys.toList()..sort();
  return reply(200, {'total': rows.length, 'labels': {for (final k in keys) k: labels[k]}, 'avg_score': avg});
}

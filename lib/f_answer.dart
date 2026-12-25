// F5 One answer: GET /api/answer?id=N gives one saved answer (400 for a bad id, 404 when there is no such answer).
import 'feature.dart';
import 'store.dart';

final answer = Feature('GET', '/api/answer', false, 'One saved answer by its id (400 bad id, 404 no such answer)', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final no = int.tryParse(query['id'] ?? '');
  if (no == null) return reply(400, {'error': 'id must be a whole number'});
  final r = store.recent(1 << 30).where((r) => r['id'] == no).firstOrNull;
  if (r == null) return reply(404, {'error': 'no answer $no'});
  return reply(200, {'id': no, 'input': r['input'], 'output': r['output']});
}

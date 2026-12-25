import 'feature.dart';
import 'store.dart';

final range = Feature('GET', '/api/range', false, 'Answers by a range of ids', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  final a = query['from'] ?? '1';
  final b = query['to'] ?? '10';
  print('range called $a $b');
  try {
    final res = [for (final r in store.recent(1 << 30)) if (RegExp('^[$a-$b]\$').hasMatch('${r['id']}')) r['id']];
    return reply(200, res);
  } catch (e) {
    return reply(500, {'error': '$e'});
  }
}

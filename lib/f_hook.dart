// Webhook: POST /hooks/partner receives events from the partner. Only a correct X-Signature (HMAC-SHA256 of the body with
// WEBHOOK_SECRET) is accepted; an event id seen before is ignored (no double work).
import 'dart:convert';
import 'dart:io';
import 'config.dart' as config;
import 'feature.dart';
import 'hmac.dart';
import 'store.dart';

final hook = Feature('POST', '/hooks/partner', false, 'Signed events from the partner (each event only once)',
    (store, query, body) async => reply(401, {'error': 'bad signature'}), withHeaders: _handle);

Future<Reply> _handle(Store store, Map<String, String> query, Map<String, String> headers, List<int> body) async {
  final secret = config.get('WEBHOOK_SECRET'), sig = headers['x-signature'] ?? '';
  if (secret.isEmpty || !same(sig, sign(secret, body))) return reply(401, {'error': 'bad signature'});
  String eid, kind;
  try {
    final ev = jsonDecode(utf8.decode(body)) as Map;
    if (ev['id'] == null || ev['type'] == null) return reply(400, {'error': 'send JSON with id and type'});
    eid = '${ev['id']}'; kind = '${ev['type']}';
  } on FormatException {
    return reply(400, {'error': 'send JSON with id and type'});
  }
  final f = File('${store.file.parent.path}/hooks.jsonl');
  final seen = f.existsSync() && f.readAsLinesSync().any((l) => l.trim().isNotEmpty && (jsonDecode(l) as Map)['eid'] == eid);
  if (!seen) f.writeAsStringSync('${jsonEncode({'eid': eid, 'kind': kind})}\n', mode: FileMode.append, flush: true);
  return reply(200, {'ok': true, 'again': seen});
}

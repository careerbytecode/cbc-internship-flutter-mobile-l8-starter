// Version 2 of the app (lib/v2.dart): the v1.1 app plus 6 feature files lib/f_*.dart, one route each. A feature that is
// not built yet answers 501; its day replaces the file. web.dart asks find() first, so every v1 route works as before.
import 'dart:io';
import 'auth.dart';
import 'feature.dart';
import 'store.dart';
import 'f_export.dart';
import 'f_search.dart';
import 'f_stats.dart';
import 'f_batch.dart';
import 'f_answer.dart';
import 'f_docs.dart';
import 'f_range.dart';
import 'f_version.dart';
import 'f_hook.dart';
import 'f_ready.dart';

const maxBody2 = 4096;   // the same body limit as v1 (web.dart maxBody)
final features = <Feature>[export, search, stats, batch, answer, docs, range, versionRoute, hook, ready];   // v2.2: the partner webhook and the ready check   // v2.1: the team's 2 new routes

/// The v1 routes (method, path, needs the key, what it does), for the API docs.
const v1Routes = [
  ('GET', '/', false, 'The page: a form and the last answers'), ('GET', '/check', false, 'The form without JavaScript'),
  ('GET', '/health', false, 'Is the app up? (and its version)'), ('GET', '/metrics', false, 'Requests, errors, slowest call'),
  ('GET', '/api/recent', true, 'The 10 newest answers'), ('POST', '/api/predict', true, 'One answer for one JSON input'),
];

Feature? find(String method, String path) => features.where((f) => f.method == method && f.path == path).firstOrNull;

/// The same rules as v1 for every feature: the key (when needed), 30 calls a minute, a body of at most 4,096 bytes.
Future<Reply> serve(Feature f, HttpRequest req, Store store, RateLimit rl, String keyHash, int limit) async {
  if (f.needKey) {
    final key = req.headers.value('X-API-Key');
    if (!keyOk(key, keyHash)) return reply(401, {'error': 'send your key in the X-API-Key header'});
    if (!rl.allow(sha256Hex(key!), DateTime.now().millisecondsSinceEpoch)) return reply(429, {'error': 'too many calls: $limit a minute'});
  }
  final bytes = <int>[];
  await for (final chunk in req) { bytes.addAll(chunk); if (bytes.length > maxBody2) return reply(413, {'error': 'the body is over $maxBody2 bytes'}); }
  final headers = <String, String>{};   // names in lower case: x-signature
  req.headers.forEach((k, v) => headers[k.toLowerCase()] = v.join(','));
  final h = f.withHeaders;
  return h != null ? h(store, req.uri.queryParameters, headers, bytes) : f.handle(store, req.uri.queryParameters, bytes);
}

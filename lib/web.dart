// One web app (lib/web.dart): every route in one place, with dart:io's own HttpServer. GET /, GET /health,
// GET /metrics, POST /api/predict, GET /api/recent, and clear JSON for every error (401, 400, 404, 413, 429).
import 'dart:convert';
import 'dart:io';
import 'auth.dart';
import 'check.dart';
import 'core.dart';
import 'obs.dart';
import 'page.dart';
import 'store.dart';
import 'v2.dart' as v2;

const maxBody = 4096;

/// The core the app calls. Tests swap it to make a crash on purpose (Day 10 and report B8).
Map<String, Object> Function(Map<String, Object>) predictor = predict;

Future<HttpServer> start(int port, String keyHash, int limitPerMinute, String dataDir) async {
  final store = Store('$dataDir/answers.jsonl'); final obs = Obs('$dataDir/app.log'); final rl = RateLimit(limitPerMinute, 60000);
  final s = await HttpServer.bind(InternetAddress.anyIPv4, port);
  s.listen((req) async {
    final sw = Stopwatch()..start(); var status = 500;
    try {
      final (st, type, body) = await _route(req, store, obs, rl, keyHash, limitPerMinute);
      status = st;
      req.response..statusCode = st..headers.set('Content-Type', type)..headers.set('X-Content-Type-Options', 'nosniff')..write(body);
    } catch (e) {
      stderr.writeln('crash on ${req.uri.path}: $e');   // the details go to the server log
      status = 500; req.response..statusCode = 500..headers.contentType = ContentType.json..write(jsonEncode({'error': 'server error, we logged it'}));
    } finally {
      obs.record(req.method, req.uri.path, status, sw.elapsedMicroseconds / 1000);
      await req.response.close();
    }
  });
  return s;
}

(int, String, String) _json(int st, Object o) => (st, 'application/json', jsonEncode(o));

Future<(int, String, String)> _route(HttpRequest req, Store store, Obs obs, RateLimit rl, String keyHash, int limit) async {
  final m = req.method, p = req.uri.path;
  if (m == 'GET' && p == '/') return (200, 'text/html; charset=utf-8', html(title, fields, store.recent(10)));
  if (m == 'GET' && p == '/health') return _json(200, {'ok': true, 'title': title, 'version': version});
  if (m == 'GET' && p == '/metrics') return _json(200, obs.metrics());
  final f = v2.find(m, p);   // v2.0: each feature file lib/f_*.dart adds one route, every v1 route works as before
  if (f != null) return v2.serve(f, req, store, rl, keyHash, limit);
  if (m == 'GET' && p == '/check') {   // the form without JavaScript: GET /check?staff=Anu&day=2027-02-01&time=10:00
    final (clean, errs) = validate(req.uri.queryParameters, fields);
    if (errs.isNotEmpty) return (400, 'text/html; charset=utf-8', errorsHtml(errs));
    return (200, 'text/html; charset=utf-8', '<!doctype html><p>${esc(predictor(clean)['label'])}</p>');
  }
  if (p.startsWith('/api/')) {
    final key = req.headers.value('X-API-Key');
    if (!keyOk(key, keyHash)) return _json(401, {'error': 'send your key in the X-API-Key header'});
    if (!rl.allow(sha256Hex(key!), DateTime.now().millisecondsSinceEpoch)) return _json(429, {'error': 'too many calls: $limit a minute'});
    if (m == 'POST' && p == '/api/predict') {
      final bytes = <int>[];
      await for (final chunk in req) { bytes.addAll(chunk); if (bytes.length > maxBody) return _json(413, {'error': 'the body is over $maxBody bytes'}); }
      Object? raw;
      try { raw = jsonDecode(utf8.decode(bytes)); } on FormatException { return _json(400, {'errors': ['send a JSON object']}); }
      final (clean, errs) = validate(raw, fields);
      if (errs.isNotEmpty) return _json(400, {'errors': errs});
      final out = Map<String, Object>.from(predictor(clean));
      out['id'] = store.add(clean, out);
      return _json(200, out);
    }
    if (m == 'GET' && p == '/api/recent') return _json(200, {'recent': store.recent(10)});
  }
  return _json(404, {'error': 'no such page'});
}

// Unit tests for v2.0 (tests/app_test_v2.dart): 6 for the new features + 6 for v1 rules that must never break.
// package:test does the same at work; here every test is one line you can read. Run: python day-12/tests.py
import 'dart:convert';
import 'dart:io';
import '../lib/auth.dart';
import '../lib/core.dart';
import '../lib/web.dart' as web;

late String base;
const key = 'unit-test-key';

Future<(int, String)> call(String method, String path, Object? body, bool withKey) async {
  final c = HttpClient();
  try {
    final rq = await c.openUrl(method, Uri.parse('$base$path'));
    if (withKey) rq.headers.set('X-API-Key', key);
    if (body != null) rq.write(body is String ? body : jsonEncode(body));
    final rs = await rq.close();
    return (rs.statusCode, await rs.transform(utf8.decoder).join());
  } finally {
    c.close();
  }
}

Future<Map<String, dynamic>> js(String path) async => jsonDecode((await call('GET', path, null, false)).$2) as Map<String, dynamic>;

Future<void> main(List<String> a) async {
  final set = int.parse(a[0]); final dir = Directory('data/t12v2');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  final s = await web.start(0, sha256Hex(key), 30, dir.path); base = 'http://127.0.0.1:${s.port}';
  final x = sample(set, 1);
  for (var k = 0; k < 3; k++) { await call('POST', '/api/predict', sample(set, 10 + k), true); }
  final tests = <(String, Future<bool> Function())>[
    ('export: 3 answers = 4 CSV lines', () async => (await call('GET', '/api/export.csv', null, true)).$2.trim().split('\n').length == 4),
    ('export needs the key', () async => (await call('GET', '/api/export.csv', null, false)).$1 == 401),
    ('search keeps its limit', () async => (await js('/api/search?limit=2'))['count'] == 2 && (await call('GET', '/api/search?limit=101', null, false)).$1 == 400),
    ('stats add up', () async { final m = await js('/api/stats'); return (m['labels'] as Map).values.fold<int>(0, (p, v) => p + (v as int)) == m['total']; }),
    ('batch: 1 done, 1 refused', () async { final m = jsonDecode((await call('POST', '/api/batch', [x, {'nope': 1}], true)).$2); return m['done'] == 1 && m['failed'] == 1; }),
    ('answer: 200, 404, 400', () async => [for (final i in ['1', '999', 'x']) (await call('GET', '/api/answer?id=$i', null, false)).$1].join(',') == '200,404,400'),
    ('v1: health is 200', () async => (await call('GET', '/health', null, false)).$1 == 200),
    ('v1: predict needs the key', () async => (await call('POST', '/api/predict', x, false)).$1 == 401),
    ('v1: bad input is 400', () async => (await call('POST', '/api/predict', '{}', true)).$1 == 400),
    ('v1: a body over the limit is 413', () async => (await call('POST', '/api/batch', 'x' * 20000, true)).$1 == 413),
    ('v1: the form page escapes', () async => !(await call('GET', '/check?staff=${staff[0]}&day=${days[0]}&time=10:00&%3Cb%3Ex%3C%2Fb%3E=1', null, false)).$2.contains('<b>x</b>')),
    ('v1: metrics count requests', () async { await call('GET', '/api/stats', null, false); return ((await js('/metrics'))['requests'] as int) >= 4; }),
  ];
  var passed = 0;
  for (final (name, t) in tests) {
    var ok = false;
    try { ok = await t(); } catch (_) { ok = false; }
    if (ok) passed++;
    print('${ok ? 'PASS' : 'FAIL'} $name');
  }
  await s.close(force: true);
  print('passed=$passed');
  print('total=${tests.length}');
  exit(0);
}

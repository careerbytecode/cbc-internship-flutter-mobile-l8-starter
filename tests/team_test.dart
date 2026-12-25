// Team tests for v2.1 (Ravi's PR 2, fixed after review): /api/range and /api/version. Run: python day-12/tests.py
import 'dart:convert';
import 'dart:io';
import '../lib/auth.dart';
import '../lib/check.dart';
import '../lib/core.dart';
import '../lib/web.dart' as web;

final key = ['team', 'test', 'only'].join('-');   // a practice key, only for this run
var mySet = 1;

void check(bool ok, String what) {
  if (!ok) throw StateError(what);
}

Future<(int, String)> send(String base, String method, String path, [Object? body]) async {
  final c = HttpClient();
  try {
    final rq = await c.openUrl(method, Uri.parse('$base$path'));
    rq.headers.set('X-API-Key', key);
    if (body != null) rq.write(jsonEncode(body));
    final rs = await rq.close();
    return (rs.statusCode, await rs.transform(utf8.decoder).join());
  } finally {
    c.close();
  }
}

/// A fresh app with 5 answers for every test: no test depends on another. Returns its address.
Future<String> fresh(String name) async {
  final d = Directory('data/$name');
  if (d.existsSync()) d.deleteSync(recursive: true);
  final s = await web.start(0, sha256Hex(key), 30, d.path);
  final base = 'http://127.0.0.1:${s.port}';
  var saved = 0;
  for (var k = 0; saved < 5 && k < 200; k++) {
    final x = sample(mySet, 20 + k);
    if (validate(x, fields).$2.isEmpty && (await send(base, 'POST', '/api/predict', x)).$1 == 200) saved++;
  }
  return base;
}

Future<void> rangeGivesIdsInOrder() async {
  final r = await send(await fresh('tt1'), 'GET', '/api/range?from=2&to=4');
  final ids = r.$1 == 200 ? [for (final x in jsonDecode(r.$2)['results'] as List) x['id']] : [];
  check(ids.join(',') == '2,3,4', 'ids 2, 3, 4 in order');
}

Future<void> rangeCapsRows() async {
  check((await send(await fresh('tt2'), 'GET', '/api/range?from=1&to=51')).$1 == 400, '51 rows get 400');
}

Future<void> rangeBadNumbers() async {
  final b = await fresh('tt3');
  check((await send(b, 'GET', '/api/range?from=x&to=3')).$1 == 400 && (await send(b, 'GET', '/api/range?from=4&to=2')).$1 == 400, 'bad numbers get 400');
}

Future<void> versionRoute() async {
  final r = await send(await fresh('tt4'), 'GET', '/api/version');
  final m = r.$1 == 200 ? jsonDecode(r.$2) as Map : {};
  check(m['version'] == version && (m['features'] ?? 0) >= 8, 'the version and 8 feature routes');
}

Future<void> main(List<String> a) async {
  mySet = int.parse(a[0]);
  final tests = <(String, Future<void> Function())>[
    ('range gives ids in order', rangeGivesIdsInOrder), ('range caps the rows', rangeCapsRows),
    ('range refuses bad numbers', rangeBadNumbers), ('version route', versionRoute),
  ];
  var passed = 0;
  for (final (name, t) in tests) {
    var ok = true;
    try { await t(); } catch (_) { ok = false; }
    if (ok) passed++;
    print('${ok ? 'PASS' : 'FAIL'} $name');
  }
  print('passed=$passed');
  print('total=${tests.length}');
  exit(0);
}

// The 6 feature requests for v2.0 (requests.dart), each with its acceptance check (true = the feature works as the
// customer asked). Run them with  python requests_v2.py  (all) or  python requests_v2.py F3  (one).
// dart run requests.dart <set> --list  prints id | feature file | what the customer asked.
import 'dart:convert';
import 'dart:io';
import 'lib/auth.dart';
import 'lib/check.dart';
import 'lib/core.dart';
import 'lib/web.dart' as web;

var mySet = 1;
const key = 'requests-key-for-tests-only';

/// The first n inputs of your set that pass the input check.
List<Map<String, Object>> good(int n) {
  final out = <Map<String, Object>>[];
  for (var k = 0; out.length < n && k < 300; k++) {
    final x = sample(mySet, k);
    if (validate(x, fields).$2.isEmpty) out.add(x);
  }
  return out;
}

Future<(int, String)> call(HttpServer s, String method, String path, Object? body, String? k) async {
  final c = HttpClient();
  try {
    final rq = await c.openUrl(method, Uri.parse('http://127.0.0.1:${s.port}$path'));
    if (k != null) rq.headers.set('X-API-Key', k);
    if (body != null) rq.write(body is String ? body : jsonEncode(body));
    final rs = await rq.close();
    return (rs.statusCode, await rs.transform(utf8.decoder).join());
  } finally {
    c.close();
  }
}

/// A fresh app with n answers saved through the real API.
Future<HttpServer> withAnswers(int n) async {
  final d = Directory('data/req');
  if (d.existsSync()) d.deleteSync(recursive: true);
  final s = await web.start(0, sha256Hex(key), 30, d.path);
  for (final x in good(n)) { await call(s, 'POST', '/api/predict', x, key); }
  return s;
}

Map<String, dynamic> js((int, String) r) => jsonDecode(r.$2) as Map<String, dynamic>;

Future<bool> exportCsv() async {    // F1: every answer as CSV, only with the key
  final s = await withAnswers(3);
  try {
    final r = await call(s, 'GET', '/api/export.csv', null, key); final lines = r.$2.trim().split('\n');
    return r.$1 == 200 && lines.length == 4 && lines[0].startsWith('id,') && (await call(s, 'GET', '/api/export.csv', null, null)).$1 == 401;
  } finally { await s.close(force: true); }
}

Future<bool> searchNewest() async { // F2: newest first, a label filter, a safe limit
  final s = await withAnswers(5);
  try {
    final r = await call(s, 'GET', '/api/search?limit=2', null, null);
    if (r.$1 != 200) return false;
    final res = js(r)['results'] as List; final lab = '${res[0]['output']['label']}';
    final same = js(await call(s, 'GET', '/api/search?limit=100&label=${Uri.encodeQueryComponent(lab)}', null, null))['results'] as List;
    return res.length == 2 && (res[0]['id'] as int) > (res[1]['id'] as int) && same.every((x) => x['output']['label'] == lab)
        && (await call(s, 'GET', '/api/search?limit=0', null, null)).$1 == 400 && (await call(s, 'GET', '/api/search?limit=abc', null, null)).$1 == 400;
  } finally { await s.close(force: true); }
}

Future<bool> statsAddUp() async {   // F3: totals that add up
  final s = await withAnswers(4);
  try {
    final r = await call(s, 'GET', '/api/stats', null, null);
    if (r.$1 != 200) return false;
    final m = js(r); final sum = (m['labels'] as Map).values.fold<int>(0, (a, b) => a + (b as int));
    return m['total'] == 4 && sum == 4;
  } finally { await s.close(force: true); }
}

Future<bool> batchMany() async {    // F4: up to 20 at once, each with its own answer or errors
  final s = await withAnswers(0);
  try {
    final r = await call(s, 'POST', '/api/batch', [good(1)[0], {}], key);
    if (r.$1 != 200) return false;
    final m = js(r); final res = m['results'] as List;
    return res[0]['ok'] == true && res[1]['ok'] == false && m['done'] == 1
        && (await call(s, 'POST', '/api/batch', List.filled(21, good(1)[0]), key)).$1 == 400
        && (await call(s, 'POST', '/api/batch', good(1), null)).$1 == 401;
  } finally { await s.close(force: true); }
}

Future<bool> oneAnswer() async {    // F5: one answer by id, clear errors
  final s = await withAnswers(2);
  try {
    final r = await call(s, 'GET', '/api/answer?id=1', null, null);
    return r.$1 == 200 && js(r)['id'] == 1 && (await call(s, 'GET', '/api/answer?id=999', null, null)).$1 == 404
        && (await call(s, 'GET', '/api/answer?id=x', null, null)).$1 == 400;
  } finally { await s.close(force: true); }
}

Future<bool> apiDocs() async {      // F6: every route is listed
  final s = await withAnswers(0);
  try {
    final r = await call(s, 'GET', '/api/docs', null, null);
    if (r.$1 != 200) return false;
    final paths = {for (final x in js(r)['routes'] as List) '${x['path']}'};
    return paths.containsAll(['/api/predict', '/api/export.csv', '/api/search', '/api/stats', '/api/batch', '/api/answer', '/api/docs']);
  } finally { await s.close(force: true); }
}

final requests = <(String, String, String, Future<bool> Function())>[
  ('F1', 'lib/f_export.dart', 'Can I download all answers for a spreadsheet?', exportCsv),
  ('F2', 'lib/f_search.dart', 'Can I search the answers by label, newest first?', searchNewest),
  ('F3', 'lib/f_stats.dart', 'How many answers of each kind do we have?', statsAddUp),
  ('F4', 'lib/f_batch.dart', 'Can I send 20 inputs in one call?', batchMany),
  ('F5', 'lib/f_answer.dart', 'Can I open one answer by its number?', oneAnswer),
  ('F6', 'lib/f_docs.dart', 'Which routes does the API have?', apiDocs),
];

Future<void> main(List<String> a) async {
  mySet = int.parse(a[0]);
  final ids = a.sublist(1);
  if (ids.length == 1 && ids[0] == '--list') {
    for (final (id, f, said, _) in requests) { print('$id | $f | $said'); }
    exit(0);
  }
  var all = true;
  for (final id in ids.isEmpty ? [for (final r in requests) r.$1] : ids) {
    final r = requests.where((x) => x.$1 == id).firstOrNull;
    if (r == null) { print('no request $id'); exit(2); }
    var ok = false;
    try { ok = await r.$4(); } catch (_) { ok = false; }
    all = all && ok;
    print('${ok ? 'DONE ' : 'TODO '}$id');
  }
  exit(all ? 0 : 1);
}

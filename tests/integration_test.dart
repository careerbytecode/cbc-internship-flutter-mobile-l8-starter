// Integration tests for v2.2 (tests/integration_test.dart): the partner client and the webhook. Run: python day-12/tests.py
import 'dart:convert';
import 'dart:io';
import '../lib/auth.dart';
import '../lib/config.dart' as config;
import '../lib/hmac.dart';
import '../lib/partner.dart' as partner;
import '../lib/web.dart' as web;
import '../partner/partner_api.dart';

final secret = ['whsec', 'test'].join('-');   // a practice secret, only for this run

void check(bool ok, String what) {
  if (!ok) throw StateError(what);
}

/// A fresh practice partner and the settings that point to it.
Future<PartnerApi> use(String mode) async {
  final p = await PartnerApi.start(mode);
  config.overrides..['PARTNER_URL'] = p.url..['PARTNER_TOKEN'] = token..['WEBHOOK_SECRET'] = secret;
  partner.reset();
  return p;
}

/// A fresh app (no answers) for this test. Returns its address.
Future<String> app(String name) async {
  final d = Directory('data/$name');
  if (d.existsSync()) d.deleteSync(recursive: true);
  final s = await web.start(0, sha256Hex('integration-run'), 30, d.path);
  return 'http://127.0.0.1:${s.port}';
}

Future<(int, String)> send(String base, String method, String path, [List<int>? body, String? sig]) async {
  final c = HttpClient();
  try {
    final rq = await c.openUrl(method, Uri.parse('$base$path'));
    if (sig != null) rq.headers.set('X-Signature', sig);
    if (body != null) rq.add(body);
    final rs = await rq.close();
    return (rs.statusCode, await rs.transform(utf8.decoder).join());
  } finally {
    c.close();
  }
}

Future<void> retryOn503() async {
  final p = await use('flaky');
  check(await partner.sendNotice('hello') != null && p.notices.length == 1, 'one notice through a flaky partner');
  await p.stop();
}

Future<void> waitOn429() async {
  final p = await use('limit'); var ok = 0;
  for (var i = 0; i < 5; i++) { if (await partner.sendNotice('m$i') != null) ok++; }
  check(ok == 5 && p.notices.length == 5, '5 of 5 through 429s');
  await p.stop();
}

Future<void> idempotencyKey() async {
  final p = await use('ok');
  final a = await partner.sendNotice('once', key: 'k-1'), b = await partner.sendNotice('once', key: 'k-1');
  check(a != null && a == b && p.notices.length == 1, 'same key = one notice');
  await p.stop();
}

Future<void> etagCache() async {
  final p = await use('ok');
  check((await partner.getRates()).$2 == 'partner' && (await partner.getRates()).$2 == 'cache', '2nd call from the cache');
  await p.stop();
}

Future<void> webhookSignature() async {
  final p = await use('ok'); final base = await app('it5');
  final ev = utf8.encode(jsonEncode({'id': 'e1', 'type': 'delivered'}));
  check((await send(base, 'POST', '/hooks/partner', ev, sign(secret, ev))).$1 == 200 && (await send(base, 'POST', '/hooks/partner', ev, '0' * 64)).$1 == 401,
      'signed 200, wrong 401');
  await p.stop();
}

Future<void> readyNeedsSettings() async {
  final p = await use('ok'); final base = await app('it6');
  final first = (await send(base, 'GET', '/ready')).$1 == 200;
  config.overrides['WEBHOOK_SECRET'] = '';
  final r = await send(base, 'GET', '/ready');
  config.overrides['WEBHOOK_SECRET'] = secret;
  check(first && r.$1 == 503 && (jsonDecode(r.$2)['missing'] as List).join(',') == 'WEBHOOK_SECRET', 'ready needs every setting');
  await p.stop();
}

Future<void> main(List<String> a) async {
  final tests = <(String, Future<void> Function())>[
    ('retry on 503', retryOn503), ('wait on 429', waitOn429), ('idempotency key', idempotencyKey),
    ('etag cache', etagCache), ('webhook signature', webhookSignature), ('ready needs settings', readyNeedsSettings),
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

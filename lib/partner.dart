// The partner client (lib/partner.dart): every call to the partner API goes through here. A timeout on every call, retries with
// backoff on 503 and network errors, waits when the partner says 429 (Retry-After), an Idempotency-Key so a retry never sends
// twice, and an ETag cache.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'config.dart' as config;

const timeout = Duration(seconds: 2);   // never wait forever for a partner
const tries = 4;                        // 1 call + 3 retries
const baseWaitMs = 50;                  // doubles each retry: 50, 100, 200 ms
var retries = 0, waits = 0;
String? _etag;
Object? _cached;

Future<(int, HttpHeaders?, String)> _call(String method, String path, [Object? body, Map<String, String> extra = const {}]) async {
  final c = HttpClient()..connectionTimeout = timeout;
  try {
    final base = config.get('PARTNER_URL').replaceAll(RegExp(r'/+$'), '');
    final rq = await c.openUrl(method, Uri.parse('$base$path')).timeout(timeout);
    rq.headers.set('Authorization', 'Bearer ${config.get('PARTNER_TOKEN')}');
    rq.headers.contentType = ContentType.json;
    extra.forEach(rq.headers.set);
    if (body != null) rq.write(jsonEncode(body));
    final rs = await rq.close().timeout(timeout);
    return (rs.statusCode, rs.headers, await rs.transform(utf8.decoder).join().timeout(timeout));
  } finally {
    c.close(force: true);
  }
}

/// Send one notice. Returns the partner's id, or null after the last try.
Future<String?> sendNotice(String text, {String? key}) async {
  for (var n = 0; n < tries; n++) {
    (int, HttpHeaders?, String) a;
    try {
      a = await _call('POST', '/v1/notify', {'text': text}, key == null ? const {} : {'Idempotency-Key': key});
    } on Object {
      a = (599, null, '');                                   // a network error or a timeout counts like a 5xx
    }
    if (a.$1 == 200) return '${(jsonDecode(a.$3) as Map)['id']}';
    if (a.$1 == 429) {
      waits++;
      await Future.delayed(Duration(milliseconds: (1000 * double.parse(a.$2?.value('retry-after') ?? '1')).round()));
      continue;
    }
    if (a.$1 >= 500 && n < tries - 1) {
      retries++;
      await Future.delayed(Duration(milliseconds: baseWaitMs << n));
      continue;
    }
    return null;                                             // 401, 404 ... never get better: no retry
  }
  return null;
}

/// GET /v1/rates with the ETag cache: an unchanged answer comes back as 304 and the cached copy is used.
/// Returns (rates, 'partner' | 'cache' | 'error N').
Future<(Object?, String)> getRates() async {
  final a = await _call('GET', '/v1/rates', null, _etag == null ? const {} : {'If-None-Match': _etag!});
  if (a.$1 == 304) return (_cached, 'cache');
  if (a.$1 == 200) {
    _etag = a.$2?.value('etag'); _cached = jsonDecode(a.$3);
    return (_cached, 'partner');
  }
  return (null, 'error ${a.$1}');
}

/// Forget the cache and the counters (tests start clean).
void reset() {
  _etag = null; _cached = null; retries = 0; waits = 0;
}

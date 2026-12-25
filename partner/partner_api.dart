// A practice partner API (partner/partner_api.dart), like an SMS or email provider, that runs on your laptop, so Level 7 needs no
// account and no money. It behaves like real partners do: it needs a Bearer token, sometimes fails (503), sometimes says slow
// down (429 + Retry-After), remembers Idempotency-Key values and answers GET /v1/rates with an ETag.
import 'dart:convert';
import 'dart:io';
import '../lib/auth.dart';

final token = ['partner', 'dev', 'token'].join('-');   // the dev token; your app reads PARTNER_TOKEN
const rates = {'notice': 0.1, 'currency': 'INR', 'per': 'message'};

class PartnerApi {
  final String mode;
  var calls = 0;
  final notices = <Map<String, Object?>>[];
  final _keys = <String, String>{};
  late HttpServer _server;
  late String url;
  PartnerApi(this.mode);

  /// Start the practice partner on a free port: mode ok, flaky (every 3rd call 503) or limit (every 4th call 429).
  static Future<PartnerApi> start(String mode) async {
    final p = PartnerApi(mode);
    p._server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    p.url = 'http://127.0.0.1:${p._server.port}';
    p._server.listen(p._handle);
    return p;
  }

  Future<void> stop() => _server.close(force: true);

  void _send(HttpRequest rq, int status, Object body, [Map<String, String> headers = const {}]) {
    rq.response.statusCode = status;
    rq.response.headers.contentType = ContentType.json;
    headers.forEach(rq.response.headers.set);
    rq.response.write(jsonEncode(body));
    rq.response.close();
  }

  Future<void> _handle(HttpRequest rq) async {
    final body = await utf8.decoder.bind(rq).join();
    if (rq.headers.value('authorization') != 'Bearer $token') return _send(rq, 401, {'error': 'bad token'});
    final path = rq.uri.path;
    if (rq.method == 'GET' && path == '/v1/rates') {
      final etag = '"${sha256Hex(jsonEncode(rates)).substring(0, 16)}"';
      if (rq.headers.value('if-none-match') == etag) {
        rq.response.statusCode = 304; rq.response.headers.set('ETag', etag); await rq.response.close(); return;
      }
      return _send(rq, 200, rates, {'ETag': etag});
    }
    if (rq.method == 'POST' && path == '/v1/notify') {
      final n = ++calls;
      if (mode == 'flaky' && n % 3 == 1) return _send(rq, 503, {'error': 'busy, try again'});
      if (mode == 'limit' && n % 4 == 0) return _send(rq, 429, {'error': 'slow down'}, {'Retry-After': '0.05'});
      final key = rq.headers.value('idempotency-key');
      if (key != null && _keys.containsKey(key)) return _send(rq, 200, {'id': _keys[key], 'again': true});
      final id = 'n${notices.length + 1}';
      notices.add({...(jsonDecode(body.isEmpty ? '{}' : body) as Map<String, dynamic>), 'id': id});
      if (key != null) _keys[key] = id;
      return _send(rq, 200, {'id': id});
    }
    _send(rq, 404, {'error': 'no such route'});
  }
}

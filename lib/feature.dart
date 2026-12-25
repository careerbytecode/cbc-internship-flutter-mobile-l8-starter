// One v2.0 feature (lib/f_*.dart): its route, whether it needs the API key, what it does, and the code that answers.
// lib/v2.dart lists the 6 features; lib/web.dart asks v2 first, so every v1 route keeps working.
import 'dart:convert';
import 'store.dart';

typedef Reply = (int, String, String);
typedef Handler = Future<Reply> Function(Store store, Map<String, String> query, List<int> body);
typedef HeaderHandler = Future<Reply> Function(Store store, Map<String, String> query, Map<String, String> headers, List<int> body);

class Feature {
  final String method, path, does;
  final bool needKey;
  final Handler handle;
  final HeaderHandler? withHeaders;   // a feature that needs the request headers (a webhook signature) gives this one
  const Feature(this.method, this.path, this.needKey, this.does, this.handle, {this.withHeaders});
}

/// A JSON reply: (status, content type, body).
Reply reply(int status, Object? o) => (status, 'application/json', jsonEncode(o));

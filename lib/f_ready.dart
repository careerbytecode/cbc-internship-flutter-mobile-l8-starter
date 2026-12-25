// Ready check: GET /ready says 200 only when the store answers and every setting is there; else 503 with the missing names
// (never values). Hosts send traffic only to an app that is ready.
import 'config.dart' as config;
import 'feature.dart';
import 'store.dart';

final ready = Feature('GET', '/ready', false, 'Can the app do its job? (store + every setting, names only)', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async {
  var db = true;
  try {
    store.recent(1);
  } on Object {
    db = false;
  }
  final miss = config.missing(); final ok = db && miss.isEmpty;
  return reply(ok ? 200 : 503, {'ready': ok, 'database': db, 'missing': miss});
}

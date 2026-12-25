// Pair feature (you drive, Asha navigates): GET /api/version says the app version and how many feature routes it has.
import 'core.dart' as core;
import 'feature.dart';
import 'store.dart';
import 'v2.dart' as v2;

final versionRoute = Feature('GET', '/api/version', false, 'The app version and how many feature routes it has', _handle);

Future<Reply> _handle(Store store, Map<String, String> query, List<int> body) async =>
    reply(200, {'version': core.version, 'features': v2.features.length});

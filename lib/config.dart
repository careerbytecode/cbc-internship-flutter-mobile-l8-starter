// Settings from the environment (lib/config.dart), never in the code: PARTNER_URL, PARTNER_TOKEN and WEBHOOK_SECRET. Read at
// call time, so a new value needs no code change. On your free host, set them on the host's Environment page. A test may put a
// value in overrides: it wins over the environment (an empty one counts as not set).
import 'dart:io';

const names = ['PARTNER_URL', 'PARTNER_TOKEN', 'WEBHOOK_SECRET'];
final overrides = <String, String>{};

String get(String name) => overrides[name] ?? Platform.environment[name] ?? '';

/// The settings that are not set yet (names only, never values).
List<String> missing() => [for (final n in names) if (get(n).isEmpty) n];

// Run the real server (bin/serve.dart). Free hosts set PORT; the key comes from APP_KEY, never from the code.
// Start it with:  PORT=8000 APP_KEY=your-key dart run bin/serve.dart
import 'dart:io';
import '../lib/auth.dart';
import '../lib/web.dart' as web;

Future<void> main() async {
  final port = int.parse(Platform.environment['PORT'] ?? '8000');
  final key = Platform.environment['APP_KEY'] ?? '';
  final s = await web.start(port, keyHash(key), 30, Platform.environment['DATA_DIR'] ?? 'data');   // DATA_DIR: a folder of its own for tests
  print('listening on port ${s.port}');
}

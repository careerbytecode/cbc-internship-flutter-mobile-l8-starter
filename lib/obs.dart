// Logs and metrics (lib/obs.dart): one JSON line per request, counts by status and the slowest request.
import 'dart:convert';
import 'dart:io';

class Obs {
  final File log; final _byStatus = <int, int>{}; var requests = 0; var slowest = 0.0; var slowestPath = '';
  Obs(String path) : log = File(path) { log.parent.createSync(recursive: true); }

  void record(String method, String path, int status, double ms) {
    requests++; _byStatus[status] = (_byStatus[status] ?? 0) + 1;
    if (ms > slowest) { slowest = ms; slowestPath = path; }
    final line = {'at': DateTime.now().millisecondsSinceEpoch, 'method': method, 'path': path, 'status': status, 'ms': (ms * 10).round() / 10};
    log.writeAsStringSync('${jsonEncode(line)}\n', mode: FileMode.append, flush: true);
  }

  Map<String, Object> metrics() {
    final keys = _byStatus.keys.toList()..sort();
    return {'requests': requests, 'by_status': {for (final k in keys) '$k': _byStatus[k]!},
            'errors': keys.where((k) => k >= 500 /* errors = server errors (5xx) */).fold<int>(0, (n, k) => n + _byStatus[k]!), 'slowest_ms': (slowest * 10).round() / 10, 'slowest_path': slowestPath};
  }
}

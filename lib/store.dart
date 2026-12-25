// Remember every answer (lib/store.dart): one JSON line per answer in a file. At work the same 3 methods talk to a
// database (for example Firestore or PostgreSQL) and the rest of the app does not change.
import 'dart:convert';
import 'dart:io';

class Store {
  final File file;
  late int _next;

  Store(String path) : file = File(path) {
    file.parent.createSync(recursive: true);
    if (!file.existsSync()) file.createSync();
    _next = file.readAsLinesSync().where((l) => l.trim().isNotEmpty).length + 1;
  }

  /// Save one answer: the checked input, the output and the time. Returns its id.
  int add(Map<String, Object?> input, Map<String, Object?> output) {
    final row = {'id': _next, 'at': DateTime.now().millisecondsSinceEpoch, 'input': input, 'output': output, 'label': '${output['label']}'};
    file.writeAsStringSync('${jsonEncode(row)}\n', mode: FileMode.append, flush: true);
    return _next++;
  }

  /// The newest n answers, newest first.
  List<Map<String, dynamic>> recent(int n) {
    final lines = file.readAsLinesSync().where((l) => l.trim().isNotEmpty).toList();
    return [for (final l in lines.reversed.take(n)) jsonDecode(l) as Map<String, dynamic>];
  }

  /// How many answers were saved (label null = all).
  int count([String? label]) => label == null ? recent(1 << 30).length : recent(1 << 30).where((r) => r['label'] == label).length;   // plain text: a label is never a pattern
}

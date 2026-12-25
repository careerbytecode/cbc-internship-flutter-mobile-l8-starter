// Never trust input (lib/check.dart): check every field's type and choices, refuse unknown fields. A clear message
// beats a crash, in the API and in the Flutter form.
(Map<String, Object>, List<String>) validate(Object? raw, Map<String, Map<String, Object>> fields) {
  final clean = <String, Object>{}; final errs = <String>[];
  if (raw is! Map) return (clean, ['send a JSON object']);
  for (final e in fields.entries) {
    final v = raw[e.key]; final f = e.value;
    if (v == null || v == '') { errs.add('${e.key}: missing'); continue; }
    if (v is List || v is Map || v is bool) { errs.add('${e.key}: must be text'); continue; }
    if (f['type'] == 'int') {
      final n = v is int ? v : int.tryParse('$v'.trim());
      if (n == null) { errs.add('${e.key}: must be a whole number'); continue; }
      if (n < (f['min'] as int) || n > (f['max'] as int)) { errs.add('${e.key}: must be between ${f['min']} and ${f['max']}'); continue; }
      clean[e.key] = n;
    } else {
      final s = '$v'.trim(); final ch = f['choices'] as List?;
      if (ch != null && !ch.contains(s)) { errs.add('${e.key}: must be one of ${ch.join(', ')}'); continue; }
      clean[e.key] = s;
    }
  }
  final extra = [for (final k in raw.keys) if (!fields.containsKey('$k')) '$k']..sort();
  if (extra.isNotEmpty) errs.add('unknown field(s): ${extra.join(', ')}');
  return (clean, errs);
}

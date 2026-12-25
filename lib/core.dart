// The core of the slot check (lib/core.dart): is a staff member free at a time, from the client's real bookings
// (data/app.json of your Level 2 app, cancelled bookings free their slot). No web code here.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

const title = 'Slot check';
const version = '2.2';
const staff = ['Anu', 'Bala', 'Chitra'];
const days = ['2027-02-01', '2027-02-02', '2027-02-03', '2027-02-04', '2027-02-05', '2027-02-06', '2027-02-07'];
final times = [for (var h = 10; h < 18; h++) for (final m in ['00', '30']) '${h.toString().padLeft(2, '0')}:$m'];
final fields = <String, Map<String, Object>>{
  'staff': {'type': 'choice', 'choices': staff},
  'day': {'type': 'choice', 'choices': days},
  'time': {'type': 'choice', 'choices': times},
};
Set<String>? _taken;

/// Learn once: every (staff, day, time) a booking still holds.
Set<String> model() {
  if (_taken != null) return _taken!;
  final f = File('data/app.json');
  if (!f.existsSync()) throw StateError('data/app.json is missing: run python day-02/run.py once');
  final app = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  _taken = {
    for (final b in app['bookings'] as List)
      if (b['state'] != 'CANCELLED') '${b['staff']}|${b['day']}|${b['time']}'
  };
  return _taken!;
}

/// x = staff, day and time (already checked). Returns label, score (free slots that day, percent) and why.
Map<String, Object> predict(Map<String, Object> x) {
  final t = model();
  bool busy(String time) => t.contains('${x['staff']}|${x['day']}|$time');
  final free = times.where((tm) => !busy(tm)).toList();
  final score = (100 * free.length / times.length).round();
  if (free.isEmpty) {
    return {'label': 'day full', 'score': 0, 'why': ['${x['staff']} has no free slot on ${x['day']}', 'try another day or staff member']};
  }
  if (!busy(x['time'] as String)) {
    return {'label': 'free', 'score': score, 'why': ['${x['staff']} is free at ${x['time']} on ${x['day']}', '${free.length} free slots that day']};
  }
  final later = free.where((tm) => tm.compareTo(x['time'] as String) > 0).toList();
  final next = later.isNotEmpty ? later.first : free.first;
  return {'label': 'taken', 'score': score, 'why': ['${x['staff']} is booked at ${x['time']}', 'next free slot that day: $next']};
}

/// A real-looking request for set s: a staff member, a day and a time.
Map<String, Object> sample(int s, int k) {
  final r = Random(6000 + 31 * s + k);
  return {'staff': staff[r.nextInt(staff.length)], 'day': days[r.nextInt(days.length)], 'time': times[r.nextInt(times.length)]};
}

/// 8 known slots from the booking book the front desk checked: the first 4 booked ones and the first 4 free ones.
List<(Map<String, Object>, String)> cases() {
  final t = model(); final booked = <(Map<String, Object>, String)>[]; final open = <(Map<String, Object>, String)>[];
  for (final d in days) {
    for (final st in staff) {
      for (final tm in times) {
        final x = <String, Object>{'staff': st, 'day': d, 'time': tm};
        if (t.contains('$st|$d|$tm')) { if (booked.length < 4) booked.add((x, 'taken')); }
        else if (open.length < 4) open.add((x, 'free'));
      }
    }
  }
  return [...booked, ...open];
}

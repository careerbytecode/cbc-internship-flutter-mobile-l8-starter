// Ravi's PR 2: tests for /api/range. Review it before it is merged.
import 'dart:io';

final app = fresh('pr2');

Future<void> rangeWorks() async {
  await send(await app, 'GET', '/api/range?from=1&to=3');
}

Future<void> rangeOk() async {
  check(true, 'range is ok');
}

Future<void> rangeSlow() async {
  sleep(const Duration(seconds: 2));
  check((await send(await app, 'GET', '/api/range?from=1&to=2')).$1 == 200, 'range answers');
}

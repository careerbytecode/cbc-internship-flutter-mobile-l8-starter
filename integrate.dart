// Runs your partner client (lib/partner.dart) against the practice partner (partner/partner_api.dart) in one program, for the day
// scripts: dart run integrate.dart <set> notice|retry|limit|idem|cache. Prints key=value lines.
import 'dart:io';
import 'dart:math';
import 'lib/config.dart' as config;
import 'lib/partner.dart' as partner;
import 'partner/partner_api.dart';

Future<PartnerApi> use(String mode) async {
  final p = await PartnerApi.start(mode);
  config.overrides..['PARTNER_URL'] = p.url..['PARTNER_TOKEN'] = token;
  partner.reset();
  return p;
}

Future<void> main(List<String> a) async {
  final set = int.parse(a[0]), cmd = a[1];
  if (cmd == 'notice') {
    final p = await use('ok');
    final id = await partner.sendNotice('Hello from set $set');
    config.overrides['PARTNER_TOKEN'] = 'wrong';
    final bad = await partner.sendNotice('with a wrong token');
    await p.stop();
    print('id=$id'); print('bad=$bad'); print('timeout=${partner.timeout.inMilliseconds / 1000}'); print('retries=${partner.retries}');
  } else if (cmd == 'retry' || cmd == 'limit') {
    final retry = cmd == 'retry'; final p = await use(retry ? 'flaky' : 'limit');
    final n = retry ? 5 : 8; var ok = 0;
    for (var i = 0; i < n; i++) { if (await partner.sendNotice('${retry ? 'notice' : 'batch'} $i for set $set') != null) ok++; }
    await p.stop();
    print('sent=$ok'); print('calls=${p.calls}'); print('delivered=${p.notices.length}'); print('retries=${partner.retries}'); print('waits=${partner.waits}');
  } else if (cmd == 'idem') {
    final p = await use('ok'); final r = Random.secure();
    final key = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    final x = await partner.sendNotice('your order is ready', key: key), y = await partner.sendNotice('your order is ready', key: key);
    final z = await partner.sendNotice('your order is ready');
    await p.stop();
    print('first=$x'); print('second=$y'); print('nokey=$z'); print('notices=${p.notices.length}');
  } else if (cmd == 'cache') {
    final p = await use('ok'); final r1 = await partner.getRates(), r2 = await partner.getRates();
    await p.stop();
    final rates = r2.$1 as Map;
    print('from1=${r1.$2}'); print('from2=${r2.$2}'); print('price=${rates['notice']}'); print('currency=${rates['currency']}');
  }
  exit(0);
}

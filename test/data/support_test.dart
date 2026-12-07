import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';

/// Chat bantuan dua arah: pengguna ↔ admin.
void main() {
  late AppDependencies d;
  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    d = deps;
  });

  Future<void> masuk(String email) =>
      d.auth.signIn(email: email, password: 'rapatin-demo');

  test('pengguna membuka thread, admin membalas, pengguna membaca', () async {
    await masuk('penyewa1@rapatin.id');
    final awal = (await d.support.mine()).length;
    final t = await d.support.open(subject: 'Dana', body: 'Dana belum masuk');
    expect(t.needsReply, isTrue);
    expect(t.messages, hasLength(1));
    expect(await d.support.mine(), hasLength(awal + 1));

    await masuk('admin@rapatin.id');
    await d.admin.sendSupportMessage(t.id, 'Kami cek ya');

    await masuk('penyewa1@rapatin.id');
    var mine = (await d.support.mine()).firstWhere((x) => x.id == t.id);
    expect(mine.needsReply, isFalse);
    expect(mine.unreadForUser, 1);
    await d.support.markRead(t.id);
    mine = (await d.support.mine()).firstWhere((x) => x.id == t.id);
    expect(mine.unreadForUser, 0);

    final u = await d.support.send(t.id, 'Terima kasih');
    expect(u.needsReply, isTrue);
    expect(u.messages, hasLength(3));
  });

  test('pesan kosong ditolak dan thread orang lain tertutup', () async {
    await masuk('penyewa1@rapatin.id');
    expect(
      () => d.support.open(subject: '', body: '  '),
      throwsA(
        isA<RuleViolation>().having((e) => e.code, 'code', 'body_required'),
      ),
    );
    final t = await d.support.open(subject: 'x', body: 'halo');
    await masuk('penyewa2@rapatin.id');
    expect((await d.support.mine()).where((x) => x.id == t.id), isEmpty);
    expect(
      () => d.support.send(t.id, 'curi'),
      throwsA(isA<RuleViolation>().having((e) => e.code, 'code', 'forbidden')),
    );
  });
}

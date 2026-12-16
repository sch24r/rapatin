import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/domain/enums.dart';

void main() {
  setUp(
    () => setupLocator(deps: AppDependencies.dummy(latency: Duration.zero)),
  );

  test('signIn dengan peran salah tak pernah memublikasikan sesi', () async {
    final dilihat = <UserRole?>[];
    deps.auth.addListener(() => dilihat.add(deps.auth.currentUser?.role));

    await expectLater(
      deps.auth.signIn(
        email: 'penyewa1@rapatin.id',
        password: 'rapatin-demo',
        role: UserRole.partner,
      ),
      throwsA(isA<RuleViolation>().having((e) => e.code, 'code', 'wrong_role')),
    );

    expect(dilihat, isEmpty);
    expect(deps.auth.currentUser, isNull);
  });

  test('signIn dengan peran cocok atau tanpa peran tetap berhasil', () async {
    final p = await deps.auth.signIn(
      email: 'mitra1@rapatin.id',
      password: 'rapatin-demo',
      role: UserRole.partner,
    );
    expect(p.role, UserRole.partner);
    await deps.auth.signOut();
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    expect(deps.auth.currentUser?.role, UserRole.admin);
  });
}

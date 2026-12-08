import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/config/app_config.dart';
import 'package:rapatin/core/di/service_locator.dart';

void main() {
  test('default aman: bukan dummy dan bukan mode demo', () {
    const c = AppConfig();
    expect(c.useDummy, isFalse);
    expect(c.demoMode, isFalse);
  });

  test(
    'tanpa URL/kunci Supabase, setupBackend menolak (bukan diam-diam dummy)',
    () async {
      await expectLater(
        setupBackend(config: const AppConfig()),
        throwsStateError,
      );
    },
  );

  test('fromEnvironment di debug tanpa konfigurasi jatuh ke mode demo', () {
    final c = AppConfig.fromEnvironment();
    expect(c.useDummy, isTrue);
    expect(c.demoMode, isTrue);
  });

  test('AppDependencies.dummy tetap mode demo bawaan', () {
    final d = AppDependencies.dummy(latency: Duration.zero);
    expect(d.config.useDummy, isTrue);
    expect(d.config.demoMode, isTrue);
  });
}

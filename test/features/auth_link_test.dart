import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/data/supabase/supabase_auth_repository.dart';
import 'package:rapatin/features/auth/auth_link_screens.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  group('isAuthCallbackUri / klasifikasi galat', () {
    test('mengenali kode, token, dan galat di query maupun fragmen', () {
      expect(isAuthCallbackUri(Uri.parse('http://x/?code=abc')), isTrue);
      expect(
        isAuthCallbackUri(Uri.parse('http://x/?token_hash=h&type=recovery')),
        isTrue,
      );
      expect(
        isAuthCallbackUri(Uri.parse('http://x/#access_token=a&type=signup')),
        isTrue,
      );
      expect(
        isAuthCallbackUri(
          Uri.parse('http://x/?error=access_denied#error_code=otp_expired'),
        ),
        isTrue,
      );
      expect(
        isAuthCallbackUri(Uri.parse('http://x/login?peran=mitra')),
        isFalse,
      );
      expect(isAuthCallbackUri(Uri.parse('http://x/')), isFalse);
    });

    test('alasan galat tautan', () {
      expect(
        linkErrorReason(sb.AuthException('Code verifier could not be found')),
        'link_other_device',
      );
      expect(
        linkErrorReason(
          sb.AuthException('Email link is invalid or has expired'),
        ),
        'link_expired',
      );
      expect(
        isLinkError(sb.AuthException('Email link is invalid or has expired')),
        isTrue,
      );
      expect(
        isLinkError(sb.AuthException('Invalid login credentials')),
        isFalse,
      );
    });
  });

  group('InMemoryAuthRepository: alur tautan', () {
    setUp(
      () => setupLocator(deps: AppDependencies.dummy(latency: Duration.zero)),
    );

    test('recovery → setNewPassword → masuk dengan sandi baru', () async {
      await deps.auth.handleAuthLink(
        Uri.parse('http://x/?type=recovery&email=penyewa1@rapatin.id'),
      );
      expect(deps.auth.pendingLink?.event, AuthLinkEvent.passwordRecovery);
      expect(deps.auth.currentUser, isNotNull);

      await expectLater(deps.auth.setNewPassword('short'), throwsA(anything));
      await expectLater(
        deps.auth.setNewPassword('rapatin-demo'),
        throwsA(anything),
      );
      await deps.auth.setNewPassword('sandi-baru-123');
      expect(deps.auth.pendingLink, isNull);

      await deps.auth.signOut();
      await expectLater(
        deps.auth.signIn(
          email: 'penyewa1@rapatin.id',
          password: 'rapatin-demo',
        ),
        throwsA(anything),
      );
      await deps.auth.signIn(
        email: 'penyewa1@rapatin.id',
        password: 'sandi-baru-123',
      );
    });

    test(
      'tautan galat → linkInvalid dengan alasan; signOut membersihkan',
      () async {
        await deps.auth.handleAuthLink(
          Uri.parse('http://x/?error=access_denied&error_code=otp_expired'),
        );
        expect(deps.auth.pendingLink?.event, AuthLinkEvent.linkInvalid);
        expect(deps.auth.pendingLink?.reason, 'link_expired');
        deps.auth.clearPendingLink();
        expect(deps.auth.pendingLink, isNull);
      },
    );
  });

  group('layar', () {
    setUp(
      () => setupLocator(deps: AppDependencies.dummy(latency: Duration.zero)),
    );

    testWidgets('AturSandi: validasi lalu simpan', (t) async {
      await deps.auth.handleAuthLink(
        Uri.parse('http://x/?type=recovery&email=penyewa1@rapatin.id'),
      );
      await t.pumpWidget(const MaterialApp(home: AturSandiScreen()));
      await t.tap(find.text('Simpan kata sandi'));
      await t.pump();
      expect(find.text('Kata sandi baru wajib diisi'), findsOneWidget);

      final f = find.byType(TextField);
      await t.enterText(f.at(0), 'sandi-baru-123');
      await t.enterText(f.at(1), 'beda-sandi-123');
      await t.tap(find.text('Simpan kata sandi'));
      await t.pump();
      expect(find.text('Kata sandi belum sama'), findsOneWidget);

      await t.enterText(f.at(1), 'sandi-baru-123');
      await t.tap(find.text('Simpan kata sandi'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(deps.auth.pendingLink, isNull);
    });

    testWidgets('TautanTidakBerlaku: teks sesuai alasan', (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: TautanTidakBerlakuScreen(alasan: 'link_other_device'),
        ),
      );
      expect(
        find.textContaining('browser dan perangkat yang sama'),
        findsOneWidget,
      );
      expect(find.text('Minta tautan baru'), findsOneWidget);
    });
  });
}

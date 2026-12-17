import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/account.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/riwayat_rekening.dart';

const _lama = BankAccount(
  bank: 'BCA',
  accountNumber: '8830012345',
  accountName: 'Mitra Lama',
);
const _baru = BankAccount(
  bank: 'BNI',
  accountNumber: '1234567890',
  accountName: 'Mitra Baru',
);

void main() {
  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  });

  test('mitra mengganti rekening: tercatat lama, baru, dan waktunya', () async {
    await deps.auth.signIn(
      email: 'mitra1@rapatin.id',
      password: 'rapatin-demo',
    );
    expect(await deps.payouts.accountChanges(), isEmpty);
    final sebelum = deps.auth.currentUser!.payoutAccount;
    await deps.auth.updatePayoutAccount(_baru);
    final log = await deps.payouts.accountChanges();
    expect(log, hasLength(1));
    expect(log.single.lama?.accountNumber, sebelum?.accountNumber);
    expect(log.single.baru.accountNumber, _baru.accountNumber);
    await deps.auth.updatePayoutAccount(_lama);
    final dua = await deps.payouts.accountChanges();
    expect(dua.first.baru.bank, 'BCA', reason: 'terbaru dulu');
  });

  test('riwayat hanya milik mitra yang masuk', () async {
    await deps.auth.signIn(
      email: 'mitra1@rapatin.id',
      password: 'rapatin-demo',
    );
    await deps.auth.updatePayoutAccount(_baru);
    await deps.auth.signOut();
    await deps.auth.signIn(
      email: 'mitra2@rapatin.id',
      password: 'rapatin-demo',
    );
    expect(await deps.payouts.accountChanges(), isEmpty);
  });

  test('linimasa gabung 3 sumber dan terurut terbaru dulu', () {
    final t = DateTime(2026, 12, 10, 9);
    final out = susunRiwayatRekening(
      ganti: [
        PayoutAccountChange(id: 'g1', changedAt: t, lama: _lama, baru: _baru),
      ],
      koreksi: [
        RecipientCorrection(
          id: 'k1',
          kind: RecipientKind.payout,
          itemId: 'p1',
          bookingId: 'b1',
          ownerId: 'm',
          threadId: 't',
          lastMessageId: 'x',
          oldBank: 'BNI',
          oldAccountNumber: '1234567890',
          oldAccountName: 'Mitra Baru',
          newBank: 'BRI',
          newAccountNumber: '5550001111',
          newAccountName: 'Mitra Baru',
          reason: 'salah ketik',
          adminId: 'a',
          createdAt: t.add(const Duration(days: 1)),
        ),
      ],
      payouts: [
        Payout(
          id: 'p1',
          bookingId: 'b1',
          partnerId: 'm',
          gross: 100000,
          partnerFee: 20000,
          net: 80000,
          readyAt: t.subtract(const Duration(days: 1)),
          recipientBank: 'BCA',
          recipientAccountNumber: '8830012345',
          recipientAccountName: 'Mitra Lama',
          status: PayoutStatus.paid,
          paidAt: t.add(const Duration(days: 2)),
        ),
        Payout(
          id: 'p2',
          bookingId: 'b2',
          partnerId: 'm',
          gross: 1,
          partnerFee: 0,
          net: 1,
          readyAt: t,
          recipientBank: 'BCA',
          recipientAccountNumber: '8830012345',
          recipientAccountName: 'Mitra Lama',
          status: PayoutStatus.cancelled,
        ),
      ],
      kodeBooking: (id) => id == 'b1' ? 'RPT-1' : null,
    );
    expect(out.map((e) => e.judul), [
      'Pencairan RPT-1',
      'Admin mengoreksi rekening pencairan RPT-1',
      'Kamu mengganti rekening',
    ]);
    expect(out[1].rinci, contains('Alasan: salah ketik'));
    expect(out[1].rinci, contains('BRI ••1111'));
  });

  test(
    'admin: rekening pengirim dikelompokkan, dihitung, terakhir dipakai',
    () async {
      await deps.auth.signIn(
        email: 'admin@rapatin.id',
        password: 'rapatin-demo',
      );
      final store = AdminStore(deps.admin, segarkanTiap: null);
      addTearDown(store.dispose);
      await store.muat();
      final awal = store.rekeningKeluar;
      final siap = [
        for (final p in store.pencairan)
          if (p.status == PayoutStatus.ready) p,
      ];
      if (siap.isEmpty) {
        markTestSkipped('seed tanpa payout siap cair');
        return;
      }
      const dari = BankAccount(bank: 'BCA', accountName: 'Rapatin Ops');
      await store.cairkan([siap.first], 'TRF-0001', dari);
      final daftar = store.rekeningKeluar;
      final baru = daftar.where(
        (r) => r.bank == 'BCA' && r.nama == 'Rapatin Ops',
      );
      expect(baru, hasLength(1));
      expect(baru.single.pencairan, 1);
      expect(baru.single.refund, 0);
      expect(
        daftar.first.nama,
        'Rapatin Ops',
        reason: 'terakhir dipakai di atas',
      );
      expect(daftar.length, awal.length + 1);
    },
  );
}

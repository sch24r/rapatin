import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/admin/admin_data.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/data/auth_service.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/enums.dart';

/// Repository yang gagal memuat dengan galat tertentu.
class _RepoGagal implements AdminRepository {
  Object? gagal;
  AdminRepository asli;
  _RepoGagal(this.asli);

  @override
  Stream<void> get changes => asli.changes;

  @override
  Future<AdminSnapshot> load() async {
    final g = gagal;
    if (g != null) throw g;
    return asli.load();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

const _sumber = BankAccount(bank: 'BCA', accountName: 'Rapatin');

Future<void> _boot() async {
  setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
}

Future<AdminStore> _store() async {
  final s = AdminStore(deps.admin, segarkanTiap: null);
  await s.muat();
  return s;
}

void main() {
  setUp(_boot);

  group('AdminStore memuat data bersama', () {
    test('memuat → siap, antrian terisi dari data bersama', () async {
      final s = await _store();
      expect(s.status, StatusMuat.siap);
      expect(s.bookings, isNotEmpty);
      expect(s.verifikasiMenunggu, isNotEmpty);
      expect(s.tempat, isNotEmpty);
      final t = s.verifikasiMenunggu.map((v) => v.tenggat).toList();
      expect([...t]..sort(), t, reason: 'urut tenggat terdekat');
    });

    test('gagal → pesan galat; galat tak dikenal diberi pesan umum', () async {
      final repo = _RepoGagal(deps.admin);
      final s = AdminStore(repo, segarkanTiap: null);
      repo.gagal = const RuleViolation('x', 'Server sibuk');
      await s.muat();
      expect(s.status, StatusMuat.gagal);
      expect(s.galat, 'Server sibuk');

      repo.gagal = StateError('boom');
      await s.muat();
      expect(s.galat, 'Terjadi kesalahan. Coba lagi.');

      repo.gagal = null;
      await s.muat();
      expect(s.status, StatusMuat.siap);
    });

    test('penyegaran diam yang gagal tetap menampilkan data lama', () async {
      final repo = _RepoGagal(deps.admin);
      final s = AdminStore(repo, segarkanTiap: null);
      await s.muat();
      final jumlah = s.bookings.length;
      repo.gagal = StateError('putus');
      await s.muat(diam: true);
      expect(s.status, StatusMuat.siap);
      expect(s.bookings.length, jumlah);
    });

    test('berhenti (keluar) mengosongkan data', () async {
      final s = await _store();
      s.berhenti();
      expect(s.bookings, isEmpty);
      expect(s.verifikasi, isEmpty);
    });
  });

  group('aksi admin lewat store', () {
    test('terima pembayaran: lunas + payout dibuat', () async {
      final s = await _store();
      final v = s.verifikasiMenunggu.first;
      await s.terimaPembayaran(v, v.sisaTagihan);
      final b = s.booking(v.booking.code)!;
      expect(b.status, BookingStatus.paid);
      expect(
        s.verifikasi.firstWhere((x) => x.payment.id == v.payment.id).status,
        StatusAntrian.selesai,
      );
      expect(s.pencairan.any((p) => p.booking.code == b.code), isTrue);
    });

    test('tolak pembayaran memberi jendela unggah ulang', () async {
      final s = await _store();
      final v = s.verifikasiMenunggu.first;
      await s.tolakPembayaran(v, 'Nominal tidak sesuai');
      final b = s.booking(v.booking.code)!;
      expect(b.status, BookingStatus.awaitingPayment);
      expect(b.booking.reuploadDeadline, isNotNull);
    });

    test('refund selesai menyimpan rekening pengirim Rapatin', () async {
      final s = await _store();
      // Hanya refund yang rekening penyewanya sudah terisi yang bisa diselesaikan.
      final r = s.refundMenunggu
          .where((x) => x.cancellation.refundAccountNumber != null)
          .firstOrNull;
      if (r == null) return; // seed tanpa refund tertunda
      await s.selesaikanRefund(r, 'TRF-0001', _sumber);
      final baru = s.refund.firstWhere(
        (x) => x.cancellation.id == r.cancellation.id,
      );
      expect(baru.status, RefundStatus.done);
      expect(baru.cancellation.sentFromBank, 'BCA');
    });
  });

  group('turunan tampilan', () {
    test('label: batal + refund memakai status refund', () async {
      final s = await _store();
      final r = s.refund.firstOrNull;
      if (r == null) return;
      final l = s.labelStatus(r.booking);
      expect(l.teks, startsWith('Refund'));
    });

    test(
      'pendapatan Rapatin: lunas = fee layanan + fee mitra − kode unik',
      () async {
        final s = await _store();
        final b = s.bookings.firstWhere((b) => b.status == BookingStatus.paid);
        expect(s.pendapatanRapatin(b), 3000 + 20000 - b.booking.uniqueCode);
      },
    );

    test('belum dibayar → 0', () async {
      final s = await _store();
      final b = s.bookings.firstWhere(
        (b) => b.status == BookingStatus.awaitingPayment,
      );
      expect(s.pendapatanRapatin(b), 0);
    });

    test('terima sebagian: dibayar sebagian, QRIS sisa, lalu lunas', () async {
      final s = await _store();
      final v = s.verifikasiMenunggu.first;
      final sebagian = v.sisaTagihan ~/ 2 ~/ 1000 * 1000;
      await s.terimaPembayaran(v, sebagian);
      var b = s.booking(v.booking.code)!;
      expect(b.status, BookingStatus.partiallyPaid);
      expect(b.booking.paidAmount, sebagian);
      expect(b.booking.topupAmount, isNull);
      await s.terbitkanQrisSisa(b.booking.id);
      b = s.booking(v.booking.code)!;
      expect(b.booking.topupAmount, b.booking.totalAmount - sebagian);
    });

    test('nominal melebihi sisa ditolak', () async {
      final s = await _store();
      final v = s.verifikasiMenunggu.first;
      expect(
        () => s.terimaPembayaran(v, v.sisaTagihan + 1),
        throwsA(isA<RuleViolation>()),
      );
    });
  });

  group('auth admin', () {
    test('akun non-admin ditolak, admin masuk, keluar', () async {
      final auth = RepoAuthService();
      await expectLater(
        auth.masuk(email: 'penyewa1@rapatin.id', sandi: 'rapatin-demo'),
        throwsA(isA<RuleViolation>()),
      );
      expect(auth.sudahMasuk, isFalse);
      await auth.masuk(email: 'admin@rapatin.id', sandi: 'rapatin-demo');
      expect(auth.sudahMasuk, isTrue);
      await auth.keluar();
      expect(auth.sudahMasuk, isFalse);
      auth.dispose();
    });
  });
}

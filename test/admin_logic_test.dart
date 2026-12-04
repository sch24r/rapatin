import 'package:flutter_test/flutter_test.dart';

import 'package:rapatin/admin/admin_data.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/data/admin_repository.dart';
import 'package:rapatin/admin/data/auth_service.dart';
import 'package:rapatin/admin/data/dummy_admin_repository.dart';
import 'package:rapatin/data/dummy_data.dart';
import 'package:rapatin/data/models.dart';

/// Booking contoh: 2 jam di ruang pertama King Kong, 10 orang.
Booking _booking({
  String kode = 'RPT-0001',
  BookingStatus status = BookingStatus.lunas,
  DateTime? tanggal,
  int jamMulai = 19,
  int kodeUnik = 427,
  int diskon = 0,
}) {
  final venue = semuaVenue.first;
  return Booking(
    kode: kode,
    venue: venue,
    room: venue.rooms.first,
    organisasi: 'HIMA Informatika',
    acara: 'Rapat Kerja',
    tanggal: tanggal ?? DateTime(2026, 12, 20),
    jamMulai: jamMulai,
    jamSelesai: jamMulai + 2,
    orang: 10,
    status: status,
    kodeUnik: kodeUnik,
    diskon: diskon,
  );
}

Refund _refund(Booking b, StatusRefund status) => Refund(
  booking: b,
  namaPenyewa: 'Rizky',
  diajukan: DateTime(2026, 12, 1),
  alasan: 'Acara diundur',
  rekening: const Rekening('BCA', '0123456789', 'Rizky'),
)..status = status;

/// Repository yang selalu mengembalikan data tetap; aksi tidak dipakai.
class _RepoTetap implements AdminRepository {
  _RepoTetap({this.bookings = const [], this.refund = const []});

  final List<Booking> bookings;
  final List<Refund> refund;
  Object? gagal;
  int dipanggil = 0;

  @override
  Future<AdminSnapshot> muat() async {
    dipanggil++;
    final g = gagal;
    if (g != null) throw g;
    return AdminSnapshot(
      waktu: DateTime(2026, 12, 4, 10),
      bookings: bookings,
      verifikasi: const [],
      refund: refund,
      pencairan: const [],
      tempat: const [],
      chat: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<AdminStore> _storeDari(AdminRepository repo) async {
  final s = AdminStore(repo, segarkanTiap: null);
  await s.muat();
  return s;
}

void main() {
  group('rincian uang booking', () {
    test('total, kotor, bersih sesuai rumus', () {
      final b = _booking(diskon: 15000, kodeUnik: 427);
      expect(b.kotor, b.sewa + b.minOrder - 15000);
      expect(b.total, b.kotor + 3000 - 427);
      expect(b.bersih, b.kotor - 20000);
    });

    test('refund = total − biaya layanan, pencairan = bagian bersih mitra', () {
      final b = _booking();
      expect(_refund(b, StatusRefund.diproses).nominal, b.total - 3000);
      final p = Pencairan(
        booking: b,
        rekening: const Rekening('BCA', '7710984821', 'CV King Kong'),
        siapCairAt: DateTime(2026, 12, 6),
      );
      expect(p.nominal, b.bersih);
      expect(p.kotor, b.kotor);
      expect(p.tenggat, DateTime(2026, 12, 8));
    });

    test('verifikasi: cocok hanya bila nominal sama persis', () {
      final b = _booking();
      Verifikasi v(int nominal) => Verifikasi(
        booking: b,
        namaPenyewa: 'Nadia',
        diunggah: DateTime(2026, 12, 4, 8),
        nominalTransfer: nominal,
        bankPengirim: 'BCA',
      );
      expect(v(b.total).cocok, isTrue);
      expect(v(b.total - 1000).selisih, -1000);
      expect(v(b.total + 1).cocok, isFalse);
      expect(v(b.total).tenggat, DateTime(2026, 12, 5, 8));
    });
  });

  group('batasPembatalan = MIN(lunas + 48 jam, mulai − 24 jam)', () {
    test('acara masih jauh: lunas + 48 jam', () {
      final b = _booking(tanggal: DateTime(2026, 12, 20), jamMulai: 19);
      final lunas = DateTime(2026, 12, 4, 10);
      expect(batasPembatalan(b, lunas), DateTime(2026, 12, 6, 10));
    });

    test('acara dekat: mulai − 24 jam', () {
      final b = _booking(tanggal: DateTime(2026, 12, 5), jamMulai: 19);
      final lunas = DateTime(2026, 12, 4, 10);
      expect(batasPembatalan(b, lunas), DateTime(2026, 12, 4, 19));
    });

    test('tepat sama: hasilnya tetap waktu yang sama', () {
      final b = _booking(tanggal: DateTime(2026, 12, 7), jamMulai: 10);
      final lunas = DateTime(2026, 12, 4, 10);
      expect(batasPembatalan(b, lunas), DateTime(2026, 12, 6, 10));
    });
  });

  group('pendapatan Rapatin', () {
    test('lunas dan selesai: 3.000 + 20.000 − kode unik', () async {
      final lunas = _booking(kode: 'A', kodeUnik: 536);
      final selesai = _booking(kode: 'B', status: BookingStatus.selesai);
      final s = await _storeDari(_RepoTetap(bookings: [lunas, selesai]));
      expect(s.pendapatanRapatin(lunas), 3000 + 20000 - 536);
      expect(s.pendapatanRapatin(selesai), 3000 + 20000 - 427);
    });

    test('dibatalkan: 3.000 hanya setelah refund selesai', () async {
      final a = _booking(kode: 'A', status: BookingStatus.dibatalkan);
      final b = _booking(kode: 'B', status: BookingStatus.dibatalkan);
      final c = _booking(kode: 'C', status: BookingStatus.dibatalkan);
      final s = await _storeDari(
        _RepoTetap(
          bookings: [a, b, c],
          refund: [
            _refund(a, StatusRefund.selesai),
            _refund(b, StatusRefund.diproses),
          ],
        ),
      );
      expect(s.pendapatanRapatin(a), 3000);
      expect(s.pendapatanRapatin(b), 0);
      expect(s.pendapatanRapatin(c), 0, reason: 'batal sebelum bayar');
    });

    test('belum dibayar: 0', () async {
      final s = await _storeDari(_RepoTetap());
      for (final st in [
        BookingStatus.menungguKonfirmasi,
        BookingStatus.menungguPembayaran,
        BookingStatus.menungguVerifikasi,
        BookingStatus.ditolak,
        BookingStatus.kedaluwarsa,
      ]) {
        expect(s.pendapatanRapatin(_booking(status: st)), 0, reason: '$st');
      }
    });
  });

  group('label status', () {
    test('booking dibatalkan memakai status refund', () async {
      final a = _booking(kode: 'A', status: BookingStatus.dibatalkan);
      final b = _booking(kode: 'B', status: BookingStatus.dibatalkan);
      final c = _booking(kode: 'C', status: BookingStatus.dibatalkan);
      final s = await _storeDari(
        _RepoTetap(
          bookings: [a, b, c],
          refund: [
            _refund(a, StatusRefund.diproses),
            _refund(b, StatusRefund.selesai),
          ],
        ),
      );
      expect(s.labelStatus(a).teks, 'Refund diproses');
      expect(s.labelStatus(b).teks, 'Refund selesai');
      expect(s.labelStatus(c).teks, BookingStatus.dibatalkan.label);
    });

    test('status lain memakai label booking', () async {
      final s = await _storeDari(_RepoTetap());
      final b = _booking(status: BookingStatus.lunas);
      expect(s.labelStatus(b).teks, BookingStatus.lunas.label);
    });
  });

  group('repository dummy (tiruan RPC + pg_cron)', () {
    late DateTime waktu;
    late DummyAdminRepository repo;

    setUp(() {
      waktu = DateTime.now();
      repo = DummyAdminRepository(
        sekarang: waktu,
        jeda: Duration.zero,
        jedaAksi: Duration.zero,
        jam: () => waktu,
      );
    });

    test('terima pembayaran: lunas + pencairan ditahan + notifikasi', () async {
      await repo.muat();
      final v = repo.verifikasi.first;
      final kode = v.booking.kode;
      final jumlahAwal = repo.pencairan.length;

      await repo.terimaPembayaran(v);

      final b = repo.bookings.firstWhere((b) => b.kode == kode);
      expect(b.status, BookingStatus.lunas);
      expect(v.status, StatusAntrian.selesai);
      expect(repo.pencairan.length, jumlahAwal + 1);
      final p = repo.pencairan.last;
      expect(p.booking.kode, kode);
      expect(p.status, StatusPencairan.ditahan);
      expect(p.siapCairAt, batasPembatalan(b, waktu));
      expect(repo.notifikasi.map((n) => n.judul), [
        'Pembayaran diterima',
        'Booking lunas',
      ]);
    });

    test('terima dua kali ditolak (tidak membuat pencairan ganda)', () async {
      final v = repo.verifikasi.first;
      await repo.terimaPembayaran(v);
      final jumlah = repo.pencairan.length;
      await expectLater(
        repo.terimaPembayaran(v),
        throwsA(isA<AdminRepoException>()),
      );
      expect(repo.pencairan.length, jumlah);
    });

    test('tolak pembayaran: booking kembali menunggu pembayaran', () async {
      final v = repo.verifikasi.first;
      await repo.tolakPembayaran(v, 'Nominal tidak sesuai tagihan.');
      expect(v.status, StatusAntrian.ditolak);
      expect(v.alasanTolak, 'Nominal tidak sesuai tagihan.');
      expect(
        repo.bookings.firstWhere((b) => b.kode == v.booking.kode).status,
        BookingStatus.menungguPembayaran,
      );
    });

    test('cron: ditahan → siap dicairkan setelah masa pembatalan', () async {
      final v = repo.verifikasi.first;
      await repo.terimaPembayaran(v);
      final p = repo.pencairan.last;

      await repo.muat();
      expect(p.status, StatusPencairan.ditahan);

      waktu = p.siapCairAt.subtract(const Duration(minutes: 1));
      await repo.muat();
      expect(p.status, StatusPencairan.ditahan);

      waktu = p.siapCairAt;
      await repo.muat();
      expect(p.status, StatusPencairan.siapDicairkan);
    });

    test('cairkan hanya yang siap; yang ditahan tidak ikut', () async {
      await repo.muat();
      final siap = repo.pencairan
          .where((p) => p.status == StatusPencairan.siapDicairkan)
          .first;
      final ditahan = repo.pencairan
          .where((p) => p.status == StatusPencairan.ditahan)
          .first;

      await repo.cairkan([siap, ditahan], 'TRF-0412-001');

      expect(siap.status, StatusPencairan.dicairkan);
      expect(siap.referensi, 'TRF-0412-001');
      expect(siap.dicairkanAt, waktu);
      expect(ditahan.status, StatusPencairan.ditahan);
      expect(ditahan.referensi, isNull);
    });

    test('cairkan tanpa item siap ditolak', () async {
      await repo.muat();
      final ditahan = repo.pencairan
          .where((p) => p.status == StatusPencairan.ditahan)
          .toList();
      await expectLater(
        repo.cairkan(ditahan, 'TRF-X'),
        throwsA(isA<AdminRepoException>()),
      );
    });

    test('refund selesai: pencairan booking itu batal', () async {
      final r = repo.refund.firstWhere(
        (r) => r.status == StatusRefund.diproses,
      );
      await repo.selesaikanRefund(r, 'TRF-RF-0001');
      expect(r.status, StatusRefund.selesai);
      expect(r.referensi, 'TRF-RF-0001');
      final p = repo.pencairan.where((p) => p.booking.kode == r.booking.kode);
      expect(p, isNotEmpty);
      expect(p.every((p) => p.status == StatusPencairan.batal), isTrue);
    });

    test('data contoh: paling banyak satu pencairan lewat tenggat', () async {
      final s = await repo.muat();
      final lewat = s.pencairan.where(
        (p) =>
            p.status == StatusPencairan.siapDicairkan &&
            p.tenggat.isBefore(s.waktu),
      );
      expect(lewat.length, lessThanOrEqualTo(1));
    });
  });

  group('AdminStore memuat data', () {
    test('memuat → siap', () async {
      final repo = _RepoTetap(bookings: [_booking()]);
      final s = AdminStore(repo, segarkanTiap: null);
      expect(s.status, StatusMuat.memuat);
      final f = s.muat();
      expect(s.status, StatusMuat.memuat);
      await f;
      expect(s.status, StatusMuat.siap);
      expect(s.bookings, hasLength(1));
    });

    test('gagal → pesan galat, lalu coba lagi berhasil', () async {
      final repo = _RepoTetap(bookings: [_booking()])
        ..gagal = const AdminRepoException('Server tidak bisa dihubungi.');
      final s = AdminStore(repo, segarkanTiap: null);
      await s.muat();
      expect(s.status, StatusMuat.gagal);
      expect(s.galat, 'Server tidak bisa dihubungi.');

      repo.gagal = null;
      await s.muat();
      expect(s.status, StatusMuat.siap);
      expect(s.galat, isNull);
    });

    test('galat tak dikenal diberi pesan umum', () async {
      final repo = _RepoTetap()..gagal = StateError('x');
      final s = AdminStore(repo, segarkanTiap: null);
      await s.muat();
      expect(s.galat, 'Terjadi kesalahan yang tidak terduga. Coba lagi.');
    });

    test('penyegaran diam yang gagal tetap menampilkan data lama', () async {
      final repo = _RepoTetap(bookings: [_booking()]);
      final s = await _storeDari(repo);
      repo.gagal = const AdminRepoException('putus');
      await s.muat(diam: true);
      expect(s.status, StatusMuat.siap);
      expect(s.bookings, hasLength(1));
    });

    test('berhenti (keluar) mengosongkan data', () async {
      final s = await _storeDari(_RepoTetap(bookings: [_booking()]));
      s.berhenti();
      expect(s.bookings, isEmpty);
      expect(s.status, StatusMuat.memuat);
    });

    test('aksi lewat store memuat ulang data', () async {
      final repo = DummyAdminRepository(
        jeda: Duration.zero,
        jedaAksi: Duration.zero,
      );
      final s = await _storeDari(repo);
      final jumlah = s.verifikasiMenunggu.length;
      await s.terimaPembayaran(s.verifikasiMenunggu.first);
      expect(s.verifikasiMenunggu.length, jumlah - 1);
      expect(s.pencairanDitahan.length, greaterThan(0));
    });
  });

  group('auth dummy', () {
    test('sandi salah ditolak, sandi benar masuk, keluar mengosongkan', () async {
      final auth = DummyAuthService(jeda: Duration.zero);
      expect(auth.sudahMasuk, isFalse);

      await expectLater(
        auth.masuk(email: DummyAuthService.emailDemo, sandi: 'salah'),
        throwsA(isA<AdminRepoException>()),
      );
      expect(auth.sudahMasuk, isFalse);

      await auth.masuk(
        email: ' ADMIN@rapatin.id ',
        sandi: DummyAuthService.sandiDemo,
      );
      expect(auth.sudahMasuk, isTrue);
      expect(auth.pengguna!.email, DummyAuthService.emailDemo);

      await auth.keluar();
      expect(auth.sudahMasuk, isFalse);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/mitra_laporan_saya_screen.dart';

void main() {
  final buka = DateTime(2026, 12, 15, 10);
  Dispute d({
    required UserRole oleh,
    DateTime? partner,
    DateTime? penyewa,
    DisputeStatus status = DisputeStatus.open,
    DisputeOutcome? hasil,
  }) => Dispute(
    id: 'd',
    bookingId: 'b',
    reporterId: 'x',
    reporterRole: oleh,
    description: 'x',
    status: status,
    outcome: hasil,
    partnerRespondedAt: partner,
    renterRespondedAt: penyewa,
    openedAt: buka,
  );
  final sebelum = buka.add(const Duration(hours: 5));
  final sesudah = buka.add(const Duration(hours: 25));

  test('laporan mitra: menunggu penyewa, lalu lewat tenggat', () {
    final x = d(oleh: UserRole.partner);
    expect(
      statusLaporanMitra(x, sebelum),
      startsWith('Menunggu tanggapan penyewa'),
    );
    expect(
      statusLaporanMitra(x, sesudah),
      'Penyewa tidak menanggapi, menunggu keputusan admin',
    );
  });

  test('laporan mitra: penyewa sudah menanggapi → menunggu admin', () {
    final x = d(oleh: UserRole.partner, penyewa: sebelum);
    expect(statusLaporanMitra(x, sebelum), 'Menunggu keputusan admin');
  });

  test('sengketa penyewa: mitra perlu menanggapi, lalu lewat tenggat', () {
    final x = d(oleh: UserRole.renter);
    expect(statusLaporanMitra(x, sebelum), startsWith('Perlu kamu tanggapi'));
    expect(
      statusLaporanMitra(x, sesudah),
      'Tenggat tanggapanmu lewat, menunggu keputusan admin',
    );
  });

  test('sengketa penyewa: mitra sudah menanggapi → menunggu admin', () {
    final x = d(oleh: UserRole.renter, partner: sebelum);
    expect(statusLaporanMitra(x, sesudah), 'Menunggu keputusan admin');
  });

  test('sudah diputuskan menampilkan hasil', () {
    final x = d(
      oleh: UserRole.partner,
      status: DisputeStatus.resolved,
      hasil: DisputeOutcome.damages,
    );
    expect(statusLaporanMitra(x, sesudah), 'Diputuskan: Ganti rugi');
  });
}

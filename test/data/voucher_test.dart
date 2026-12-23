import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/core/policy/booking_policy.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/domain/voucher.dart';

final t0 = DateTime(2026, 12, 7, 12);
final renter = SeedData.renterIds[0];
final partner = SeedData.partnerIds[0];
final admin = SeedData.adminId;

void main() {
  late InMemoryBackend b;
  late DateTime now;
  setUp(() {
    now = t0;
    b = InMemoryBackend(clock: () => now);
    SeedData.load(b, now: t0);
  });

  String buat(Voucher v) {
    b.saveVoucher(admin, v);
    return b.vouchers.values.last.id;
  }

  Voucher v({
    String code = 'HEMAT',
    String? name,
    VoucherKind kind = VoucherKind.amount,
    int value = 15000,
    int? max,
    bool newOnly = false,
    DateTime? start,
    DateTime? end,
    int? days,
  }) => Voucher(
    id: '',
    code: code,
    name: name ?? 'Promo $code',
    kind: kind,
    value: value,
    maxDiscount: max,
    newUsersOnly: newOnly,
    startsAt: start,
    endsAt: end,
    useWithinDays: days,
  );

  // Ruang VIP, hari ke-10 pukul 18.00 (di luar jam promo).
  String pesan(String? voucherId, {int day = 17, int hour = 18}) => b
      .createBooking(
        renterId: renter,
        organizationId: Ids.of('organization', 1),
        roomId: Ids.of('room', 2),
        startsAt: DateTime(2026, 12, day, hour),
        endsAt: DateTime(2026, 12, day, hour + 2),
        guestCount: 20,
        eventName: 'Rapat',
        voucherId: voucherId,
        acceptedVenueRules: true,
      )
      .id;

  Matcher gagal(String code) =>
      throwsA(isA<RuleViolation>().having((e) => e.code, 'code', code));

  test('tidak muat berarti ditolak, bukan dipangkas', () {
    final persen = v(kind: VoucherKind.percent, value: 50, max: 30000);
    expect(persen.discountFor(40000), 20000);
    expect(persen.discountFor(200000), 30000);
    expect(v(value: 29000).rejection(30000), isNull);
    expect(v(value: 29001).rejection(30000), 'voucher_too_large');
    expect(v(value: 50000).discountFor(30000), 0);
    expect(
      v().copyWith(minSpend: 100000).rejection(99999),
      'voucher_min_spend',
    );
    expect(v(value: 50000).worstRevenue, -27999);
    final batas = v(kind: VoucherKind.percent, value: 10, max: 100000);
    expect(batas.lossFromGross, 220015);
    expect(batas.discountFor(220014), 22001); // pas impas
    expect(batas.discountFor(220015), 22002);
    expect(
      v(kind: VoucherKind.percent, value: 10, max: 22000).lossFromGross,
      isNull,
    );
  });

  test('kuota membatasi klaim', () {
    buat(v().copyWith(quota: 1));
    b.claimVoucher(renter, 'HEMAT');
    expect(
      () => b.claimVoucher(SeedData.renterIds[1], 'HEMAT'),
      gagal('voucher_quota_full'),
    );
    expect(() => b.claimVoucher(renter, 'HEMAT'), gagal('voucher_claimed'));
  });

  test('isian admin divalidasi', () {
    final end = t0.add(const Duration(days: 5));
    for (final salah in [
      v(kind: VoucherKind.percent, value: 100, max: 1),
      v(kind: VoucherKind.percent, value: 10),
      v(value: 0),
      v(name: '  '),
      v(name: 'ab'),
      v(name: 'x' * 41),
      v(start: t0),
      v(start: t0, end: end, days: 6),
    ]) {
      expect(() => b.saveVoucher(admin, salah), gagal('voucher_invalid'));
    }
    buat(v(start: t0, end: end, days: 5));
    expect(() => b.saveVoucher(admin, v()), gagal('voucher_code_taken'));
    expect(() => b.saveVoucher(renter, v(code: 'LAIN')), gagal('forbidden'));
    expect(
      () => b.saveVoucher(admin, v(code: 'LAIN', name: 'promo hemat')),
      gagal('voucher_name_taken'),
    );
  });

  test('hapus lunak: tak bisa dipakai, nama bebas, kode tidak', () {
    final id = buat(v(name: 'Promo'));
    b.claimVoucher(renter, 'HEMAT');
    expect(() => b.deleteVoucher(renter, id), gagal('forbidden'));
    b.deleteVoucher(admin, id);
    expect(b.vouchersOf(renter), isEmpty);
    expect(() => pesan(id), gagal('voucher_not_found'));
    expect(
      () => b.claimVoucher(SeedData.renterIds[1], 'HEMAT'),
      gagal('voucher_not_found'),
    );
    expect(
      () => b.setVoucherActive(admin, id, true),
      gagal('voucher_not_found'),
    );
    expect(() => b.deleteVoucher(admin, id), gagal('voucher_not_found'));
    buat(v(code: 'BARU', name: 'Promo'));
    expect(
      () => b.saveVoucher(admin, v(name: 'Lain')),
      gagal('voucher_code_taken'),
    );
  });

  test('klaim sekali; pakai sekali; kembali bila ditolak sebelum lunas', () {
    final id = buat(v());
    b.claimVoucher(renter, ' hemat ');
    expect(() => b.claimVoucher(renter, 'HEMAT'), gagal('voucher_claimed'));

    final bid = pesan(id);
    final booking = b.booking(bid);
    expect(booking.voucherDiscount, 15000);
    expect(booking.discount, 0);
    expect(
      booking.totalAmount,
      booking.price.gross + BookingPolicy.serviceFee - 15000,
    );
    expect(() => pesan(id, day: 18), gagal('voucher_used'));

    b.respondBooking(
      partnerId: partner,
      bookingId: bid,
      accept: false,
      reason: RejectReason.full,
    );
    expect(b.vouchersOf(renter).single.state(now), VoucherState.ready);
    expect(b.booking(pesan(id, day: 18)).voucherDiscount, 15000);
  });

  test('toggle off, masa berlaku, dan batas hari setelah klaim', () {
    final id = buat(
      v(start: t0, end: t0.add(const Duration(days: 30)), days: 3),
    );
    b.claimVoucher(renter, 'HEMAT');
    b.setVoucherActive(admin, id, false);
    expect(() => pesan(id), gagal('voucher_inactive'));
    b.setVoucherActive(admin, id, true);

    now = t0.add(const Duration(days: 3));
    expect(b.vouchersOf(renter).single.state(now), VoucherState.expired);
    expect(() => pesan(id), gagal('voucher_expired'));

    buat(
      v(
        code: 'NANTI',
        start: now.add(const Duration(days: 1)),
        end: now.add(const Duration(days: 2)),
      ),
    );
    expect(() => b.claimVoucher(renter, 'NANTI'), gagal('voucher_not_started'));
  });

  test('khusus pengguna baru ditolak setelah punya acara selesai', () {
    buat(v(code: 'BARU', newOnly: true));
    expect(
      b.bookings.values.any(
        (x) => x.renterId == renter && x.status == BookingStatus.completed,
      ),
      isTrue,
    );
    expect(
      () => b.claimVoucher(renter, 'BARU'),
      gagal('voucher_new_users_only'),
    );
  });
}

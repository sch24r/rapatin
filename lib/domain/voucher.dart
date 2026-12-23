import 'package:freezed_annotation/freezed_annotation.dart';

import '../core/format.dart';
import '../core/policy/booking_policy.dart';

part 'voucher.freezed.dart';
part 'voucher.g.dart';

enum VoucherKind { amount, percent }

/// Kode voucher buatan admin. Potongannya ditanggung Rapatin.
/// Aturannya dicerminkan di `supabase/migrations/*_vouchers.sql`.
@freezed
abstract class Voucher with _$Voucher {
  const Voucher._();
  const factory Voucher({
    required String id,
    required String code,

    /// Judul yang dilihat admin dan penyewa.
    required String name,
    required VoucherKind kind,

    /// Rupiah ([VoucherKind.amount]) atau persen 1–99.
    required int value,

    /// Batas rupiah, hanya untuk persen.
    int? maxDiscount,
    @Default(false) bool newUsersOnly,
    @Default(true) bool active,

    /// Masa berlaku; keduanya null = tanpa batas waktu.
    DateTime? startsAt,
    DateTime? endsAt,

    /// Harus dipakai paling lambat sekian hari setelah diklaim; null = bebas.
    int? useWithinDays,

    /// Minimum sewa + min. order; null = tanpa minimum.
    int? minSpend,

    /// Jumlah klaim maksimum; null = tanpa batas.
    int? quota,

    /// Terisi = dihapus admin; datanya disimpan untuk booking lama.
    DateTime? deletedAt,
  }) = _Voucher;

  factory Voucher.fromJson(Map<String, dynamic> json) =>
      _$VoucherFromJson(json);

  /// "Potongan Rp15.000" · "Diskon 20% (maks Rp30.000)".
  String get benefit => kind == VoucherKind.amount
      ? 'Potongan ${rupiah(value)}'
      : 'Diskon $value% (maks ${rupiah(maxDiscount ?? 0)})';

  /// Nilai maksimum [useWithinDays] untuk masa berlaku tertentu.
  static int? maxUseDays(DateTime? startsAt, DateTime? endsAt) =>
      startsAt == null || endsAt == null
      ? null
      : endsAt.difference(startsAt).inDays;

  /// Batas pakai voucher yang diklaim pada [claimedAt]; null = tanpa batas.
  DateTime? expiresAt(DateTime claimedAt) {
    final days = useWithinDays;
    if (days == null) return endsAt;
    final d = claimedAt.add(Duration(days: days));
    final end = endsAt;
    return end != null && end.isBefore(d) ? end : d;
  }

  /// Potongan nominal untuk harga [gross] (sewa + min. order).
  int cutFor(int gross) {
    final raw = kind == VoucherKind.amount
        ? value
        : (gross * value / 100).round();
    return maxDiscount != null && raw > maxDiscount! ? maxDiscount! : raw;
  }

  /// Kode galat bila voucher tak bisa dipasang pada [gross]; null = bisa.
  /// Potongan tidak pernah dipangkas: tidak muat berarti ditolak.
  String? rejection(int gross) {
    if (minSpend != null && gross < minSpend!) return 'voucher_min_spend';
    final cut = cutFor(gross);
    if (cut <= 0) return 'voucher_no_discount';
    if (gross - cut < BookingPolicy.minAfterVoucher) return 'voucher_too_large';
    return null;
  }

  int discountFor(int gross) => rejection(gross) == null ? cutFor(gross) : 0;

  /// Pendapatan Rapatin terburuk dari satu pemakaian (negatif = rugi):
  /// biaya layanan + fee mitra − kode unik terbesar − potongan terbesar.
  int get worstRevenue =>
      BookingPolicy.serviceFee +
      BookingPolicy.partnerFee -
      999 -
      (kind == VoucherKind.amount ? value : maxDiscount ?? 0);

  /// Belanja terkecil yang membuat voucher persen merugi pada kasus terburuk;
  /// null bila tidak pernah rugi atau voucher nominal.
  int? get lossFromGross => kind == VoucherKind.percent && worstRevenue < 0
      // −50: potongan persen dibulatkan ke rupiah terdekat (lihat cutFor).
      ? ((worstRevenue + (maxDiscount ?? 0) + 1) * 100 - 50 + value - 1) ~/
            value
      : null;
}

enum VoucherState { ready, used, inactive, notStarted, expired }

/// Voucher yang dimiliki seorang penyewa.
@freezed
abstract class VoucherClaim with _$VoucherClaim {
  const VoucherClaim._();
  const factory VoucherClaim({
    required Voucher voucher,
    required DateTime claimedAt,

    /// Kode booking yang sedang memakai voucher ini; null = belum dipakai.
    String? bookingCode,
  }) = _VoucherClaim;

  factory VoucherClaim.fromJson(Map<String, dynamic> json) =>
      _$VoucherClaimFromJson(json);

  DateTime? get expiresAt => voucher.expiresAt(claimedAt);

  VoucherState state(DateTime now) {
    if (bookingCode != null) return VoucherState.used;
    final end = expiresAt;
    if (end != null && !now.isBefore(end)) return VoucherState.expired;
    if (!voucher.active) return VoucherState.inactive;
    final start = voucher.startsAt;
    if (start != null && now.isBefore(start)) return VoucherState.notStarted;
    return VoucherState.ready;
  }
}

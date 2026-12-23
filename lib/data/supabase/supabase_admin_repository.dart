import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/wib.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/voucher.dart';
import '../repositories/repositories.dart';
import 'mappers.dart';
import 'supabase_repositories.dart' show snake;
import 'supabase_support.dart';

/// Aksi dan pembacaan dashboard admin lewat RPC + RLS admin.
class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._c)
    : _signal = RealtimeSignal(_c, [
        'bookings',
        'payments',
        'payouts',
        'cancellations',
        'disputes',
        'renter_warnings',
        'venues',
        'support_threads',
        'support_messages',
        'partner_penalties',
        'payment_settings',
        'qris_versions',
        'recipient_corrections',
        'profiles',
        'admin_logs',
      ], name: 'admin');
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  /// Ukuran halaman (sama dengan `max_rows` PostgREST default). Tabel dibaca
  /// halaman demi halaman sampai habis, jadi tak ada data yang terpotong diam-diam.
  static const batas = 1000;

  /// Pengaman: maksimal halaman per tabel (≈ 100 ribu baris).
  static const _maksHalaman = 100;

  /// Ambil semua baris: [halaman] membangun query untuk rentang `[dari, sampai]`
  /// dan harus punya urutan yang stabil (sertakan `id` sebagai pembeda).
  static Future<List<dynamic>> semua(
    Future<dynamic> Function(int dari, int sampai) halaman,
  ) async {
    final out = <dynamic>[];
    for (var i = 0; i < _maksHalaman; i++) {
      final dari = i * batas;
      final rows = await halaman(dari, dari + batas - 1) as List;
      out.addAll(rows);
      if (rows.length < batas) break;
    }
    return out;
  }

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<AdminSnapshot> load() => guard(() async {
    final r = await Future.wait<dynamic>([
      _c.rpc('server_now'),
      semua(
        (a, b) => _c
            .from('bookings')
            .select(bookingSelect)
            .order('created_at', ascending: false)
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('venues')
            .select(venueSelect)
            .order('created_at')
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('payouts')
            .select()
            .order('ready_at')
            .order('id')
            .range(a, b),
      ),
      _c.from('payment_settings').select().single(),
      _c
          .from('admin_logs')
          .select()
          .order('created_at', ascending: false)
          .limit(200),
      semua(
        (a, b) => _c.from('partner_penalties').select().order('id').range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('renter_warnings')
            .select()
            .order('created_at')
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('support_threads')
            .select('*, support_messages(*), profiles(name, role)')
            .order('created_at')
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('profiles')
            .select()
            .neq('role', 'admin')
            .order('created_at', ascending: false)
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('qris_versions')
            .select()
            .order('created_at')
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('recipient_corrections')
            .select()
            .order('created_at')
            .order('id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('voucher_claims')
            .select()
            .order('claimed_at')
            .order('voucher_id')
            .order('user_id')
            .range(a, b),
      ),
      semua(
        (a, b) => _c
            .from('vouchers')
            .select()
            .order('created_at', ascending: false)
            .order('id')
            .range(a, b),
      ),
    ]);
    final now = wibDariIsoServer(r[0] as String);
    final users = [for (final p in daftarBaris(r[9])) profileDariBaris(p)];
    final penaltiMitra = [
      for (final p in daftarBaris(r[6])) PartnerPenalty.fromJson(p),
    ];
    final penalti = <String, int>{};
    for (final p in penaltiMitra) {
      penalti[p.partnerId] = (penalti[p.partnerId] ?? 0) + 1;
    }
    final peringatan = [
      for (final w in daftarBaris(r[7])) RenterWarning.fromJson(w),
    ];
    final threads = [for (final t in daftarBaris(r[8])) supportDariBaris(t)]
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
    return AdminSnapshot(
      now: now,
      bookings: [for (final b in daftarBaris(r[1])) bookingViewDariBaris(b)],
      venues: [for (final v in daftarBaris(r[2])) venueDariBaris(v)],
      payoutsList: [for (final p in daftarBaris(r[3])) Payout.fromJson(p)],
      settings: paymentSettingsDariBaris(baris(r[4])),
      logs: [for (final l in daftarBaris(r[5])) AdminLog.fromJson(l)],
      penaltyCounts: penalti,
      threads: threads,
      renterWarnings: peringatan,
      partnerPenalties: penaltiMitra,
      partners: {
        for (final u in users)
          if (u.role == UserRole.partner) u.id: u,
      },
      users: users,
      qrisVersions: [
        for (final q in daftarBaris(r[10])) QrisVersion.fromJson(q),
      ],
      corrections: [
        for (final c in daftarBaris(r[11])) RecipientCorrection.fromJson(c),
      ],
      vouchers: [for (final v in daftarBaris(r[13])) Voucher.fromJson(v)],
      voucherClaims: [
        for (final c in daftarBaris(r[12]))
          (
            voucherId: c['voucher_id'] as String,
            userId: c['user_id'] as String,
            claimedAt: DateTime.parse(c['claimed_at'] as String),
          ),
      ],
    );
  });

  @override
  Future<void> verifyPayment(
    String paymentId, {
    required bool accept,
    String? rejectReason,
    int? amount,
  }) => guard(
    () => _c.rpc(
      'verify_payment',
      params: {
        'p_payment_id': paymentId,
        'p_accept': accept,
        'p_reject_reason': rejectReason,
        'p_amount': amount,
      },
    ),
  );

  @override
  Future<void> issueTopupQris(String bookingId) => guard(
    () => _c.rpc('issue_topup_qris', params: {'p_booking_id': bookingId}),
  );

  @override
  Future<void> correctPaymentAmount(
    String paymentId,
    int amount, {
    String? note,
  }) => guard(
    () => _c.rpc(
      'correct_payment_amount',
      params: {'p_payment_id': paymentId, 'p_amount': amount, 'p_note': note},
    ),
  );

  @override
  Future<void> moveBookingQris(String bookingId, String reason) => guard(
    () => _c.rpc(
      'move_booking_qris',
      params: {'p_booking_id': bookingId, 'p_reason': reason},
    ),
  );

  @override
  Future<void> moveDamagesQris(String disputeId, String reason) => guard(
    () => _c.rpc(
      'move_damages_qris',
      params: {'p_dispute_id': disputeId, 'p_reason': reason},
    ),
  );

  @override
  Future<int> moveQrisBulk(String versionId, String reason) => guard(() async {
    final n = await _c.rpc(
      'move_qris_bulk',
      params: {'p_version_id': versionId, 'p_reason': reason},
    );
    return (n as num).toInt();
  });

  @override
  Future<({int cancelled, int skipped})> cancelBookingsByQris(
    String versionId,
    String reason,
  ) => guard(() async {
    final r = await _c.rpc(
      'cancel_bookings_by_qris',
      params: {'p_version_id': versionId, 'p_reason': reason},
    );
    final m = r as Map<String, dynamic>;
    return (
      cancelled: (m['cancelled'] as num).toInt(),
      skipped: (m['skipped'] as num).toInt(),
    );
  });

  @override
  Future<void> correctRecipient({
    required RecipientKind kind,
    required String itemId,
    required String? threadId,
    required BankAccount account,
    required String reason,
  }) => guard(
    () => _c.rpc(
      'admin_correct_recipient',
      params: {
        'p_kind': kind.name,
        'p_item_id': itemId,
        'p_thread_id': threadId,
        'p_bank': account.bank,
        'p_account_number': account.accountNumber,
        'p_account_name': account.accountName,
        'p_reason': reason,
      },
    ),
  );

  @override
  Future<void> completeRefund(
    String cancellationId, {
    required String reference,
    required BankAccount sentFrom,
  }) => guard(
    () => _c.rpc(
      'complete_refund',
      params: {
        'p_cancellation_id': cancellationId,
        'p_reference': reference,
        'p_sent_from_bank': sentFrom.bank,
        'p_sent_from_account_name': sentFrom.accountName,
      },
    ),
  );

  @override
  Future<void> markPayoutsPaid(
    List<String> payoutIds, {
    required String reference,
    required BankAccount sentFrom,
  }) => guard(
    () => _c.rpc(
      'mark_payouts_paid',
      params: {
        'p_payout_ids': payoutIds,
        'p_reference': reference,
        'p_sent_from_bank': sentFrom.bank,
        'p_sent_from_account_name': sentFrom.accountName,
      },
    ),
  );

  @override
  Future<void> verifyVenue(
    String venueId, {
    required bool approve,
    String? note,
  }) => guard(
    () => _c.rpc(
      'verify_venue',
      params: {'p_venue_id': venueId, 'p_approve': approve, 'p_note': note},
    ),
  );

  @override
  Future<void> resolveDispute(
    String disputeId,
    DisputeOutcome outcome, {
    int? partialRefund,
    String? note,
    int? damages,
  }) => guard(
    () => _c.rpc(
      'resolve_dispute',
      params: {
        'p_dispute_id': disputeId,
        'p_outcome': snake(outcome),
        'p_partial_refund': partialRefund,
        'p_note': note,
        'p_damages': damages,
      },
    ),
  );

  @override
  Future<void> verifyDamages(
    String paymentId,
    bool accept, {
    String? rejectReason,
    int? amount,
  }) => guard(
    () => _c.rpc(
      'verify_damages_payment',
      params: {
        'p_payment_id': paymentId,
        'p_accept': accept,
        'p_reject_reason': rejectReason,
        'p_amount': amount,
      },
    ),
  );

  @override
  Future<void> forwardDamages(String disputeId, String reference) => guard(
    () => _c.rpc(
      'forward_damages',
      params: {'p_dispute_id': disputeId, 'p_reference': reference},
    ),
  );

  @override
  Future<void> waiveDamages(String disputeId, String reason) => guard(
    () => _c.rpc(
      'waive_damages',
      params: {'p_dispute_id': disputeId, 'p_reason': reason},
    ),
  );

  @override
  Future<void> forceMajeure(String bookingId, String reason) => guard(
    () => _c.rpc(
      'cancel_booking',
      params: {
        'p_booking_id': bookingId,
        'p_reason': reason,
        'p_force_majeure': true,
      },
    ),
  );

  @override
  Future<void> forceMajeureBulk(List<String> bookingIds, String reason) =>
      guard(
        () => _c.rpc(
          'force_majeure_bulk',
          params: {'p_booking_ids': bookingIds, 'p_reason': reason},
        ),
      );

  @override
  Future<void> suspendVenue(String venueId, String reason) => guard(
    () => _c.rpc(
      'archive_venue',
      params: {'p_venue_id': venueId, 'p_reason': reason},
    ),
  );

  @override
  Future<void> reopenVenue(String venueId) =>
      guard(() => _c.rpc('reopen_venue', params: {'p_venue_id': venueId}));

  @override
  Future<void> hideReview(
    String bookingId, {
    required bool hidden,
    String? reason,
  }) => guard(
    () => _c.rpc(
      'hide_rating',
      params: {
        'p_booking_id': bookingId,
        'p_hidden': hidden,
        'p_reason': reason,
      },
    ),
  );

  @override
  Future<void> setUserSuspended(
    String userId, {
    required bool suspend,
    String? reason,
  }) => guard(
    () => _c.rpc(
      'set_user_suspended',
      params: {'p_user_id': userId, 'p_suspend': suspend, 'p_reason': reason},
    ),
  );

  @override
  Future<void> cancelBooking(String bookingId, String reason) => guard(
    () => _c.rpc(
      'cancel_booking',
      params: {'p_booking_id': bookingId, 'p_reason': reason},
    ),
  );

  @override
  Future<void> setQris(String emv) =>
      guard(() => _c.rpc('set_qris', params: {'p_emv': emv}));

  @override
  Future<void> clearQris() => guard(() => _c.rpc('clear_qris'));

  @override
  Future<void> setDisbursementAccount(BankAccount a) => guard(
    () => _c.rpc(
      'set_disbursement_account',
      params: {
        'p_bank': a.bank,
        'p_account_number': a.accountNumber ?? '',
        'p_account_name': a.accountName,
      },
    ),
  );

  @override
  Future<void> saveVoucher(Voucher v) => guard(
    () => _c.rpc(
      'save_voucher',
      params: {
        'p_id': v.id.isEmpty ? null : v.id,
        'p_code': v.code,
        'p_name': v.name,
        'p_kind': v.kind.name,
        'p_value': v.value,
        'p_max_discount': v.maxDiscount,
        'p_new_users_only': v.newUsersOnly,
        'p_starts_at': waktuKeServer(v.startsAt),
        'p_ends_at': waktuKeServer(v.endsAt),
        'p_use_within_days': v.useWithinDays,
        'p_min_spend': v.minSpend,
        'p_quota': v.quota,
      },
    ),
  );

  @override
  Future<void> setVoucherActive(String id, bool active) => guard(
    () =>
        _c.rpc('set_voucher_active', params: {'p_id': id, 'p_active': active}),
  );

  @override
  Future<void> deleteVoucher(String id) =>
      guard(() => _c.rpc('delete_voucher', params: {'p_id': id}));

  @override
  Future<void> sendSupportMessage(String threadId, String body) => guard(
    () => _c.rpc(
      'send_support_message',
      params: {'p_thread_id': threadId, 'p_body': body},
    ),
  );

  @override
  Future<void> markThreadRead(String threadId) => guard(
    () => _c.rpc('mark_support_read', params: {'p_thread_id': threadId}),
  );
}

/// `server_now()` → jam dinding WIB.
DateTime wibDariIsoServer(String iso) => wibDariIso(iso);

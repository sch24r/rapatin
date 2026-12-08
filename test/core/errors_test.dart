import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/errors.dart';

void main() {
  test('kode SQL persis dipetakan ke pesan Indonesia', () {
    final e = mapBackendError(message: 'slot_taken') as RuleViolation;
    expect(e.code, 'slot_taken');
    expect(e.message, contains('Slot'));
  });

  test('kode di dalam teks galat Postgres tetap ditemukan', () {
    final e = mapBackendError(message: 'ERROR: response_expired (P0001)');
    expect((e as RuleViolation).code, 'response_expired');
  });

  test('kode yang hanya potongan kata lain tidak dicocokkan', () {
    final e = mapBackendError(message: 'not_found_anywhere_else');
    expect(e, isA<RuleViolation>().having((r) => r.code, 'code', 'unknown'));
  });

  test('SQLSTATE FK/unik/izin/sesi dipetakan', () {
    expect(
      (mapBackendError(sqlState: '23503') as RuleViolation).code,
      'in_use',
    );
    expect(
      (mapBackendError(sqlState: '23505') as RuleViolation).code,
      'duplicate',
    );
    expect(
      (mapBackendError(sqlState: '42501') as RuleViolation).code,
      'forbidden',
    );
    expect(
      (mapBackendError(sqlState: 'PGRST301') as RuleViolation).code,
      'session_expired',
    );
  });

  test('timeout menjadi ConnectionFailure; errorMessage ramah', () {
    final e = mapBackendError(cause: TimeoutException('x'));
    expect(e, isA<ConnectionFailure>());
    expect(errorMessage(e), contains('koneksi'));
    expect(errorMessage(StateError('x')), 'Terjadi kesalahan. Coba lagi.');
  });

  test('semua kode SQL punya pesan', () {
    const sql = [
      'already_checked_in',
      'already_processed',
      'booking_not_found',
      'capacity',
      'description_required',
      'dispute_exists',
      'dispute_window',
      'duplicate_proof',
      'evidence_required',
      'forbidden',
      'invalid_amount',
      'invalid_outcome',
      'invalid_range',
      'invalid_status',
      'no_business_hours',
      'not_found',
      'nothing_to_pay',
      'outside_hours',
      'payment_expired',
      'payment_not_found',
      'proof_required',
      'qris_length',
      'qris_truncated',
      'qris_unavailable',
      'reason_required',
      'reference_required',
      'refund_account_required',
      'reschedule_closed',
      'reschedule_limit',
      'reschedule_pending',
      'response_expired',
      'role_immutable',
      'room_unavailable',
      'rules_not_accepted',
      'sender_bank_required',
      'sender_name_required',
      'slot_has_booking',
      'slot_taken',
      'too_early',
      'too_late',
      'unique_code_exhausted',
      'venue_not_found',
    ];
    for (final c in sql) {
      expect(ruleMessages.containsKey(c), isTrue, reason: c);
    }
  });
}

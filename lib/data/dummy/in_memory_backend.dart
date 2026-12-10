import '../../core/photo_store.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../core/errors.dart';
import '../../core/format.dart' show maskNama;
import '../../core/policy/booking_policy.dart';
import '../../core/policy/booking_rules.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../repositories/repositories.dart' show SupportMessage, SupportThread;
import 'ids.dart';

/// "Database" in-memory yang dipakai penyewa, mitra, dan admin sekaligus.
/// Setiap metode publik meniru satu RPC SQL (nama & aturan sama) dan [tick]
/// meniru job `pg_cron`. Dengan begini booking penyewa langsung terlihat di
/// mitra dan admin selama demo, dan aturan bisa diuji tanpa Supabase.
class InMemoryBackend {
  InMemoryBackend({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  DateTime now() => _clock();

  /// Dipakai panel dev (`DEMO_MODE`) untuk memajukan jam.
  Duration _skew = Duration.zero;
  DateTime get clockNow => _clock().add(_skew);
  void advance(Duration d) {
    _skew += d;
    tick();
    notify();
  }

  // ----- Tabel -----
  final profiles = <String, Profile>{};
  final passwords = <String, String>{}; // email -> password
  final organizations = <String, Organization>{};
  final venues = <String, Venue>{};
  final contacts = <String, VenueContact>{};
  final blocks = <String, SlotBlock>{};
  final bookings = <String, Booking>{};
  final payments = <String, Payment>{};
  final cancellations = <String, Cancellation>{};
  final payouts = <String, Payout>{};
  final disputes = <String, Dispute>{};
  final reschedules = <String, RescheduleRequest>{};
  final penalties = <String, PartnerPenalty>{};
  final notifications = <String, AppNotification>{};
  final favorites = <String, Set<String>>{}; // userId → venueId
  final adminLogs = <String, AdminLog>{};
  final ratings = <String, Rating>{}; // bookingId -> ulasan
  final supportThreads = <String, SupportThread>{};
  PaymentSettings settings = const PaymentSettings();

  final _sent = <String>{};
  int _seq = 1000;

  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  void notify() => _changes.add(null);

  String _id(String kind) => Ids.of(kind, ++_seq);

  // ----- Pembacaan -----

  Room roomOf(String roomId) {
    for (final v in venues.values) {
      for (final r in v.rooms) {
        if (r.id == roomId) return r;
      }
    }
    throw const RuleViolation('room_not_found', 'Ruang tidak ditemukan.');
  }

  Venue venueOf(String id) =>
      venues[id] ??
      (throw const RuleViolation('venue_not_found', 'Tempat tidak ditemukan.'));

  Booking booking(String id) =>
      bookings[id] ??
      (throw const RuleViolation(
        'booking_not_found',
        'Booking tidak ditemukan.',
      ));

  BookingView view(Booking b, {required UserRole as_}) {
    final venue = venueOf(b.venueId);
    final room = venue.rooms.firstWhere((r) => r.id == b.roomId);
    final org = organizations[b.organizationId];
    final paid = switch (b.status) {
      BookingStatus.paid ||
      BookingStatus.completed ||
      BookingStatus.noShow => true,
      BookingStatus.cancelled => b.paidAt != null,
      _ => false,
    };
    // Kontak kafe hanya untuk penyewa setelah lunas (RLS `venue_contacts`).
    final showContact = as_ != UserRole.renter || paid;
    return BookingView(
      booking: b,
      venue: venue,
      room: room,
      renterName: profiles[b.renterId]?.name ?? '-',
      organizationName: org?.name ?? '-',
      payments: payments.values.where((p) => p.bookingId == b.id).toList()
        ..sort((a, c) => a.uploadedAt.compareTo(c.uploadedAt)),
      cancellation: cancellations.values
          .where((c) => c.bookingId == b.id)
          .firstOrNull,
      payout: payouts.values.where((p) => p.bookingId == b.id).firstOrNull,
      disputes: disputes.values.where((d) => d.bookingId == b.id).toList(),
      reschedule: reschedules.values
          .where((r) => r.bookingId == b.id)
          .lastOrNull,
      contact: showContact ? contacts[b.venueId] : null,
      rating: ratings[b.id],
    );
  }

  // ----- Util internal -----

  void _notify(
    NotificationType type,
    String to,
    String title,
    String body, {
    String? bookingId,
  }) {
    final id = _id('notification');
    notifications[id] = AppNotification(
      id: id,
      recipientId: to,
      type: type,
      title: title,
      body: body,
      createdAt: clockNow,
      bookingId: bookingId,
    );
  }

  void _once(
    String key,
    NotificationType type,
    String to,
    String title,
    String body, {
    String? bookingId,
  }) {
    if (_sent.add('$key:$to')) {
      _notify(type, to, title, body, bookingId: bookingId);
    }
  }

  void _log(
    String adminId,
    String action,
    String table,
    String rowId, [
    String? note,
  ]) {
    final id = _id('log');
    adminLogs[id] = AdminLog(
      id: id,
      adminId: adminId,
      action: action,
      tableName: table,
      rowId: rowId,
      createdAt: clockNow,
      note: note,
    );
  }

  Never _fail(String code, String message) =>
      throw RuleViolation(code, message);

  void _requireRole(String userId, UserRole role) {
    if (profiles[userId]?.role != role) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
  }

  String _partnerOf(Booking b) => venueOf(b.venueId).partnerId;

  bool _slotTaken(
    String roomId,
    DateTime s,
    DateTime e, {
    String? exceptBookingId,
  }) {
    for (final b in bookings.values) {
      if (b.roomId != roomId || b.id == exceptBookingId) continue;
      if (!b.status.holdsSlot) continue;
      if (BookingRules.slotsConflict(s, e, b.startsAt, b.endsAt)) return true;
    }
    for (final bl in blocks.values) {
      if (bl.roomId != roomId) continue;
      if (_blockOverlaps(bl, s, e)) return true;
    }
    return false;
  }

  bool _blockOverlaps(SlotBlock bl, DateTime s, DateTime e) {
    if (!bl.weeklyRepeat) {
      return s.isBefore(bl.endsAt) && bl.startsAt.isBefore(e);
    }
    // mingguan: bandingkan pada hari-dalam-minggu yang sama
    if (s.weekday != bl.startsAt.weekday) return false;
    final bs = bl.startsAt.hour * 60 + bl.startsAt.minute;
    final be = bl.endsAt.hour * 60 + bl.endsAt.minute;
    final ss = s.hour * 60 + s.minute;
    final se = e.hour * 60 + e.minute;
    return ss < be && bs < se;
  }

  bool _withinHours(Venue v, DateTime s, DateTime e) {
    if (!v.hours.isOpenDay(s)) return false;
    final sm = s.hour * 60 + s.minute;
    final em = e.hour * 60 + e.minute;
    final sameDay = s.year == e.year && s.month == e.month && s.day == e.day;
    return sameDay && sm >= v.openMinute && em <= v.closeMinute;
  }

  // ===== RPC: booking =====

  Booking createBooking({
    required String renterId,
    required String organizationId,
    required String roomId,
    required DateTime startsAt,
    required DateTime endsAt,
    required int guestCount,
    required String eventName,
    String? notes,
    String? promoId,
    required bool acceptedVenueRules,
  }) {
    _requireRole(renterId, UserRole.renter);
    if (!settings.hasQris) {
      _fail('qris_unavailable', 'QRIS belum tersedia. Coba lagi nanti.');
    }
    if (!acceptedVenueRules) {
      _fail('rules_not_accepted', 'Setujui aturan kafe terlebih dahulu.');
    }
    final room = roomOf(roomId);
    final venue = venueOf(room.venueId);
    if (!room.isActive || venue.verification != VerificationStatus.verified) {
      _fail('room_unavailable', 'Ruang ini sedang tidak tersedia.');
    }
    final now = clockNow;
    final err = BookingRules.validateRange(
      now: now,
      startsAt: startsAt,
      endsAt: endsAt,
      maxDurationHours: room.maxDurationHours,
    );
    if (err != null) _fail('invalid_range', err);
    if (!_withinHours(venue, startsAt, endsAt)) {
      _fail('outside_hours', 'Di luar jam buka kafe.');
    }
    if (guestCount < room.capacityMin || guestCount > room.capacityMax) {
      _fail('capacity', 'Jumlah orang harus ${room.capacityLabel}.');
    }
    if (_slotTaken(roomId, startsAt, endsAt)) {
      _fail('slot_taken', 'Slot ini sudah dipesan. Pilih jam lain.');
    }
    final hours = endsAt.difference(startsAt).inMinutes / 60;
    final roomFee = (room.hourlyRate * hours).round();
    final minOrder = room.minOrderPerPerson * guestCount;
    var discount = 0;
    String? appliedPromo;
    for (final p in venue.promos) {
      if (promoId != null && p.id != promoId) continue;
      if (p.appliesTo(
        roomId: roomId,
        startsAt: startsAt,
        endsAt: endsAt,
        guests: guestCount,
      )) {
        discount = (roomFee * p.percent / 100).round();
        appliedPromo = p.id;
        break;
      }
    }
    if (roomFee + minOrder - discount < BookingPolicy.partnerFee) {
      _fail('below_minimum', 'Total sewa di bawah Rp20.000.');
    }
    final id = _id('booking');
    final price = PriceBreakdown(
      roomFee: roomFee,
      minOrderTotal: minOrder,
      discount: discount,
      uniqueCode: 0,
    );
    final b = Booking(
      id: id,
      code: _newCode(),
      renterId: renterId,
      organizationId: organizationId,
      roomId: roomId,
      venueId: venue.id,
      eventName: eventName,
      notes: notes,
      promoId: appliedPromo,
      startsAt: startsAt,
      endsAt: endsAt,
      guestCount: guestCount,
      roomFee: roomFee,
      minOrderTotal: minOrder,
      discount: discount,
      uniqueCode: 0,
      totalAmount: price.total,
      createdAt: now,
      responseDeadline: BookingRules.responseDeadline(now, venue.hours),
    );
    bookings[id] = b;
    _notify(
      NotificationType.bookingRequested,
      venue.partnerId,
      'Booking baru ${b.code}',
      '$eventName · ${b.guestCount} orang. Balas sebelum batas respons.',
      bookingId: id,
    );
    notify();
    return b;
  }

  String _newCode() {
    var n = bookings.length + 427;
    while (bookings.values.any(
      (b) => b.code == 'RPT-${n.toString().padLeft(4, '0')}',
    )) {
      n++;
    }
    return 'RPT-${n.toString().padLeft(4, '0')}';
  }

  Booking respondBooking({
    required String partnerId,
    required String bookingId,
    required bool accept,
    RejectReason? reason,
  }) {
    _requireRole(partnerId, UserRole.partner);
    final b = booking(bookingId);
    if (_partnerOf(b) != partnerId) {
      _fail('forbidden', 'Bukan booking tempatmu.');
    }
    if (b.status != BookingStatus.pendingConfirmation) {
      _fail('invalid_status', 'Booking ini sudah diproses.');
    }
    final now = clockNow;
    if (now.isAfter(b.responseDeadline)) {
      _fail('response_expired', 'Batas respons sudah lewat.');
    }
    if (!accept) {
      if (reason == null) _fail('reason_required', 'Pilih alasan penolakan.');
      final r = b.copyWith(
        status: BookingStatus.rejected,
        rejectReason: reason,
      );
      bookings[b.id] = r;
      _notify(
        NotificationType.bookingRejected,
        b.renterId,
        'Booking ${b.code} ditolak',
        'Alasan: ${reason.label}. Kamu bisa memilih jadwal atau tempat lain.',
        bookingId: b.id,
      );
      notify();
      return r;
    }
    if (_slotTaken(b.roomId, b.startsAt, b.endsAt, exceptBookingId: b.id)) {
      _fail('slot_taken', 'Slot ini sudah terisi booking lain.');
    }
    final base = b.price.gross + b.serviceFee;
    final taken = bookings.values
        .where(
          (o) =>
              o.id != b.id &&
              (o.status == BookingStatus.awaitingPayment ||
                  o.status == BookingStatus.awaitingVerification) &&
              o.price.gross + o.serviceFee == base,
        )
        .map((o) => o.uniqueCode)
        .toSet();
    final code = BookingRules.pickUniqueCode(taken, b.code.hashCode.abs());
    final price = PriceBreakdown(
      roomFee: b.roomFee,
      minOrderTotal: b.minOrderTotal,
      discount: b.discount,
      uniqueCode: code,
    );
    final deadline = BookingRules.paymentDeadline(
      acceptedAt: now,
      createdAt: b.createdAt,
      startsAt: b.startsAt,
    );
    final r = b.copyWith(
      status: BookingStatus.awaitingPayment,
      acceptedAt: now,
      uniqueCode: code,
      totalAmount: price.total,
      paymentDeadline: deadline,
    );
    bookings[b.id] = r;
    _notify(
      NotificationType.bookingAccepted,
      b.renterId,
      'Booking ${b.code} diterima',
      'Bayar sebelum batas waktu agar slot tidak dilepas.',
      bookingId: b.id,
    );
    notify();
    return r;
  }

  Payment submitPaymentProof({
    required String renterId,
    required String bookingId,
    required Uint8List bytes,
    required int transferredAmount,
    required String senderBank,
    required String senderAccountName,
  }) {
    final b = booking(bookingId);
    if (b.renterId != renterId) _fail('forbidden', 'Bukan bookingmu.');
    if (b.status != BookingStatus.awaitingPayment) {
      _fail('invalid_status', 'Booking ini tidak sedang menunggu pembayaran.');
    }
    final now = clockNow;
    final deadline = b.paymentDeadline;
    if (deadline != null && now.isAfter(deadline)) {
      _fail('payment_expired', 'Batas waktu pembayaran sudah lewat.');
    }
    if (senderAccountName.trim().length < 3) {
      _fail('sender_name_required', 'Isi nama pemilik rekening pengirim.');
    }
    if (senderBank.trim().isEmpty) {
      _fail('sender_bank_required', 'Pilih bank atau e-wallet pengirim.');
    }
    if (bytes.isEmpty) _fail('proof_required', 'Unggah bukti transfer.');
    final hash = sha256.convert(bytes).toString();
    final dup = payments.values.any(
      (p) => p.proofHash == hash && p.status != PaymentStatus.rejected,
    );
    if (dup) {
      _fail(
        'duplicate_proof',
        'Bukti ini sudah dipakai untuk pembayaran lain.',
      );
    }
    final id = _id('payment');
    final path = 'payment-proofs/$renterId/${b.id}-$id.jpg';
    photoStore.putAt(path, bytes);
    final p = Payment(
      id: id,
      bookingId: b.id,
      proofPath: path,
      proofHash: hash,
      transferredAmount: transferredAmount,
      senderBank: senderBank,
      senderAccountName: senderAccountName.trim(),
      uploadedAt: now,
    );
    payments[id] = p;
    final remaining = deadline?.difference(now).inSeconds;
    bookings[b.id] = b.copyWith(
      status: BookingStatus.awaitingVerification,
      paymentPausedRemainingSeconds: remaining,
    );
    _notify(
      NotificationType.proofReceived,
      b.renterId,
      'Bukti bayar ${b.code} diterima',
      'Admin memeriksa dalam ${BookingPolicy.adminVerifyTargetMinutes} menit '
          '(jam kerja ${BookingPolicy.adminHoursLabel}).',
      bookingId: b.id,
    );
    notify();
    return p;
  }

  Booking verifyPayment({
    required String adminId,
    required String paymentId,
    required bool accept,
    String? rejectReason,
  }) {
    _requireRole(adminId, UserRole.admin);
    final p =
        payments[paymentId] ??
        (throw const RuleViolation(
          'payment_not_found',
          'Pembayaran tidak ditemukan.',
        ));
    final b = booking(p.bookingId);
    if (p.status != PaymentStatus.pending ||
        b.status != BookingStatus.awaitingVerification) {
      _fail('already_processed', 'Pembayaran ini sudah diproses.');
    }
    final now = clockNow;
    if (!accept) {
      if ((rejectReason ?? '').trim().isEmpty) {
        _fail('reason_required', 'Tulis alasan penolakan.');
      }
      payments[p.id] = p.copyWith(
        status: PaymentStatus.rejected,
        rejectReason: rejectReason,
        adminId: adminId,
        verifiedAt: now,
      );
      final rejected = payments.values
          .where(
            (x) => x.bookingId == b.id && x.status == PaymentStatus.rejected,
          )
          .length;
      _log(adminId, 'reject_payment', 'payments', p.id, rejectReason);
      if (rejected > BookingPolicy.maxReuploads) {
        bookings[b.id] = b.copyWith(
          status: BookingStatus.expired,
          reuploadCount: rejected,
        );
        _notify(
          NotificationType.paymentExpired,
          b.renterId,
          'Booking ${b.code} dibatalkan',
          'Bukti ditolak ${rejected}x. Buat booking baru jika masih ingin memesan.',
          bookingId: b.id,
        );
        _notify(
          NotificationType.paymentExpired,
          _partnerOf(b),
          'Booking ${b.code} kedaluwarsa',
          'Penyewa tidak berhasil membayar. Slot dibuka kembali.',
          bookingId: b.id,
        );
      } else {
        final re = BookingRules.reuploadDeadline(now);
        bookings[b.id] = b.copyWith(
          status: BookingStatus.awaitingPayment,
          reuploadCount: rejected,
          reuploadDeadline: re,
          paymentDeadline: re,
          paymentPausedRemainingSeconds: null,
        );
        _notify(
          NotificationType.proofRejected,
          b.renterId,
          'Bukti bayar ${b.code} ditolak',
          '$rejectReason. Unggah ulang sebelum ${BookingPolicy.reuploadWindowMinutes} menit '
              '(sisa ${BookingPolicy.maxReuploads - rejected + 1}x).',
          bookingId: b.id,
        );
      }
      notify();
      return bookings[b.id]!;
    }
    payments[p.id] = p.copyWith(
      status: PaymentStatus.valid,
      adminId: adminId,
      verifiedAt: now,
    );
    final paid = b.copyWith(
      status: BookingStatus.paid,
      paidAt: now,
      cancelDeadline: BookingRules.cancelDeadline(b.startsAt),
      paymentPausedRemainingSeconds: null,
    );
    bookings[b.id] = paid;
    _createPayout(paid);
    _log(adminId, 'accept_payment', 'payments', p.id);
    _notify(
      NotificationType.bookingPaid,
      b.renterId,
      'Booking ${b.code} lunas',
      'Tunjukkan kode booking ke kasir. Kontak kafe kini terbuka.',
      bookingId: b.id,
    );
    _notify(
      NotificationType.bookingPaid,
      _partnerOf(b),
      'Booking ${b.code} lunas',
      '${b.eventName} · siapkan ruangan. Pengingat dikirim 2 jam sebelum acara.',
      bookingId: b.id,
    );
    notify();
    return paid;
  }

  void _createPayout(Booking b) {
    final partner = profiles[_partnerOf(b)];
    final acc = partner?.payoutAccount;
    final id = _id('payout');
    payouts[id] = Payout(
      id: id,
      bookingId: b.id,
      partnerId: _partnerOf(b),
      gross: b.price.gross,
      partnerFee: BookingPolicy.partnerFee,
      net: b.price.net,
      readyAt: BookingRules.payoutReadyAt(b.endsAt),
      recipientBank: acc?.bank ?? '',
      recipientAccountNumber: acc?.accountNumber ?? '',
      recipientAccountName: acc?.accountName ?? '',
    );
  }

  /// Pencairan yang belum dibayar memakai rekening terbaru mitra.
  void setPayoutRecipients(String partnerId, BankAccount a) {
    for (final p in payouts.values.toList()) {
      if (p.partnerId == partnerId &&
          (p.status == PayoutStatus.held || p.status == PayoutStatus.ready)) {
        payouts[p.id] = p.copyWith(
          recipientBank: a.bank,
          recipientAccountNumber: a.accountNumber ?? '',
          recipientAccountName: a.accountName,
        );
      }
    }
    notify();
  }

  Booking cancelBooking({
    required String actorId,
    required String bookingId,
    String? reason,
    BankAccount? refundAccount,
    bool forceMajeure = false,
  }) {
    final actor =
        profiles[actorId] ??
        (throw const RuleViolation('forbidden', 'Akun tidak ditemukan.'));
    final b = booking(bookingId);
    if (b.status.isTerminal) {
      _fail('invalid_status', 'Booking ini sudah selesai diproses.');
    }
    final by = switch (actor.role) {
      UserRole.renter => CancelledBy.renter,
      UserRole.partner => CancelledBy.partner,
      UserRole.admin => CancelledBy.admin,
    };
    if (by == CancelledBy.renter && b.renterId != actorId) {
      _fail('forbidden', 'Bukan bookingmu.');
    }
    if (by == CancelledBy.partner && _partnerOf(b) != actorId) {
      _fail('forbidden', 'Bukan booking tempatmu.');
    }
    if (forceMajeure && by != CancelledBy.admin) {
      _fail('forbidden', 'Hanya admin.');
    }
    if (by != CancelledBy.renter && (reason ?? '').trim().isEmpty) {
      _fail('reason_required', 'Tulis alasan pembatalan.');
    }
    final now = clockNow;
    final wasPaid = b.status == BookingStatus.paid;
    RefundDecision decision;
    if (by == CancelledBy.renter) {
      decision = BookingRules.renterCancel(
        status: b.status,
        price: b.price,
        now: now,
        startsAt: b.startsAt,
      );
      if (decision.refunds &&
          (refundAccount == null ||
              refundAccount.bank.isEmpty ||
              (refundAccount.accountNumber ?? '').length < 8 ||
              refundAccount.accountName.trim().length < 3)) {
        _fail(
          'refund_account_required',
          'Lengkapi bank, nomor, dan nama pemilik rekening refund.',
        );
      }
    } else {
      decision = BookingRules.fullRefund(status: b.status, price: b.price);
    }
    // Bukti yang belum diverifikasi tidak boleh tertinggal di antrian admin.
    for (final p in payments.values.toList()) {
      if (p.bookingId == b.id && p.status == PaymentStatus.pending) {
        payments[p.id] = p.copyWith(
          status: PaymentStatus.rejected,
          rejectReason: 'Booking dibatalkan',
          verifiedAt: now,
        );
      }
    }
    bookings[b.id] = b.copyWith(
      status: BookingStatus.cancelled,
      cancelledBy: by,
      cancelReason: reason,
      cancelledAt: now,
    );
    // Paid tapi batal lewat batas: dana hangus → payout tetap berjalan.
    if (wasPaid) {
      final payout = payouts.values
          .where((p) => p.bookingId == b.id)
          .firstOrNull;
      if (decision.refunds && payout != null) {
        payouts[payout.id] = payout.copyWith(status: PayoutStatus.cancelled);
      }
      final cid = _id('cancellation');
      cancellations[cid] = Cancellation(
        id: cid,
        bookingId: b.id,
        cancelledBy: by,
        refundAmount: decision.amount,
        requestedAt: now,
        reason: reason,
        status: decision.refunds ? RefundStatus.processing : RefundStatus.done,
        refundBank: refundAccount?.bank,
        refundAccountNumber: refundAccount?.accountNumber,
        refundAccountName: refundAccount?.accountName,
        forceMajeure: forceMajeure,
        completedAt: decision.refunds ? null : now,
      );
      if (by == CancelledBy.partner) {
        _penalize(_partnerOf(b), b.id, PenaltyReason.partnerCancel);
      }
    }
    final partnerId = _partnerOf(b);
    if (by == CancelledBy.renter) {
      _notify(
        NotificationType.bookingCancelledByRenter,
        partnerId,
        'Booking ${b.code} dibatalkan penyewa',
        'Slot dibuka kembali.',
        bookingId: b.id,
      );
      if (decision.refunds) {
        _notify(
          NotificationType.refundProcessing,
          b.renterId,
          'Refund ${b.code} diproses',
          'Admin mentransfer paling lambat ${BookingPolicy.refundSlaHours ~/ 24} hari.',
          bookingId: b.id,
        );
      }
    } else {
      final type = forceMajeure
          ? NotificationType.bookingCancelledForceMajeure
          : NotificationType.bookingCancelledByPartner;
      _notify(
        type,
        b.renterId,
        'Booking ${b.code} dibatalkan',
        wasPaid
            ? 'Kamu menerima refund 100%. Isi rekening tujuan refund di detail booking.'
            : 'Alasan: $reason',
        bookingId: b.id,
      );
      if (by == CancelledBy.admin) {
        _notify(
          type,
          partnerId,
          'Booking ${b.code} dibatalkan admin',
          reason ?? '',
          bookingId: b.id,
        );
        _log(
          actorId,
          forceMajeure ? 'force_majeure' : 'cancel_booking',
          'bookings',
          b.id,
          reason,
        );
      }
    }
    notify();
    return bookings[b.id]!;
  }

  /// Penyewa mengisi rekening refund setelah mitra/admin membatalkan.
  Cancellation submitRefundAccount({
    required String renterId,
    required String bookingId,
    required BankAccount account,
  }) {
    final b = booking(bookingId);
    if (b.renterId != renterId) _fail('forbidden', 'Bukan bookingmu.');
    final c = cancellations.values.firstWhere(
      (x) => x.bookingId == bookingId,
      orElse: () => _fail('not_found', 'Tidak ada pembatalan.'),
    );
    if (c.status == RefundStatus.done) {
      _fail('invalid_status', 'Refund sudah selesai.');
    }
    final u = c.copyWith(
      refundBank: account.bank,
      refundAccountNumber: account.accountNumber,
      refundAccountName: account.accountName,
    );
    cancellations[c.id] = u;
    notify();
    return u;
  }

  Cancellation completeRefund({
    required String adminId,
    required String cancellationId,
    required String reference,
    required BankAccount sentFrom,
  }) {
    _requireRole(adminId, UserRole.admin);
    final c =
        cancellations[cancellationId] ??
        (throw const RuleViolation('not_found', 'Refund tidak ditemukan.'));
    if (c.status != RefundStatus.processing) {
      _fail('already_processed', 'Refund sudah selesai.');
    }
    if (c.refundAccountNumber == null) {
      _fail(
        'refund_account_required',
        'Penyewa belum mengisi rekening refund.',
      );
    }
    if (reference.trim().length < 4) {
      _fail('reference_required', 'Isi nomor referensi transfer.');
    }
    final u = c.copyWith(
      status: RefundStatus.done,
      transferReference: reference.trim(),
      sentFromBank: sentFrom.bank,
      sentFromAccountName: sentFrom.accountName,
      adminId: adminId,
      completedAt: clockNow,
    );
    cancellations[c.id] = u;
    final b = booking(c.bookingId);
    _log(adminId, 'complete_refund', 'cancellations', c.id, reference);
    _notify(
      NotificationType.refundDone,
      b.renterId,
      'Refund ${b.code} selesai',
      'Dana sudah ditransfer. Cek mutasi rekeningmu.',
      bookingId: b.id,
    );
    notify();
    return u;
  }

  // ===== Reschedule =====

  RescheduleRequest requestReschedule({
    required String renterId,
    required String bookingId,
    required DateTime newStartsAt,
  }) {
    final b = booking(bookingId);
    if (b.renterId != renterId) _fail('forbidden', 'Bukan bookingmu.');
    if (b.status != BookingStatus.paid) {
      _fail('invalid_status', 'Hanya booking lunas yang bisa dijadwal ulang.');
    }
    if (b.rescheduleCount >= BookingPolicy.maxReschedules) {
      _fail('reschedule_limit', 'Jadwal ulang hanya boleh 1 kali.');
    }
    if (reschedules.values.any(
      (r) => r.bookingId == b.id && r.status == RescheduleStatus.pending,
    )) {
      _fail('reschedule_pending', 'Masih ada permintaan yang menunggu.');
    }
    final now = clockNow;
    if (now.isAfter(b.cancelDeadline ?? b.startsAt)) {
      _fail('reschedule_closed', 'Batas ubah jadwal sudah lewat.');
    }
    final newEnd = newStartsAt.add(b.endsAt.difference(b.startsAt));
    final room = roomOf(b.roomId);
    final venue = venueOf(b.venueId);
    final err = BookingRules.validateRange(
      now: now,
      startsAt: newStartsAt,
      endsAt: newEnd,
      maxDurationHours: room.maxDurationHours,
    );
    if (err != null) _fail('invalid_range', err);
    if (!_withinHours(venue, newStartsAt, newEnd)) {
      _fail('outside_hours', 'Di luar jam buka kafe.');
    }
    if (_slotTaken(b.roomId, newStartsAt, newEnd, exceptBookingId: b.id)) {
      _fail('slot_taken', 'Slot tujuan sudah terisi.');
    }
    final id = _id('reschedule');
    final r = RescheduleRequest(
      id: id,
      bookingId: b.id,
      oldStartsAt: b.startsAt,
      oldEndsAt: b.endsAt,
      newStartsAt: newStartsAt,
      newEndsAt: newEnd,
      requestedAt: now,
      responseDeadline: BookingRules.responseDeadline(now, venue.hours),
    );
    reschedules[id] = r;
    _notify(
      NotificationType.rescheduleRequested,
      venue.partnerId,
      'Permintaan ubah jadwal ${b.code}',
      'Setujui atau tolak sebelum batas respons.',
      bookingId: b.id,
    );
    notify();
    return r;
  }

  RescheduleRequest respondReschedule({
    required String partnerId,
    required String requestId,
    required bool approve,
  }) {
    _requireRole(partnerId, UserRole.partner);
    final r =
        reschedules[requestId] ??
        (throw const RuleViolation('not_found', 'Permintaan tidak ditemukan.'));
    final b = booking(r.bookingId);
    if (_partnerOf(b) != partnerId) {
      _fail('forbidden', 'Bukan booking tempatmu.');
    }
    if (r.status != RescheduleStatus.pending) {
      _fail('already_processed', 'Permintaan sudah diproses.');
    }
    final now = clockNow;
    if (now.isAfter(r.responseDeadline)) {
      _fail('response_expired', 'Batas respons sudah lewat.');
    }
    if (approve &&
        _slotTaken(
          b.roomId,
          r.newStartsAt,
          r.newEndsAt,
          exceptBookingId: b.id,
        )) {
      _fail('slot_taken', 'Slot tujuan sudah terisi.');
    }
    final u = r.copyWith(
      status: approve ? RescheduleStatus.approved : RescheduleStatus.rejected,
      respondedAt: now,
    );
    reschedules[r.id] = u;
    if (approve) {
      bookings[b.id] = b.copyWith(
        startsAt: r.newStartsAt,
        endsAt: r.newEndsAt,
        rescheduleCount: b.rescheduleCount + 1,
        cancelDeadline: BookingRules.cancelDeadline(r.newStartsAt),
      );
      final p = payouts.values.where((x) => x.bookingId == b.id).firstOrNull;
      if (p != null && p.status == PayoutStatus.held) {
        payouts[p.id] = p.copyWith(
          readyAt: BookingRules.payoutReadyAt(r.newEndsAt),
        );
      }
    }
    _notify(
      approve
          ? NotificationType.rescheduleApproved
          : NotificationType.rescheduleRejected,
      b.renterId,
      approve ? 'Jadwal ${b.code} diubah' : 'Ubah jadwal ${b.code} ditolak',
      approve
          ? 'Jadwal baru berlaku. Batas pembatalan mengikuti jadwal baru.'
          : 'Jadwal lama tetap berlaku.',
      bookingId: b.id,
    );
    notify();
    return u;
  }

  // ===== Hari-H =====

  Booking checkIn({required String partnerId, required String code}) {
    _requireRole(partnerId, UserRole.partner);
    final b = bookings.values.firstWhere(
      (x) => x.code.toUpperCase() == code.trim().toUpperCase(),
      orElse: () => _fail('booking_not_found', 'Kode booking tidak ditemukan.'),
    );
    if (_partnerOf(b) != partnerId) {
      _fail('forbidden', 'Kode ini bukan untuk tempatmu.');
    }
    if (b.status != BookingStatus.paid) {
      _fail('invalid_status', 'Booking ini tidak berstatus lunas.');
    }
    if (b.checkedInAt != null) {
      _fail('already_checked_in', 'Booking ini sudah check-in.');
    }
    final now = clockNow;
    if (now.isBefore(BookingRules.checkInOpensAt(b.startsAt))) {
      _fail(
        'too_early',
        'Check-in dibuka ${BookingPolicy.checkInOpensBeforeMinutes} menit sebelum acara.',
      );
    }
    if (now.isAfter(b.endsAt)) _fail('too_late', 'Acara sudah berakhir.');
    final u = b.copyWith(checkedInAt: now);
    bookings[b.id] = u;
    notify();
    return u;
  }

  // ===== Sengketa =====

  Dispute openDispute({
    required String reporterId,
    required String bookingId,
    required String description,
    required List<String> evidencePaths,
  }) {
    final role = profiles[reporterId]?.role;
    if (role != UserRole.renter && role != UserRole.partner) {
      _fail('forbidden', 'Tidak diizinkan.');
    }
    final b = booking(bookingId);
    if (role == UserRole.renter && b.renterId != reporterId) {
      _fail('forbidden', 'Bukan bookingmu.');
    }
    if (role == UserRole.partner && _partnerOf(b) != reporterId) {
      _fail('forbidden', 'Bukan booking tempatmu.');
    }
    if (b.paidAt == null || b.status == BookingStatus.cancelled) {
      _fail(
        'invalid_status',
        'Laporan hanya untuk booking yang sudah berjalan.',
      );
    }
    final now = clockNow;
    if (!BookingRules.isDisputeWindowOpen(now, b.startsAt, b.endsAt)) {
      _fail(
        'dispute_window',
        'Laporan hanya bisa dibuat sejak acara mulai sampai '
            '${BookingPolicy.disputeWindowAfterEndHours} jam setelah selesai.',
      );
    }
    if (description.trim().length < 10) {
      _fail('description_required', 'Jelaskan masalahnya (min. 10 karakter).');
    }
    if (evidencePaths.length < BookingPolicy.disputeMinPhotos ||
        evidencePaths.length > BookingPolicy.disputeMaxPhotos) {
      _fail(
        'evidence_required',
        'Lampirkan ${BookingPolicy.disputeMinPhotos}–${BookingPolicy.disputeMaxPhotos} foto bukti.',
      );
    }
    if (disputes.values.any(
      (d) => d.bookingId == b.id && d.reporterId == reporterId,
    )) {
      _fail('dispute_exists', 'Kamu sudah melapor untuk booking ini.');
    }
    final id = _id('dispute');
    final d = Dispute(
      id: id,
      bookingId: b.id,
      reporterId: reporterId,
      reporterRole: role!,
      description: description.trim(),
      evidencePaths: evidencePaths,
      openedAt: now,
    );
    disputes[id] = d;
    if (role == UserRole.renter) {
      final p = payouts.values.where((x) => x.bookingId == b.id).firstOrNull;
      if (p != null &&
          p.status != PayoutStatus.paid &&
          p.status != PayoutStatus.cancelled) {
        payouts[p.id] = p.copyWith(
          heldByDispute: true,
          status: PayoutStatus.held,
        );
      }
      _notify(
        NotificationType.disputeOpened,
        _partnerOf(b),
        'Laporan masalah ${b.code}',
        'Tanggapi dalam ${BookingPolicy.disputePartnerRespondHours} jam. Dana ditahan sampai admin memutuskan.',
        bookingId: b.id,
      );
    }
    notify();
    return d;
  }

  Dispute respondDispute({
    required String partnerId,
    required String disputeId,
    required String response,
    required List<String> evidencePaths,
  }) {
    _requireRole(partnerId, UserRole.partner);
    final d =
        disputes[disputeId] ??
        (throw const RuleViolation('not_found', 'Laporan tidak ditemukan.'));
    final b = booking(d.bookingId);
    if (_partnerOf(b) != partnerId) {
      _fail('forbidden', 'Bukan booking tempatmu.');
    }
    if (d.status != DisputeStatus.open) {
      _fail('already_processed', 'Laporan sudah diputuskan.');
    }
    if (d.reporterRole != UserRole.renter) {
      _fail('invalid_status', 'Hanya laporan penyewa yang perlu ditanggapi.');
    }
    if (response.trim().length < 5) {
      _fail('description_required', 'Tulis tanggapanmu.');
    }
    final u = d.copyWith(
      partnerResponse: response.trim(),
      partnerEvidencePaths: evidencePaths,
      partnerRespondedAt: clockNow,
    );
    disputes[d.id] = u;
    notify();
    return u;
  }

  Dispute resolveDispute({
    required String adminId,
    required String disputeId,
    required DisputeOutcome outcome,
    int? partialRefund,
    String? note,
  }) {
    _requireRole(adminId, UserRole.admin);
    final d =
        disputes[disputeId] ??
        (throw const RuleViolation('not_found', 'Laporan tidak ditemukan.'));
    if (d.status != DisputeStatus.open) {
      _fail('already_processed', 'Laporan sudah diputuskan.');
    }
    final b = booking(d.bookingId);
    final renterReport = d.reporterRole == UserRole.renter;
    final allowed = renterReport
        ? {
            DisputeOutcome.release,
            DisputeOutcome.fullRefund,
            DisputeOutcome.partialRefund,
          }
        : {DisputeOutcome.noted, DisputeOutcome.warning};
    if (!allowed.contains(outcome)) {
      _fail('invalid_outcome', 'Keputusan tidak sesuai jenis laporan.');
    }
    if (outcome == DisputeOutcome.partialRefund &&
        ((partialRefund ?? 0) <= 0 || (partialRefund ?? 0) > b.price.net)) {
      _fail(
        'invalid_amount',
        'Nominal refund sebagian harus 1–${b.price.net}.',
      );
    }
    final now = clockNow;
    final split = BookingRules.splitDispute(
      outcome: outcome,
      price: b.price,
      partialRefund: partialRefund,
    );
    final payout = payouts.values.where((x) => x.bookingId == b.id).firstOrNull;
    if (renterReport && payout != null) {
      if (outcome == DisputeOutcome.fullRefund) {
        payouts[payout.id] = payout.copyWith(
          status: PayoutStatus.cancelled,
          heldByDispute: false,
        );
      } else {
        final ready = payout.readyAt.isAfter(now) ? payout.readyAt : now;
        payouts[payout.id] = payout.copyWith(
          net: split.payoutNet,
          heldByDispute: false,
          readyAt: ready,
        );
      }
    }
    if (split.refundToRenter > 0) {
      final cid = _id('cancellation');
      cancellations[cid] = Cancellation(
        id: cid,
        bookingId: b.id,
        cancelledBy: CancelledBy.admin,
        refundAmount: split.refundToRenter,
        requestedAt: now,
        reason: 'Keputusan sengketa: ${outcome.label}',
      );
      _penalize(_partnerOf(b), b.id, PenaltyReason.disputeUpheld);
    }
    final u = d.copyWith(
      status: DisputeStatus.resolved,
      outcome: outcome,
      partialRefundAmount: partialRefund,
      adminNote: note,
      adminId: adminId,
      resolvedAt: now,
    );
    disputes[d.id] = u;
    _log(adminId, 'resolve_dispute', 'disputes', d.id, outcome.wire);
    for (final to in {d.reporterId, if (renterReport) _partnerOf(b)}) {
      _notify(
        NotificationType.disputeResolved,
        to,
        'Laporan ${b.code} diputuskan',
        'Keputusan admin: ${outcome.label}.',
        bookingId: b.id,
      );
    }
    notify();
    return u;
  }

  // ===== Penalti =====

  void _penalize(String partnerId, String bookingId, PenaltyReason reason) {
    final id = _id('penalty');
    penalties[id] = PartnerPenalty(
      id: id,
      partnerId: partnerId,
      bookingId: bookingId,
      reason: reason,
      createdAt: clockNow,
    );
    _notify(
      NotificationType.partnerPenalty,
      partnerId,
      'Penalti tercatat',
      reason == PenaltyReason.partnerCancel
          ? 'Kamu membatalkan booking yang sudah lunas.'
          : 'Laporan penyewa dinyatakan benar oleh admin.',
      bookingId: bookingId,
    );
  }

  int penaltyCount(String partnerId) =>
      penalties.values.where((p) => p.partnerId == partnerId).length;

  // ===== Payout =====

  List<Payout> markPayoutsPaid({
    required String adminId,
    required List<String> payoutIds,
    required String reference,
    required BankAccount sentFrom,
  }) {
    _requireRole(adminId, UserRole.admin);
    if (reference.trim().length < 4) {
      _fail('reference_required', 'Isi nomor referensi transfer.');
    }
    final result = <Payout>[];
    final now = clockNow;
    for (final id in payoutIds) {
      final p = payouts[id];
      if (p == null || p.status != PayoutStatus.ready) continue;
      final u = p.copyWith(
        status: PayoutStatus.paid,
        transferReference: reference.trim(),
        sentFromBank: sentFrom.bank,
        sentFromAccountName: sentFrom.accountName,
        adminId: adminId,
        paidAt: now,
      );
      payouts[id] = u;
      result.add(u);
    }
    if (result.isEmpty) {
      _fail('nothing_to_pay', 'Tidak ada pencairan yang siap.');
    }
    for (final p in result) {
      _log(adminId, 'pay_payout', 'payouts', p.id, reference);
      _notify(
        NotificationType.payoutPaid,
        p.partnerId,
        'Dana dicairkan',
        'Pencairan ${booking(p.bookingId).code} sudah ditransfer (ref $reference).',
        bookingId: p.bookingId,
      );
    }
    notify();
    return result;
  }

  // ===== Pengaturan pembayaran =====

  PaymentSettings setQris({
    required String adminId,
    required String emv,
    required String merchantName,
    String? nmid,
  }) {
    _requireRole(adminId, UserRole.admin);
    settings = settings.copyWith(
      qrisEmv: emv,
      merchantName: merchantName,
      nmid: nmid,
      updatedBy: adminId,
      updatedAt: clockNow,
    );
    _log(adminId, 'set_qris', 'payment_settings', 'singleton');
    notify();
    return settings;
  }

  PaymentSettings clearQris({required String adminId}) {
    _requireRole(adminId, UserRole.admin);
    settings = PaymentSettings(
      disbursementAccount: settings.disbursementAccount,
      updatedBy: adminId,
      updatedAt: clockNow,
    );
    _log(adminId, 'clear_qris', 'payment_settings', 'singleton');
    notify();
    return settings;
  }

  PaymentSettings setDisbursementAccount({
    required String adminId,
    required BankAccount account,
  }) {
    _requireRole(adminId, UserRole.admin);
    settings = settings.copyWith(disbursementAccount: account);
    notify();
    return settings;
  }

  // ===== Verifikasi tempat =====

  Venue verifyVenue({
    required String adminId,
    required String venueId,
    required bool approve,
    String? note,
  }) {
    _requireRole(adminId, UserRole.admin);
    final v = venueOf(venueId);
    if (v.verification != VerificationStatus.pending) {
      _fail('already_processed', 'Pengajuan sudah diproses.');
    }
    if (!approve && (note ?? '').trim().isEmpty) {
      _fail('reason_required', 'Tulis alasan penolakan.');
    }
    final u = v.copyWith(
      verification: approve
          ? VerificationStatus.verified
          : VerificationStatus.rejected,
      verificationNote: note,
      verifiedBy: adminId,
      verifiedAt: clockNow,
    );
    venues[v.id] = u;
    _log(adminId, 'verify_venue', 'venues', v.id, note);
    _notify(
      approve ? NotificationType.venueApproved : NotificationType.venueRejected,
      v.partnerId,
      approve ? 'Tempat disetujui' : 'Tempat ditolak',
      approve ? '${v.name} sudah tayang.' : (note ?? ''),
    );
    notify();
    return u;
  }

  // ===== Bantuan =====

  void sendSupportMessage({
    required String adminId,
    required String threadId,
    required String body,
  }) {
    _requireRole(adminId, UserRole.admin);
    final t =
        supportThreads[threadId] ??
        (throw const RuleViolation('not_found', 'Percakapan tidak ditemukan.'));
    if (body.trim().isEmpty) _fail('body_required', 'Tulis pesan.');
    supportThreads[threadId] = t.copyWith(
      needsReply: false,
      messages: [
        // Pesan pengguna yang dibalas dianggap sudah dibaca admin.
        for (final m in t.messages) m.fromAdmin ? m : m.copyWith(read: true),
        SupportMessage(
          id: _id('message'),
          fromAdmin: true,
          body: body.trim(),
          createdAt: clockNow,
          read: false,
        ),
      ],
    );
    notify();
  }

  void markThreadRead(String threadId) {
    final t = supportThreads[threadId];
    if (t == null) return;
    supportThreads[threadId] = t.copyWith(
      messages: [
        for (final m in t.messages) m.fromAdmin ? m : m.copyWith(read: true),
      ],
    );
    notify();
  }

  // Sisi pengguna (penyewa & mitra).

  List<SupportThread> supportThreadsOf(String userId) =>
      supportThreads.values.where((t) => t.userId == userId).toList()
        ..sort((a, b) => b.lastAt.compareTo(a.lastAt));

  SupportThread openSupportThread({
    required String userId,
    required String subject,
    required String body,
  }) {
    final p = profiles[userId];
    if (p == null || p.role == UserRole.admin) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    final teks = body.trim();
    if (teks.isEmpty) _fail('body_required', 'Tulis pesan.');
    final judul = subject.trim().isEmpty ? teks : subject.trim();
    final id = _id('thread');
    final t = SupportThread(
      id: id,
      userId: userId,
      userName: p.name,
      role: p.role,
      subject: judul.length > 150 ? judul.substring(0, 150) : judul,
      needsReply: true,
      messages: [
        SupportMessage(
          id: _id('message'),
          fromAdmin: false,
          body: teks,
          createdAt: clockNow,
          read: false,
        ),
      ],
    );
    supportThreads[id] = t;
    notify();
    return t;
  }

  SupportThread sendUserSupportMessage({
    required String userId,
    required String threadId,
    required String body,
  }) {
    final t = supportThreads[threadId];
    if (t == null || t.userId != userId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    final teks = body.trim();
    if (teks.isEmpty) _fail('body_required', 'Tulis pesan.');
    final u = t.copyWith(
      needsReply: true,
      messages: [
        // Membalas berarti balasan admin sebelumnya sudah terbaca.
        for (final m in t.messages) m.fromAdmin ? m.copyWith(read: true) : m,
        SupportMessage(
          id: _id('message'),
          fromAdmin: false,
          body: teks,
          createdAt: clockNow,
          read: false,
        ),
      ],
    );
    supportThreads[threadId] = u;
    notify();
    return u;
  }

  void markSupportReadByUser(String userId, String threadId) {
    final t = supportThreads[threadId];
    if (t == null || t.userId != userId || t.unreadForUser == 0) return;
    supportThreads[threadId] = t.copyWith(
      messages: [
        for (final m in t.messages) m.fromAdmin ? m.copyWith(read: true) : m,
      ],
    );
    notify();
  }

  // ===== Notifikasi =====

  void markNotificationRead(String id) {
    final n = notifications[id];
    if (n != null && n.isUnread) {
      notifications[id] = n.copyWith(readAt: clockNow);
      notify();
    }
  }

  void markAllRead(String userId) {
    for (final n
        in notifications.values
            .where((n) => n.recipientId == userId && n.isUnread)
            .toList()) {
      notifications[n.id] = n.copyWith(readAt: clockNow);
    }
    notify();
  }

  // ===== Rating =====

  /// Simpan ulasan (satu per booking) lalu hitung ulang rata-rata tempat.
  void rateBooking({
    required String renterId,
    required String bookingId,
    required int value,
    required List<String> labels,
    String? comment,
    bool anonymous = false,
  }) {
    final b = booking(bookingId);
    if (b.renterId != renterId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    if (b.status != BookingStatus.completed) {
      _fail('not_completed', 'Rating hanya untuk booking yang sudah selesai.');
    }
    if (value < 1 || value > 5) {
      _fail('invalid_rating', 'Pilih 1–5 bintang.');
    }
    if (ratings.containsKey(bookingId)) {
      _fail('already_rated', 'Kamu sudah memberi rating untuk booking ini.');
    }
    ratings[bookingId] = Rating(
      id: Ids.of('rating', 100 + ratings.length),
      bookingId: bookingId,
      value: value,
      labels: labels,
      comment: (comment ?? '').trim().isEmpty ? null : comment!.trim(),
      anonymous: anonymous,
      createdAt: clockNow,
    );
    // Inkremental (ulasan tak bisa diubah), supaya angka seed tetap dihitung.
    final v = venueOf(b.venueId);
    final n = v.ratingCount + 1;
    putVenue(
      v.copyWith(
        rating: ((v.rating * v.ratingCount + value) / n * 10).round() / 10,
        ratingCount: n,
      ),
    );
    notify();
  }

  /// Ulasan publik satu tempat (terbaru dulu), nama disamarkan bila anonim.
  List<VenueReview> reviewsOf(String venueId) {
    final out = <VenueReview>[
      for (final r in ratings.values)
        if (booking(r.bookingId).venueId == venueId && r.hiddenAt == null)
          VenueReview(
            bookingId: r.bookingId,
            value: r.value,
            labels: r.labels,
            comment: r.comment,
            reviewerName: _namaUlasan(r),
            anonymous: r.anonymous,
            reply: r.reply,
            repliedAt: r.repliedAt,
            createdAt: r.createdAt,
          ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  String _namaUlasan(Rating r) {
    final u = profiles[booking(r.bookingId).renterId];
    if (u == null || u.deletedAt != null) return 'Pengguna terhapus';
    return r.anonymous ? maskNama(u.name) : u.name;
  }

  void replyRating({
    required String partnerId,
    required String bookingId,
    String? reply,
  }) {
    final r = ratings[bookingId];
    if (r == null) _fail('rating_not_found', 'Ulasan tidak ditemukan.');
    if (venueOf(booking(bookingId).venueId).partnerId != partnerId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    final t = (reply ?? '').trim();
    if (t.length > 500) {
      _fail('reply_too_long', 'Balasan maksimal 500 karakter.');
    }
    ratings[bookingId] = t.isEmpty
        ? r.copyWith(reply: null, repliedAt: null)
        : r.copyWith(reply: t, repliedAt: clockNow);
    if (t.isNotEmpty) {
      _notify(
        NotificationType.reviewReplied,
        booking(bookingId).renterId,
        'Pemilik tempat membalas ulasanmu',
        t.length > 140 ? t.substring(0, 140) : t,
        bookingId: bookingId,
      );
    }
    notify();
  }

  void setRatingAnonymous(String renterId, String bookingId, bool anonymous) {
    final r = ratings[bookingId];
    if (r == null || booking(bookingId).renterId != renterId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    ratings[bookingId] = r.copyWith(anonymous: anonymous);
    notify();
  }

  /// Admin menyembunyikan/menampilkan ulasan; rata-rata tempat ikut disesuaikan.
  void hideRating({
    required String adminId,
    required String bookingId,
    required bool hidden,
    String? reason,
  }) {
    if (profiles[adminId]?.role != UserRole.admin) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    final r = ratings[bookingId];
    if (r == null) _fail('rating_not_found', 'Ulasan tidak ditemukan.');
    if (hidden && (reason ?? '').trim().isEmpty) {
      _fail('reason_required', 'Pilih atau tulis alasan.');
    }
    if (hidden == (r.hiddenAt != null)) return;
    final v = venueOf(booking(bookingId).venueId);
    final n = hidden ? v.ratingCount - 1 : v.ratingCount + 1;
    final total = v.rating * v.ratingCount + (hidden ? -r.value : r.value);
    putVenue(
      v.copyWith(
        rating: n <= 0 ? 0 : (total / n * 10).round() / 10,
        ratingCount: n < 0 ? 0 : n,
      ),
    );
    ratings[bookingId] = hidden
        ? r.copyWith(hiddenAt: clockNow, hiddenReason: reason!.trim())
        : r.copyWith(hiddenAt: null, hiddenReason: null);
    _log(
      adminId,
      hidden ? 'hide_rating' : 'unhide_rating',
      'ratings',
      bookingId,
      reason,
    );
    notify();
  }

  // ===== Hapus = arsip (riwayat tidak pernah dihapus) =====

  /// Kode booking berjalan yang cocok (maks. 5, urut mulai), atau null.
  String? _kodeBerjalan(bool Function(Booking b) milik) {
    final k =
        bookings.values.where((b) => milik(b) && !b.status.isTerminal).toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return k.isEmpty ? null : k.take(5).map((b) => b.code).join(', ');
  }

  /// Gagal `[code]` dengan menyebut booking yang menghalangi.
  void _tolakBilaBerjalan(String code, bool Function(Booking b) milik) {
    final k = _kodeBerjalan(milik);
    if (k != null) throw RuleViolation.withBookings(code, k);
  }

  void dismissNotification(String userId, String id) {
    final n = notifications[id];
    if (n == null || n.recipientId != userId) return;
    notifications[id] = n.copyWith(dismissedAt: clockNow);
    notify();
  }

  void dismissAllNotifications(String userId) {
    for (final n
        in notifications.values
            .where((n) => n.recipientId == userId && n.dismissedAt == null)
            .toList()) {
      notifications[n.id] = n.copyWith(
        dismissedAt: clockNow,
        readAt: n.readAt ?? clockNow,
      );
    }
    notify();
  }

  void archiveOrganization(String ownerId, String id) {
    final o = organizations[id];
    if (o == null || o.ownerId != ownerId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    _tolakBilaBerjalan('org_in_use', (b) => b.organizationId == id);
    organizations[id] = o.copyWith(archivedAt: clockNow);
    notify();
  }

  void archiveRoom(String partnerId, String roomId) {
    final v = venues.values.where((v) => v.partnerId == partnerId).firstOrNull;
    final r = v?.rooms.where((r) => r.id == roomId).firstOrNull;
    if (v == null || r == null) {
      _fail('room_not_found', 'Ruang tidak ditemukan.');
    }
    _tolakBilaBerjalan('room_in_use', (b) => b.roomId == roomId);
    putVenue(
      v.copyWith(
        rooms: [
          for (final x in v.rooms)
            x.id == roomId
                ? x.copyWith(isActive: false, archivedAt: clockNow)
                : x,
        ],
      ),
    );
    notify();
  }

  void archiveVenue({
    required String actorId,
    required String venueId,
    String? reason,
  }) {
    final v = venueOf(venueId);
    final admin = profiles[actorId]?.role == UserRole.admin;
    if (!admin && v.partnerId != actorId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    if (admin && (reason ?? '').trim().isEmpty) {
      _fail('reason_required', 'Pilih atau tulis alasan.');
    }
    _tolakBilaBerjalan('venue_in_use', (b) => b.venueId == venueId);
    putVenue(
      v.copyWith(
        archivedAt: clockNow,
        archivedBy: actorId,
        archiveReason: admin ? reason!.trim() : null,
      ),
    );
    if (admin) _log(actorId, 'suspend_venue', 'venues', venueId, reason);
    notify();
  }

  /// Buka kembali tempat. Admin bebas; mitra hanya bila ia sendiri yang
  /// menutupnya (bukan suspend admin).
  void reopenVenue({required String actorId, required String venueId}) {
    final v = venueOf(venueId);
    final admin = profiles[actorId]?.role == UserRole.admin;
    if (!admin && v.partnerId != actorId) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    if (v.archivedAt == null) {
      _fail('venue_not_archived', 'Tempat ini sedang tidak ditutup.');
    }
    final adminYangMenutup = profiles[v.archivedBy]?.role == UserRole.admin;
    if (!admin && adminYangMenutup) {
      _fail(
        'venue_suspended',
        'Tempat ini disuspend admin. Hubungi admin Rapatin untuk membukanya kembali.',
      );
    }
    if (profiles[v.partnerId]?.isDeleted ?? false) {
      _fail('forbidden', 'Akun pemilik sudah dihapus.');
    }
    putVenue(
      v.copyWith(archivedAt: null, archivedBy: null, archiveReason: null),
    );
    if (admin) _log(actorId, 'reopen_venue', 'venues', venueId);
    notify();
  }

  /// Suspend/aktifkan akun pengguna (bukan admin). Riwayat tetap.
  void setUserSuspended({
    required String adminId,
    required String userId,
    required bool suspend,
    String? reason,
  }) {
    if (profiles[adminId]?.role != UserRole.admin) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
    final p = profiles[userId];
    if (p == null) _fail('not_found', 'Data tidak ditemukan.');
    if (p.role == UserRole.admin) {
      _fail('cannot_suspend_admin', 'Akun admin tidak bisa disuspend.');
    }
    if (suspend && (reason ?? '').trim().isEmpty) {
      _fail('reason_required', 'Pilih atau tulis alasan.');
    }
    profiles[userId] = suspend
        ? p.copyWith(suspendedAt: clockNow, suspendReason: reason!.trim())
        : p.copyWith(suspendedAt: null, suspendReason: null);
    _log(
      adminId,
      suspend ? 'suspend_user' : 'reactivate_user',
      'profiles',
      userId,
      reason,
    );
    notify();
  }

  /// Hapus akun = anonimkan + arsipkan data milik; riwayat booking utuh.
  void deleteAccount(String userId) {
    final p = profiles[userId];
    if (p == null) _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    final venueIds = {
      for (final v in venues.values)
        if (v.partnerId == userId) v.id,
    };
    _tolakBilaBerjalan(
      'account_in_use',
      (b) => b.renterId == userId || venueIds.contains(b.venueId),
    );
    final danaBelumCair = payouts.values.any(
      (x) =>
          x.partnerId == userId &&
          (x.status == PayoutStatus.held || x.status == PayoutStatus.ready),
    );
    if (danaBelumCair) {
      _fail(
        'account_in_use',
        'Akun tidak bisa dihapus selagi ada booking berjalan atau dana belum cair.',
      );
    }
    passwords.remove(p.email);
    profiles[userId] = p.copyWith(
      deletedAt: clockNow,
      name: 'Pengguna terhapus',
      email: 'deleted-$userId@deleted.invalid',
      phone: null,
      campus: null,
      avatarPath: null,
      payoutAccount: null,
      partnerPosition: null,
    );
    for (final id in venueIds) {
      putVenue(venueOf(id).copyWith(archivedAt: clockNow, archivedBy: userId));
    }
    for (final o
        in organizations.values.where((o) => o.ownerId == userId).toList()) {
      organizations[o.id] = o.copyWith(archivedAt: clockNow);
    }
    notify();
  }

  // ===== Cron =====

  /// Menjalankan semua job terjadwal untuk waktu sekarang (idempoten).
  /// Padanan SQL: `0005_cron.sql`.
  void tick() {
    final now = clockNow;
    for (final b in bookings.values.toList()) {
      final partnerId = _partnerOf(b);
      switch (b.status) {
        case BookingStatus.pendingConfirmation:
          final venue = venueOf(b.venueId);
          if (now.isAfter(b.responseDeadline)) {
            bookings[b.id] = b.copyWith(status: BookingStatus.expired);
            _notify(
              NotificationType.bookingExpiredNoResponse,
              b.renterId,
              'Booking ${b.code} kedaluwarsa',
              'Mitra tidak merespons tepat waktu. Coba tempat lain.',
              bookingId: b.id,
            );
            _notify(
              NotificationType.bookingExpiredNoResponse,
              partnerId,
              'Booking ${b.code} kedaluwarsa',
              'Batas respons terlewat.',
              bookingId: b.id,
            );
          } else if (!now.isBefore(
            BookingRules.responseReminderAt(b.createdAt, venue.hours),
          )) {
            _once(
              'response_reminder:${b.id}',
              NotificationType.responseReminder,
              partnerId,
              'Segera balas ${b.code}',
              'Batas respons hampir habis.',
              bookingId: b.id,
            );
          }
        case BookingStatus.awaitingPayment:
          final d = b.paymentDeadline;
          if (d != null && now.isAfter(d)) {
            bookings[b.id] = b.copyWith(status: BookingStatus.expired);
            _notify(
              NotificationType.paymentExpired,
              b.renterId,
              'Booking ${b.code} kedaluwarsa',
              'Batas pembayaran lewat. Slot dibuka kembali.',
              bookingId: b.id,
            );
            _notify(
              NotificationType.paymentExpired,
              partnerId,
              'Booking ${b.code} kedaluwarsa',
              'Penyewa tidak membayar tepat waktu.',
              bookingId: b.id,
            );
          } else if (d != null &&
              !now.isBefore(
                d.subtract(
                  const Duration(
                    minutes: BookingPolicy.paymentReminderBeforeMinutes,
                  ),
                ),
              )) {
            _once(
              'payment_reminder:${b.id}:${b.reuploadCount}',
              NotificationType.paymentReminder,
              b.renterId,
              'Segera bayar ${b.code}',
              'Sisa ${BookingPolicy.paymentReminderBeforeMinutes} menit.',
              bookingId: b.id,
            );
          }
        case BookingStatus.paid:
          if (b.checkedInAt == null &&
              !now.isBefore(BookingRules.noShowAt(b.startsAt))) {
            bookings[b.id] = b.copyWith(status: BookingStatus.noShow);
            _notify(
              NotificationType.noShow,
              b.renterId,
              'Tidak datang ${b.code}',
              'Toleransi ${BookingPolicy.noShowToleranceMinutes} menit terlewat. Dana tidak dikembalikan.',
              bookingId: b.id,
            );
            _notify(
              NotificationType.noShow,
              partnerId,
              'Tamu tidak datang ${b.code}',
              'Dana tetap menjadi hakmu.',
              bookingId: b.id,
            );
            continue;
          }
          if (b.checkedInAt != null && !now.isBefore(b.endsAt)) {
            bookings[b.id] = b.copyWith(
              status: BookingStatus.completed,
              completedAt: now,
            );
            _notify(
              NotificationType.ratingRequest,
              b.renterId,
              'Bagaimana acaranya?',
              'Beri rating untuk ${venueOf(b.venueId).name}.',
              bookingId: b.id,
            );
            continue;
          }
          if (!now.isBefore(BookingRules.renterReminderAt(b.startsAt))) {
            _once(
              'renter_reminder:${b.id}',
              NotificationType.eventReminderRenter,
              b.renterId,
              'Besok acara ${b.eventName}',
              'Tunjukkan kode ${b.code} ke kasir.',
              bookingId: b.id,
            );
          }
          if (!now.isBefore(BookingRules.partnerReminderAt(b.startsAt))) {
            _once(
              'partner_reminder:${b.id}',
              NotificationType.eventReminderPartner,
              partnerId,
              'Acara 2 jam lagi',
              'Pasang tanda Reserved di ${roomOf(b.roomId).name} (${b.code}).',
              bookingId: b.id,
            );
          }
          if (!now.isBefore(b.startsAt)) {
            _once(
              'event_started:${b.id}',
              NotificationType.eventStarted,
              b.renterId,
              'Acara dimulai',
              'Ada masalah? Gunakan "Laporkan Masalah".',
              bookingId: b.id,
            );
          }
        default:
      }
    }
    for (final r in reschedules.values.toList()) {
      if (r.status == RescheduleStatus.pending &&
          now.isAfter(r.responseDeadline)) {
        reschedules[r.id] = r.copyWith(status: RescheduleStatus.lapsed);
        final b = booking(r.bookingId);
        _notify(
          NotificationType.rescheduleLapsed,
          b.renterId,
          'Ubah jadwal ${b.code} kedaluwarsa',
          'Mitra tidak merespons. Jadwal lama tetap berlaku.',
          bookingId: b.id,
        );
      }
    }
    for (final p in payouts.values.toList()) {
      if (p.status != PayoutStatus.held || p.heldByDispute) continue;
      final b = booking(p.bookingId);
      final settled =
          b.status == BookingStatus.completed ||
          b.status == BookingStatus.noShow ||
          (b.status == BookingStatus.cancelled && b.paidAt != null);
      if (settled && !now.isBefore(p.readyAt)) {
        payouts[p.id] = p.copyWith(status: PayoutStatus.ready);
        _notify(
          NotificationType.payoutReady,
          p.partnerId,
          'Dana siap dicairkan',
          'Booking ${b.code}: admin mentransfer paling lambat ${BookingPolicy.payoutAdminSlaHours} jam.',
          bookingId: b.id,
        );
      }
    }
  }

  /// Pengajuan tempat baru dan data referensi untuk seed.
  void putVenue(Venue v) => venues[v.id] = v;
}

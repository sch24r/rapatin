import '../../core/photo_store.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../core/errors.dart';
import '../../core/format.dart' show maskNama, rupiah;
import '../../core/policy/booking_policy.dart';
import '../../core/policy/booking_rules.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../domain/voucher.dart';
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
  final Map<String, Voucher> vouchers = {};

  /// (id voucher, id penyewa) → waktu klaim.
  final Map<(String, String), DateTime> voucherClaims = {};
  final bookings = <String, Booking>{};
  final payments = <String, Payment>{};
  final cancellations = <String, Cancellation>{};
  final payouts = <String, Payout>{};
  final disputes = <String, Dispute>{};
  final reschedules = <String, RescheduleRequest>{};
  final penalties = <String, PartnerPenalty>{};
  final renterWarnings = <String, RenterWarning>{};
  final notifications = <String, AppNotification>{};
  final favorites = <String, Set<String>>{}; // userId → venueId
  final adminLogs = <String, AdminLog>{};
  final ratings = <String, Rating>{}; // bookingId -> ulasan
  final supportThreads = <String, SupportThread>{};
  PaymentSettings settings = const PaymentSettings();
  final qrisVersions = <String, QrisVersion>{};
  final recipientCorrections = <String, RecipientCorrection>{};

  /// Riwayat penggantian rekening pencairan per mitra (terlama dulu).
  final payoutAccountChanges = <String, List<PayoutAccountChange>>{};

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
      payments:
          payments.values
              .where((p) => p.bookingId == b.id && p.disputeId == null)
              .toList()
            ..sort((a, c) => a.uploadedAt.compareTo(c.uploadedAt)),
      damagesPayments:
          payments.values
              .where((p) => p.bookingId == b.id && p.disputeId != null)
              .toList()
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

  void _notifyAdmins(
    NotificationType type,
    String title,
    String body, {
    String? bookingId,
  }) {
    for (final p in profiles.values.where((p) => p.role == UserRole.admin)) {
      _notify(type, p.id, title, body, bookingId: bookingId);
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

  // ----- QRIS per transaksi -----

  /// Versi QRIS aktif. Dibuat saat pertama dibutuhkan bila QRIS sudah terpasang
  /// tanpa versi (data seed), sama seperti versi pertama di migrasi.
  String? activeQrisVersion() {
    if (!settings.hasQris) return null;
    final cur = settings.qrisVersionId;
    if (cur != null && qrisVersions.containsKey(cur)) return cur;
    return _installQris(
      settings.qrisEmv!,
      settings.merchantName,
      settings.nmid,
    );
  }

  /// Paritas backfill migrasi: QRIS terpasang jadi versi 1 dan dikunci ke
  /// booking yang masih menunggu pembayaran.
  void backfillQrisVersions() {
    final v = activeQrisVersion();
    if (v == null) return;
    for (final b in bookings.values.toList()) {
      if (b.qrisVersionId == null && _dipindah.contains(b.status)) {
        bookings[b.id] = b.copyWith(qrisVersionId: v);
      }
    }
    for (final d in disputes.values.toList()) {
      if (d.damagesAmount != null &&
          d.damagesQrisVersionId == null &&
          !d.damagesSettled) {
        disputes[d.id] = d.copyWith(damagesQrisVersionId: v);
      }
    }
  }

  /// QRIS yang sama memakai ulang versinya (paritas `set_qris`).
  String _installQris(String emv, String? merchant, String? nmid) {
    final sama = qrisVersions.values.where((v) => v.qrisEmv == emv).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final String id;
    if (sama.isNotEmpty) {
      id = sama.last.id;
    } else {
      id = _id('qris');
      qrisVersions[id] = QrisVersion(
        id: id,
        qrisEmv: emv,
        merchantName: merchant,
        nmid: nmid,
        createdAt: clockNow,
      );
    }
    settings = settings.copyWith(qrisVersionId: id);
    return id;
  }

  /// QRIS milik transaksi. `null` = data lama → QRIS aktif.
  PaymentSettings qrisOf(String? versionId) {
    final v = versionId == null ? null : qrisVersions[versionId];
    return PaymentSettings(
      qrisEmv: v?.qrisEmv ?? settings.qrisEmv,
      merchantName: v?.merchantName ?? settings.merchantName,
      nmid: v?.nmid ?? settings.nmid,
      qrisVersionId: v?.id ?? settings.qrisVersionId,
    );
  }

  bool _hasAccount(BankAccount? a) =>
      a != null &&
      a.bank.trim().isNotEmpty &&
      (a.accountNumber ?? '').length >= 8 &&
      a.accountName.trim().isNotEmpty;

  void _requireRole(String userId, UserRole role) {
    if (profiles[userId]?.role != role) {
      _fail('forbidden', 'Aksi ini tidak diizinkan untuk akunmu.');
    }
  }

  String _partnerOf(Booking b) => venueOf(b.venueId).partnerId;

  String _rp(int v) => rupiah(v);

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

  // ===== RPC: voucher =====

  /// Padanan `_voucher_check`.
  void _voucherCheck(Voucher v, String renterId) {
    final now = clockNow;
    Never tolak(String code) => throw RuleViolation.code(code);
    if (v.deletedAt != null) tolak('voucher_not_found');
    if (!v.active) tolak('voucher_inactive');
    if (v.startsAt != null && now.isBefore(v.startsAt!)) {
      tolak('voucher_not_started');
    }
    if (v.endsAt != null && !now.isBefore(v.endsAt!)) tolak('voucher_expired');
    if (v.newUsersOnly &&
        bookings.values.any(
          (b) => b.renterId == renterId && b.status == BookingStatus.completed,
        )) {
      tolak('voucher_new_users_only');
    }
  }

  List<VoucherClaim> vouchersOf(String renterId) =>
      [
          for (final e in voucherClaims.entries)
            if (e.key.$2 == renterId)
              VoucherClaim(
                voucher: vouchers[e.key.$1]!,
                claimedAt: e.value,
                bookingCode: bookings.values
                    .where(
                      (b) =>
                          b.renterId == renterId &&
                          b.voucherId == e.key.$1 &&
                          b.holdsVoucher,
                    )
                    .firstOrNull
                    ?.code,
              ),
        ]
        ..removeWhere(
          (c) => c.voucher.deletedAt != null && c.bookingCode == null,
        )
        ..sort((a, b) => b.claimedAt.compareTo(a.claimedAt));

  void claimVoucher(String renterId, String code) {
    _requireRole(renterId, UserRole.renter);
    final kode = code.trim().toUpperCase();
    final v = vouchers.values.where((v) => v.code == kode).firstOrNull;
    if (v == null) throw RuleViolation.code('voucher_not_found');
    _voucherCheck(v, renterId);
    if (voucherClaims.containsKey((v.id, renterId))) {
      throw RuleViolation.code('voucher_claimed');
    }
    final diklaim = voucherClaims.keys.where((k) => k.$1 == v.id).length;
    if (v.quota != null && diklaim >= v.quota!) {
      throw RuleViolation.code('voucher_quota_full');
    }
    voucherClaims[(v.id, renterId)] = clockNow;
    notify();
  }

  int _applyVoucher(
    String renterId,
    String voucherId, {
    required int gross,
    required int promoDiscount,
  }) {
    final claim = vouchersOf(renterId)
        .where((c) => c.voucher.id == voucherId)
        .firstOrNull;
    if (claim == null) throw RuleViolation.code('voucher_not_found');
    _voucherCheck(claim.voucher, renterId);
    if (claim.state(clockNow) == VoucherState.expired) {
      throw RuleViolation.code('voucher_expired');
    }
    if (promoDiscount > 0) throw RuleViolation.code('voucher_promo_conflict');
    if (claim.bookingCode != null) throw RuleViolation.code('voucher_used');
    final galat = claim.voucher.rejection(gross);
    if (galat != null) throw RuleViolation.code(galat);
    return claim.voucher.cutFor(gross);
  }

  void saveVoucher(String adminId, Voucher input) {
    _requireRole(adminId, UserRole.admin);
    final lama = vouchers[input.id];
    if (input.id.isNotEmpty && (lama == null || lama.deletedAt != null)) {
      throw RuleViolation.code('voucher_not_found');
    }
    final v = input.copyWith(
      id: lama?.id ?? _id('voucher'),
      code: lama?.code ?? input.code.trim().toUpperCase(),
      name: input.name.trim(),
      active: lama?.active ?? true,
      maxDiscount: input.kind == VoucherKind.percent ? input.maxDiscount : null,
    );
    final maks = Voucher.maxUseDays(v.startsAt, v.endsAt);
    final valid =
        RegExp(r'^[A-Z0-9]{3,20}$').hasMatch(v.code) &&
        v.name.length >= 3 &&
        v.name.length <= 40 &&
        v.value > 0 &&
        (v.kind == VoucherKind.amount ||
            (v.value <= 99 && (v.maxDiscount ?? 0) > 0)) &&
        (v.minSpend ?? 1) > 0 &&
        (v.quota ?? 1) > 0 &&
        (v.startsAt == null) == (v.endsAt == null) &&
        (v.startsAt == null || v.endsAt!.isAfter(v.startsAt!)) &&
        (v.useWithinDays == null ||
            (v.useWithinDays! > 0 &&
                (maks == null || v.useWithinDays! <= maks)));
    if (!valid) throw RuleViolation.code('voucher_invalid');
    if (vouchers.values.any((o) => o.id != v.id && o.code == v.code)) {
      throw RuleViolation.code('voucher_code_taken');
    }
    final nama = v.name.toLowerCase();
    if (vouchers.values.any(
      (o) =>
          o.id != v.id && o.deletedAt == null && o.name.toLowerCase() == nama,
    )) {
      throw RuleViolation.code('voucher_name_taken');
    }
    vouchers[v.id] = v;
    _log(adminId, 'save_voucher', 'vouchers', v.id, v.code);
    notify();
  }

  void setVoucherActive(String adminId, String id, bool active) {
    _requireRole(adminId, UserRole.admin);
    final v = vouchers[id];
    if (v == null || v.deletedAt != null) {
      throw RuleViolation.code('voucher_not_found');
    }
    vouchers[id] = v.copyWith(active: active);
    _log(
      adminId,
      active ? 'enable_voucher' : 'disable_voucher',
      'vouchers',
      id,
      v.code,
    );
    notify();
  }

  void deleteVoucher(String adminId, String id) {
    _requireRole(adminId, UserRole.admin);
    final v = vouchers[id];
    if (v == null || v.deletedAt != null) {
      throw RuleViolation.code('voucher_not_found');
    }
    vouchers[id] = v.copyWith(deletedAt: clockNow, active: false);
    _log(adminId, 'delete_voucher', 'vouchers', id, v.code);
    notify();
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
    String? voucherId,
    required bool acceptedVenueRules,
  }) {
    _requireRole(renterId, UserRole.renter);
    if (renterBlocked(renterId)) {
      _fail(
        'renter_blocked',
        'Ganti rugi belum dibayar. Lunasi atau hubungi admin untuk booking baru.',
      );
    }
    if (!settings.hasQris) {
      _fail('qris_unavailable', 'QRIS belum tersedia. Coba lagi nanti.');
    }
    final qrisVersion = activeQrisVersion();
    if (!acceptedVenueRules) {
      _fail('rules_not_accepted', 'Setujui aturan kafe terlebih dahulu.');
    }
    final room = roomOf(roomId);
    final venue = venueOf(room.venueId);
    if (!room.isActive || venue.verification != VerificationStatus.verified) {
      _fail('room_unavailable', 'Ruang ini sedang tidak tersedia.');
    }
    if (!_hasAccount(profiles[venue.partnerId]?.payoutAccount)) {
      _fail(
        'partner_no_account',
        'Tempat ini belum bisa dipesan: mitra belum mengisi rekening pencairan.',
      );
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
    if (roomFee + minOrder - discount < BookingPolicy.minRoomRate) {
      _fail('below_minimum', 'Total sewa di bawah Rp20.000.');
    }
    var voucherDiscount = 0;
    if (voucherId != null) {
      voucherDiscount = _applyVoucher(
        renterId,
        voucherId,
        gross: roomFee + minOrder,
        promoDiscount: discount,
      );
    }
    final id = _id('booking');
    final price = PriceBreakdown(
      roomFee: roomFee,
      minOrderTotal: minOrder,
      discount: discount,
      voucherDiscount: voucherDiscount,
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
      voucherId: voucherId,
      voucherDiscount: voucherDiscount,
      uniqueCode: 0,
      totalAmount: price.total,
      createdAt: now,
      responseDeadline: BookingRules.responseDeadline(now, venue.hours),
      qrisVersionId: qrisVersion,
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
    final base = b.price.gross + b.serviceFee - b.voucherDiscount;
    final taken = bookings.values
        .where(
          (o) =>
              o.id != b.id &&
              (o.status == BookingStatus.awaitingPayment ||
                  o.status == BookingStatus.awaitingVerification) &&
              o.price.gross + o.serviceFee - o.voucherDiscount == base,
        )
        .map((o) => o.uniqueCode)
        .toSet();
    final code = BookingRules.pickUniqueCode(taken, b.code.hashCode.abs());
    final price = PriceBreakdown(
      roomFee: b.roomFee,
      minOrderTotal: b.minOrderTotal,
      discount: b.discount,
      voucherDiscount: b.voucherDiscount,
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
    required String senderBank,
    required String senderAccountName,
  }) {
    final b = booking(bookingId);
    if (b.renterId != renterId) _fail('forbidden', 'Bukan bookingmu.');
    // Pembayaran pertama, atau pelunasan setelah admin menerbitkan QRIS sisa.
    final bisaBayar =
        b.status == BookingStatus.awaitingPayment ||
        (b.status == BookingStatus.partiallyPaid && b.topupAmount != null);
    if (!bisaBayar) {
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
      senderBank: senderBank,
      senderAccountName: senderAccountName.trim(),
      uploadedAt: now,
      qrisVersionId: b.qrisVersionId,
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
    int? amount,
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
      if (b.paidAmount > 0) {
        // Bukti pelunasan ditolak: uang yang masuk aman, QRIS sisa tetap berlaku.
        bookings[b.id] = b.copyWith(
          status: BookingStatus.partiallyPaid,
          paymentPausedRemainingSeconds: null,
          paymentDeadline: now.add(
            const Duration(hours: BookingPolicy.settleWindowHours),
          ),
        );
        _notify(
          NotificationType.proofRejected,
          b.renterId,
          'Bukti bayar ${b.code} ditolak',
          '$rejectReason. Unggah bukti yang benar sebelum batas pelunasan.',
          bookingId: b.id,
        );
        notify();
        return bookings[b.id]!;
      }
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
    final sisa = b.totalAmount - b.paidAmount;
    if (amount == null || amount <= 0) {
      _fail('amount_required', 'Isi nominal yang masuk.');
    }
    if (amount > sisa) {
      _fail('invalid_amount', 'Nominal melebihi sisa tagihan.');
    }
    payments[p.id] = p.copyWith(
      status: PaymentStatus.valid,
      confirmedAmount: amount,
      adminId: adminId,
      verifiedAt: now,
    );
    _log(adminId, 'accept_payment', 'payments', p.id, '$amount');
    final totalMasuk = b.paidAmount + amount;
    if (totalMasuk < b.totalAmount) {
      bookings[b.id] = b.copyWith(
        status: BookingStatus.partiallyPaid,
        paidAmount: totalMasuk,
        topupAmount: null,
        paymentPausedRemainingSeconds: null,
        paymentDeadline: now.add(
          const Duration(hours: BookingPolicy.settleWindowHours),
        ),
      );
      _notify(
        NotificationType.paymentPartial,
        b.renterId,
        'Pembayaran ${b.code} baru sebagian',
        'Masuk ${_rp(amount)}, sisa ${_rp(b.totalAmount - totalMasuk)}. '
            'Admin akan menerbitkan QRIS untuk sisanya.',
        bookingId: b.id,
      );
      notify();
      return bookings[b.id]!;
    }
    final paid = _finalizePaid(b.copyWith(paidAmount: totalMasuk), now);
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

  /// Lunas penuh: kunci status, buat payout.
  Booking _finalizePaid(Booking b, DateTime now) {
    final paid = b.copyWith(
      status: BookingStatus.paid,
      paidAt: now,
      cancelDeadline: BookingRules.cancelDeadline(b.startsAt),
      paymentPausedRemainingSeconds: null,
      topupAmount: null,
    );
    bookings[b.id] = paid;
    _createPayout(paid);
    return paid;
  }

  /// Admin menerbitkan QRIS dinamis untuk sisa tagihan.
  Booking issueTopupQris({required String adminId, required String bookingId}) {
    _requireRole(adminId, UserRole.admin);
    final b = booking(bookingId);
    if (b.status != BookingStatus.partiallyPaid) {
      _fail('invalid_status', 'Booking ini tidak sedang dibayar sebagian.');
    }
    final now = clockNow;
    final r = b.copyWith(
      topupAmount: b.totalAmount - b.paidAmount,
      paymentDeadline: now.add(
        const Duration(hours: BookingPolicy.settleWindowHours),
      ),
    );
    bookings[b.id] = r;
    _log(adminId, 'issue_topup_qris', 'bookings', b.id, '${r.topupAmount}');
    _notify(
      NotificationType.topupIssued,
      b.renterId,
      'Tagihan sisa ${b.code}',
      'Bayar sisa ${_rp(r.topupAmount!)} lewat QRIS di detail booking sebelum batas waktu.',
      bookingId: b.id,
    );
    notify();
    return r;
  }

  /// Admin salah mengisi nominal: koreksi selama booking belum lunas penuh.
  Booking correctPaymentAmount({
    required String adminId,
    required String paymentId,
    required int amount,
    String? note,
  }) {
    _requireRole(adminId, UserRole.admin);
    final p =
        payments[paymentId] ??
        (throw const RuleViolation(
          'payment_not_found',
          'Pembayaran tidak ditemukan.',
        ));
    final b = booking(p.bookingId);
    if (p.status != PaymentStatus.valid ||
        b.status != BookingStatus.partiallyPaid) {
      _fail(
        'invalid_status',
        'Nominal hanya bisa dikoreksi saat dibayar sebagian.',
      );
    }
    final lain = b.paidAmount - (p.confirmedAmount ?? 0);
    if (amount <= 0 || lain + amount > b.totalAmount) {
      _fail('invalid_amount', 'Nominal tidak valid.');
    }
    payments[p.id] = p.copyWith(confirmedAmount: amount);
    _log(
      adminId,
      'correct_payment_amount',
      'payments',
      p.id,
      '${note ?? ''} $amount',
    );
    final total = lain + amount;
    final now = clockNow;
    if (total >= b.totalAmount) {
      final paid = _finalizePaid(b.copyWith(paidAmount: total), now);
      notify();
      return paid;
    }
    bookings[b.id] = b.copyWith(paidAmount: total, topupAmount: null);
    _notify(
      NotificationType.paymentPartial,
      b.renterId,
      'Nominal ${b.code} dikoreksi',
      'Total masuk ${_rp(total)}, sisa ${_rp(b.totalAmount - total)}.',
      bookingId: b.id,
    );
    notify();
    return bookings[b.id]!;
  }

  void _createPayout(Booking b) {
    final partner = profiles[_partnerOf(b)];
    final acc = partner?.payoutAccount;
    if (!_hasAccount(acc)) {
      _fail('partner_no_account', 'Mitra belum mengisi rekening pencairan.');
    }
    final id = _id('payout');
    payouts[id] = Payout(
      id: id,
      bookingId: b.id,
      partnerId: _partnerOf(b),
      gross: b.price.gross,
      partnerFee: b.price.partnerFee,
      net: b.price.net,
      readyAt: BookingRules.payoutReadyAt(b.endsAt),
      recipientBank: acc?.bank ?? '',
      recipientAccountNumber: acc?.accountNumber ?? '',
      recipientAccountName: acc?.accountName ?? '',
    );
  }

  /// Rekening pencairan diganti: payout yang sudah ada tetap ke rekening lama
  /// (terkunci saat lunas); hanya booking berikutnya yang memakai rekening baru.
  void payoutAccountChanged(
    String partnerId,
    BankAccount a, {
    BankAccount? lama,
  }) {
    (payoutAccountChanges[partnerId] ??= []).add(
      PayoutAccountChange(
        id: 'pac-$partnerId-${payoutAccountChanges[partnerId]?.length ?? 0}',
        changedAt: clockNow,
        lama: lama,
        baru: a,
      ),
    );
    _notify(
      NotificationType.recipientCorrected,
      partnerId,
      'Rekening pencairan diganti',
      'Rekening baru ${a.masked} berlaku untuk booking berikutnya. '
          'Pencairan yang sudah berjalan tetap ke rekening lama.',
    );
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
    final wasPaid = b.paidAmount > 0;
    RefundDecision decision;
    if (by == CancelledBy.renter) {
      decision = BookingRules.renterCancel(
        status: b.status,
        price: b.price,
        now: now,
        startsAt: b.startsAt,
        paidAmount: b.paidAmount,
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
      decision = BookingRules.fullRefund(
        status: b.status,
        price: b.price,
        paidAmount: b.paidAmount,
      );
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
      topupAmount: null,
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
    if ((c.refundAccountNumber ?? '').isNotEmpty) {
      _fail(
        'refund_account_locked',
        'Rekening refund sudah diisi dan tidak bisa diubah. Hubungi Bantuan bila salah.',
      );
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
    int? damages,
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
    if (damages != null &&
        (role != UserRole.partner ||
            damages <= 0 ||
            damages > BookingPolicy.maxDamages)) {
      _fail(
        'invalid_amount',
        'Ganti rugi 1–${rupiah(BookingPolicy.maxDamages)} (hanya laporan mitra).',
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
      damagesRequested: damages,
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
    if (role == UserRole.partner) {
      _notify(
        NotificationType.disputeOpened,
        b.renterId,
        'Mitra melaporkan masalah ${b.code}',
        'Kamu bisa menanggapi satu kali dalam ${BookingPolicy.disputePartnerRespondHours} jam. Admin memutuskan setelahnya.',
        bookingId: b.id,
      );
    }
    _notifyAdmins(
      NotificationType.disputeOpened,
      'Sengketa baru ${b.code}',
      '${role == UserRole.renter ? 'Penyewa' : 'Mitra'} melapor. Mitra punya ${BookingPolicy.disputePartnerRespondHours} jam untuk menanggapi.',
      bookingId: b.id,
    );
    return d;
  }

  /// Tanggapan satu kali dari pihak lawan: mitra untuk laporan penyewa,
  /// penyewa untuk laporan mitra. [responderId] = mitra atau penyewa.
  Dispute respondDispute({
    required String responderId,
    required String disputeId,
    required String response,
    required List<String> evidencePaths,
  }) {
    final d =
        disputes[disputeId] ??
        (throw const RuleViolation('not_found', 'Laporan tidak ditemukan.'));
    final b = booking(d.bookingId);
    final renterReport = d.reporterRole == UserRole.renter;
    if (renterReport) {
      _requireRole(responderId, UserRole.partner);
      if (_partnerOf(b) != responderId) {
        _fail('forbidden', 'Bukan booking tempatmu.');
      }
    } else {
      _requireRole(responderId, UserRole.renter);
      if (b.renterId != responderId) _fail('forbidden', 'Bukan bookingmu.');
    }
    if (d.status != DisputeStatus.open) {
      _fail('already_processed', 'Laporan sudah diputuskan.');
    }
    if ((renterReport ? d.partnerRespondedAt : d.renterRespondedAt) != null) {
      _fail('already_responded', 'Tanggapan hanya bisa dikirim sekali.');
    }
    if (clockNow.isAfter(d.partnerDeadline)) {
      _fail('respond_overdue', 'Batas waktu menanggapi sudah lewat.');
    }
    if (response.trim().length < 5) {
      _fail('description_required', 'Tulis tanggapanmu.');
    }
    final u = renterReport
        ? d.copyWith(
            partnerResponse: response.trim(),
            partnerEvidencePaths: evidencePaths,
            partnerRespondedAt: clockNow,
          )
        : d.copyWith(
            renterResponse: response.trim(),
            renterEvidencePaths: evidencePaths,
            renterRespondedAt: clockNow,
          );
    disputes[d.id] = u;
    _notifyAdmins(
      NotificationType.disputeResponded,
      'Tanggapan masuk ${b.code}',
      'Sengketa siap diputuskan.',
      bookingId: b.id,
    );
    notify();
    return u;
  }

  Dispute resolveDispute({
    required String adminId,
    required String disputeId,
    required DisputeOutcome outcome,
    int? partialRefund,
    String? note,
    int? damages,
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
    if ((renterReport ? d.partnerRespondedAt : d.renterRespondedAt) == null &&
        !clockNow.isAfter(d.partnerDeadline)) {
      _fail(
        'await_response',
        'Tunggu tanggapan pihak lawan atau tenggat 24 jam lewat.',
      );
    }
    final allowed = renterReport
        ? {
            DisputeOutcome.release,
            DisputeOutcome.fullRefund,
            DisputeOutcome.partialRefund,
          }
        : {
            DisputeOutcome.noted,
            DisputeOutcome.warning,
            DisputeOutcome.damages,
          };
    if (!allowed.contains(outcome)) {
      _fail('invalid_outcome', 'Keputusan tidak sesuai jenis laporan.');
    }
    if (outcome == DisputeOutcome.damages &&
        ((damages ?? 0) <= 0 ||
            damages! > (d.damagesRequested ?? BookingPolicy.maxDamages))) {
      _fail(
        'invalid_amount',
        'Ganti rugi harus 1–${d.damagesRequested ?? BookingPolicy.maxDamages}.',
      );
    }
    // Dengan voucher, bagian mitra bisa lebih besar dari uang penyewa.
    final maksRefund = b.price.net < b.price.total
        ? b.price.net
        : b.price.total;
    if (outcome == DisputeOutcome.partialRefund &&
        ((partialRefund ?? 0) <= 0 || (partialRefund ?? 0) > maksRefund)) {
      _fail('invalid_amount', 'Nominal refund sebagian harus 1–$maksRefund.');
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
      _notify(
        NotificationType.refundAccountNeeded,
        b.renterId,
        'Isi rekening refund ${b.code}',
        'Refund ${_rp(split.refundToRenter)} disetujui. Isi rekening tujuan di detail booking agar admin bisa mentransfer.',
        bookingId: b.id,
      );
    }
    if (outcome == DisputeOutcome.warning ||
        outcome == DisputeOutcome.damages) {
      _warnRenter(
        b,
        d.id,
        outcome == DisputeOutcome.warning
            ? RenterWarningReason.reportWarning
            : RenterWarningReason.damagesOrdered,
      );
      _notify(
        NotificationType.renterWarning,
        b.renterId,
        'Peringatan untuk akunmu',
        'Laporan mitra untuk ${b.code} dinyatakan benar oleh admin.',
        bookingId: b.id,
      );
    }
    if (outcome == DisputeOutcome.damages) {
      _notify(
        NotificationType.damageClaim,
        b.renterId,
        'Ganti rugi ${b.code}',
        'Bayar ${_rp(damages!)} lewat QRIS di detail booking dalam ${BookingPolicy.damagesPayDays} hari.',
        bookingId: b.id,
      );
    }
    BankAccount? penerima;
    if (outcome == DisputeOutcome.damages) {
      penerima = profiles[_partnerOf(b)]?.payoutAccount;
      if (!_hasAccount(penerima)) {
        _fail('partner_no_account', 'Mitra belum mengisi rekening pencairan.');
      }
    }
    final u = d.copyWith(
      damagesRecipientBank: penerima?.bank,
      damagesRecipientAccountNumber: penerima?.accountNumber,
      damagesRecipientAccountName: penerima?.accountName,
      damagesQrisVersionId: outcome == DisputeOutcome.damages
          ? activeQrisVersion()
          : null,
      damagesAmount: outcome == DisputeOutcome.damages ? damages : null,
      damagesDueAt: outcome == DisputeOutcome.damages
          ? now.add(const Duration(days: BookingPolicy.damagesPayDays))
          : null,
      status: DisputeStatus.resolved,
      outcome: outcome,
      partialRefundAmount: partialRefund,
      adminNote: note,
      adminId: adminId,
      resolvedAt: now,
    );
    disputes[d.id] = u;
    _log(adminId, 'resolve_dispute', 'disputes', d.id, outcome.wire);
    for (final to in {
      d.reporterId,
      renterReport ? _partnerOf(b) : b.renterId,
    }) {
      _notify(
        NotificationType.disputeResolved,
        to,
        'Laporan ${b.code} diputuskan',
        'Keputusan admin: ${outcome.label}. Keputusan bersifat final.',
        bookingId: b.id,
      );
    }
    notify();
    return u;
  }

  // ===== Peringatan & ganti rugi penyewa =====

  void _warnRenter(Booking b, String? disputeId, RenterWarningReason reason) {
    final id = _id('warning');
    renterWarnings[id] = RenterWarning(
      id: id,
      renterId: b.renterId,
      bookingId: b.id,
      disputeId: disputeId,
      reason: reason,
      createdAt: clockNow,
    );
  }

  int renterWarningCount(String renterId) =>
      renterWarnings.values.where((w) => w.renterId == renterId).length;

  /// Penyewa diblokir booking baru: ada ganti rugi menunggak lewat tenggat.
  bool renterBlocked(String renterId) => disputes.values.any(
    (d) => d.blocksRenter && booking(d.bookingId).renterId == renterId,
  );

  Dispute _damagesDispute(String disputeId) {
    final d =
        disputes[disputeId] ??
        (throw const RuleViolation('not_found', 'Sengketa tidak ditemukan.'));
    if (!d.hasDamages) _fail('invalid_status', 'Tidak ada ganti rugi.');
    return d;
  }

  Payment submitDamagesProof({
    required String renterId,
    required String disputeId,
    required Uint8List bytes,
    required String senderBank,
    required String senderAccountName,
  }) {
    final d = _damagesDispute(disputeId);
    final b = booking(d.bookingId);
    if (b.renterId != renterId) _fail('forbidden', 'Bukan bookingmu.');
    if (d.damagesSettled) _fail('invalid_status', 'Ganti rugi sudah selesai.');
    if (payments.values.any(
      (p) => p.disputeId == d.id && p.status == PaymentStatus.pending,
    )) {
      _fail('already_processed', 'Bukti sebelumnya masih diperiksa admin.');
    }
    if (senderAccountName.trim().length < 3) {
      _fail('sender_name_required', 'Isi nama pemilik rekening pengirim.');
    }
    if (senderBank.trim().isEmpty) {
      _fail('sender_bank_required', 'Pilih bank atau e-wallet pengirim.');
    }
    if (bytes.isEmpty) _fail('proof_required', 'Unggah bukti transfer.');
    final hash = sha256.convert(bytes).toString();
    if (payments.values.any(
      (p) => p.proofHash == hash && p.status != PaymentStatus.rejected,
    )) {
      _fail(
        'duplicate_proof',
        'Bukti ini sudah dipakai untuk pembayaran lain.',
      );
    }
    final id = _id('payment');
    final path = 'payment-proofs/$renterId/${d.id}-$id.jpg';
    photoStore.putAt(path, bytes);
    final p = Payment(
      id: id,
      bookingId: b.id,
      disputeId: d.id,
      proofPath: path,
      proofHash: hash,
      senderBank: senderBank,
      senderAccountName: senderAccountName.trim(),
      uploadedAt: clockNow,
      qrisVersionId: d.damagesQrisVersionId,
    );
    payments[id] = p;
    _notifyAdmins(
      NotificationType.damageClaim,
      'Bukti ganti rugi ${b.code}',
      'Verifikasi pembayaran ganti rugi.',
      bookingId: b.id,
    );
    notify();
    return p;
  }

  Dispute verifyDamagesPayment({
    required String adminId,
    required String paymentId,
    required bool accept,
    String? rejectReason,
    int? amount,
  }) {
    _requireRole(adminId, UserRole.admin);
    final p = payments[paymentId];
    if (p == null || p.disputeId == null) {
      _fail('payment_not_found', 'Pembayaran tidak ditemukan.');
    }
    if (p.status != PaymentStatus.pending) {
      _fail('already_processed', 'Pembayaran sudah diproses.');
    }
    var d = _damagesDispute(p.disputeId!);
    final b = booking(d.bookingId);
    if (accept) {
      if (amount == null || amount <= 0) {
        _fail('amount_required', 'Isi nominal yang masuk.');
      }
      if (amount > d.damagesRemaining) {
        _fail('invalid_amount', 'Nominal melebihi sisa ganti rugi.');
      }
      payments[p.id] = p.copyWith(
        status: PaymentStatus.valid,
        confirmedAmount: amount,
        adminId: adminId,
        verifiedAt: clockNow,
      );
      d = d.copyWith(damagesPaid: d.damagesPaid + amount);
      disputes[d.id] = d;
      _log(adminId, 'accept_damages', 'payments', p.id, '$amount');
      final lunas = d.damagesRemaining <= 0;
      _notify(
        NotificationType.damageClaim,
        b.renterId,
        lunas ? 'Ganti rugi lunas' : 'Ganti rugi baru sebagian',
        lunas
            ? 'Terima kasih. Dana diteruskan ke mitra.'
            : 'Sisa ${_rp(d.damagesRemaining)}. Unggah bukti pelunasan.',
        bookingId: b.id,
      );
    } else {
      if ((rejectReason ?? '').trim().isEmpty) {
        _fail('reason_required', 'Pilih atau tulis alasan.');
      }
      payments[p.id] = p.copyWith(
        status: PaymentStatus.rejected,
        rejectReason: rejectReason!.trim(),
        adminId: adminId,
        verifiedAt: clockNow,
      );
      _log(adminId, 'reject_damages', 'payments', p.id, rejectReason);
      _notify(
        NotificationType.proofRejected,
        b.renterId,
        'Bukti ganti rugi ditolak',
        rejectReason.trim(),
        bookingId: b.id,
      );
    }
    notify();
    return d;
  }

  Dispute forwardDamages({
    required String adminId,
    required String disputeId,
    required String reference,
  }) {
    _requireRole(adminId, UserRole.admin);
    var d = _damagesDispute(disputeId);
    if (d.damagesRemaining > 0) {
      _fail('invalid_status', 'Ganti rugi belum lunas.');
    }
    if (d.damagesForwardedAt != null) {
      _fail('already_processed', 'Sudah diteruskan.');
    }
    if (reference.trim().length < 4) {
      _fail('reference_required', 'Isi referensi transfer.');
    }
    d = d.copyWith(
      damagesForwardedAt: clockNow,
      damagesForwardReference: reference.trim(),
    );
    disputes[d.id] = d;
    final b = booking(d.bookingId);
    _log(adminId, 'forward_damages', 'disputes', d.id, reference);
    _notify(
      NotificationType.damageClaim,
      _partnerOf(b),
      'Ganti rugi diteruskan',
      '${_rp(d.damagesAmount!)} untuk ${b.code} sudah ditransfer ke rekeningmu (tanpa fee).',
      bookingId: b.id,
    );
    notify();
    return d;
  }

  Dispute waiveDamages({
    required String adminId,
    required String disputeId,
    required String reason,
  }) {
    _requireRole(adminId, UserRole.admin);
    var d = _damagesDispute(disputeId);
    if (d.damagesSettled) _fail('invalid_status', 'Ganti rugi sudah selesai.');
    if (reason.trim().isEmpty) _fail('reason_required', 'Isi alasan.');
    d = d.copyWith(
      damagesWaivedAt: clockNow,
      damagesWaiveReason: reason.trim(),
    );
    disputes[d.id] = d;
    final b = booking(d.bookingId);
    _log(adminId, 'waive_damages', 'disputes', d.id, reason);
    _notify(
      NotificationType.damageClaim,
      b.renterId,
      'Ganti rugi dibebaskan',
      'Admin membebaskan ganti rugi ${b.code}. Akunmu bisa booking lagi.',
      bookingId: b.id,
    );
    notify();
    return d;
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
    _installQris(emv, merchantName, nmid);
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

  // ===== Aksi admin QRIS: pindahkan / batalkan =====

  static const _dipindah = {
    BookingStatus.pendingConfirmation,
    BookingStatus.awaitingPayment,
    BookingStatus.partiallyPaid,
  };

  String _qrisAktifAtauGagal() =>
      activeQrisVersion() ??
      _fail('qris_unavailable', 'QRIS belum tersedia. Pasang QRIS dulu.');

  Booking moveBookingQris({
    required String adminId,
    required String bookingId,
    required String reason,
  }) {
    _requireRole(adminId, UserRole.admin);
    if (reason.trim().isEmpty) _fail('reason_required', 'Isi alasan.');
    final cur = _qrisAktifAtauGagal();
    final b = booking(bookingId);
    if (!_dipindah.contains(b.status)) {
      _fail('invalid_status', 'Booking ini tidak bisa dipindah ke QRIS baru.');
    }
    if ((b.qrisVersionId ?? cur) == cur) {
      _fail('already_processed', 'Booking sudah memakai QRIS aktif.');
    }
    final u = b.copyWith(qrisVersionId: cur);
    bookings[b.id] = u;
    _log(adminId, 'move_booking_qris', 'bookings', b.id, reason.trim());
    _notify(
      NotificationType.qrisChanged,
      b.renterId,
      'QRIS pembayaran ${b.code} berubah',
      'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ${reason.trim()}',
      bookingId: b.id,
    );
    notify();
    return u;
  }

  Dispute moveDamagesQris({
    required String adminId,
    required String disputeId,
    required String reason,
  }) {
    _requireRole(adminId, UserRole.admin);
    if (reason.trim().isEmpty) _fail('reason_required', 'Isi alasan.');
    final cur = _qrisAktifAtauGagal();
    final d = _damagesDispute(disputeId);
    if (d.damagesSettled) _fail('invalid_status', 'Ganti rugi sudah selesai.');
    if ((d.damagesQrisVersionId ?? cur) == cur) {
      _fail('already_processed', 'Sudah memakai QRIS aktif.');
    }
    final u = d.copyWith(damagesQrisVersionId: cur);
    disputes[d.id] = u;
    final b = booking(d.bookingId);
    _log(adminId, 'move_damages_qris', 'disputes', d.id, reason.trim());
    _notify(
      NotificationType.qrisChanged,
      b.renterId,
      'QRIS ganti rugi ${b.code} berubah',
      'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ${reason.trim()}',
      bookingId: b.id,
    );
    notify();
    return u;
  }

  /// Semua transaksi berjalan di versi [versionId] pindah ke QRIS aktif.
  int moveQrisBulk({
    required String adminId,
    required String versionId,
    required String reason,
  }) {
    _requireRole(adminId, UserRole.admin);
    if (reason.trim().isEmpty) _fail('reason_required', 'Isi alasan.');
    final cur = _qrisAktifAtauGagal();
    if (versionId == cur) {
      _fail('already_processed', 'Versi ini adalah QRIS aktif.');
    }
    var n = 0;
    for (final b in bookings.values.toList()) {
      if (b.qrisVersionId == versionId && _dipindah.contains(b.status)) {
        bookings[b.id] = b.copyWith(qrisVersionId: cur);
        _notify(
          NotificationType.qrisChanged,
          b.renterId,
          'QRIS pembayaran ${b.code} berubah',
          'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ${reason.trim()}',
          bookingId: b.id,
        );
        n++;
      }
    }
    for (final d in disputes.values.toList()) {
      if (d.damagesQrisVersionId == versionId &&
          d.hasDamages &&
          !d.damagesSettled) {
        disputes[d.id] = d.copyWith(damagesQrisVersionId: cur);
        final b = booking(d.bookingId);
        _notify(
          NotificationType.qrisChanged,
          b.renterId,
          'QRIS ganti rugi ${b.code} berubah',
          'Pindai ulang kode QRIS terbaru di detail booking sebelum membayar. ${reason.trim()}',
          bookingId: b.id,
        );
        n++;
      }
    }
    _log(
      adminId,
      'move_qris_bulk',
      'qris_versions',
      versionId,
      '${reason.trim()} ($n)',
    );
    notify();
    return n;
  }

  /// Batalkan booking belum bayar di versi [versionId]. Yang sudah ada uang/bukti
  /// dilewati (butuh refund: tombol batal biasa).
  ({int cancelled, int skipped}) cancelBookingsByQris({
    required String adminId,
    required String versionId,
    required String reason,
  }) {
    _requireRole(adminId, UserRole.admin);
    if (reason.trim().isEmpty) _fail('reason_required', 'Isi alasan.');
    var cancelled = 0;
    for (final b in bookings.values.toList()) {
      if (b.qrisVersionId == versionId &&
          b.paidAmount == 0 &&
          (b.status == BookingStatus.pendingConfirmation ||
              b.status == BookingStatus.awaitingPayment)) {
        cancelBooking(actorId: adminId, bookingId: b.id, reason: reason.trim());
        cancelled++;
      }
    }
    final skipped = bookings.values
        .where(
          (b) =>
              b.qrisVersionId == versionId &&
              (b.status == BookingStatus.awaitingVerification ||
                  b.status == BookingStatus.partiallyPaid),
        )
        .length;
    _log(
      adminId,
      'cancel_bookings_by_qris',
      'qris_versions',
      versionId,
      '${reason.trim()} ($cancelled dibatalkan, $skipped dilewati)',
    );
    notify();
    return (cancelled: cancelled, skipped: skipped);
  }

  // ===== Koreksi rekening tujuan (admin, wajib bukti thread Bantuan) =====

  RecipientCorrection correctRecipient({
    required String adminId,
    required RecipientKind kind,
    required String itemId,
    required String? threadId,
    required BankAccount account,
    required String reason,
  }) {
    _requireRole(adminId, UserRole.admin);
    if (!_hasAccount(account)) {
      _fail(
        'recipient_account_invalid',
        'Isi bank, nomor (min. 8 angka), dan nama.',
      );
    }
    if (reason.trim().isEmpty) _fail('reason_required', 'Isi alasan koreksi.');
    final String owner;
    final DateTime since;
    final String bookingId;
    final String? ob, on, oa;
    switch (kind) {
      case RecipientKind.payout:
        final p =
            payouts[itemId] ??
            _fail('invalid_status', 'Pencairan tidak ditemukan.');
        if (p.status != PayoutStatus.held && p.status != PayoutStatus.ready) {
          _fail('invalid_status', 'Pencairan sudah final.');
        }
        final b = booking(p.bookingId);
        owner = p.partnerId;
        since = b.paidAt ?? b.createdAt;
        bookingId = b.id;
        ob = p.recipientBank;
        on = p.recipientAccountNumber;
        oa = p.recipientAccountName;
      case RecipientKind.refund:
        final c =
            cancellations[itemId] ??
            _fail('invalid_status', 'Refund tidak ditemukan.');
        if (c.status != RefundStatus.processing) {
          _fail('invalid_status', 'Refund sudah selesai.');
        }
        final b = booking(c.bookingId);
        owner = b.renterId;
        since = c.requestedAt;
        bookingId = b.id;
        ob = c.refundBank;
        on = c.refundAccountNumber;
        oa = c.refundAccountName;
      case RecipientKind.damages:
        final d = _damagesDispute(itemId);
        if (d.damagesForwardedAt != null) {
          _fail('invalid_status', 'Ganti rugi sudah diteruskan.');
        }
        final b = booking(d.bookingId);
        owner = _partnerOf(b);
        since = d.resolvedAt ?? d.openedAt;
        bookingId = b.id;
        ob = d.damagesRecipientBank;
        on = d.damagesRecipientAccountNumber;
        oa = d.damagesRecipientAccountName;
    }
    final thread = threadId == null ? null : supportThreads[threadId];
    final evidence =
        thread != null &&
        thread.userId == owner &&
        thread.messages.any((m) => !m.fromAdmin && m.createdAt.isAfter(since));
    if (!evidence) {
      _fail(
        'correction_evidence_required',
        'Pilih thread Bantuan milik pemilik yang berisi pesannya sesudah transaksi ini.',
      );
    }
    switch (kind) {
      case RecipientKind.payout:
        payouts[itemId] = payouts[itemId]!.copyWith(
          recipientBank: account.bank.trim(),
          recipientAccountNumber: account.accountNumber!,
          recipientAccountName: account.accountName.trim(),
        );
      case RecipientKind.refund:
        cancellations[itemId] = cancellations[itemId]!.copyWith(
          refundBank: account.bank.trim(),
          refundAccountNumber: account.accountNumber,
          refundAccountName: account.accountName.trim(),
        );
      case RecipientKind.damages:
        disputes[itemId] = disputes[itemId]!.copyWith(
          damagesRecipientBank: account.bank.trim(),
          damagesRecipientAccountNumber: account.accountNumber,
          damagesRecipientAccountName: account.accountName.trim(),
        );
    }
    final id = _id('correction');
    final row = RecipientCorrection(
      id: id,
      kind: kind,
      itemId: itemId,
      bookingId: bookingId,
      ownerId: owner,
      threadId: thread.id,
      lastMessageId: thread.messages.last.id,
      oldBank: ob,
      oldAccountNumber: on,
      oldAccountName: oa,
      newBank: account.bank.trim(),
      newAccountNumber: account.accountNumber!,
      newAccountName: account.accountName.trim(),
      reason: reason.trim(),
      adminId: adminId,
      createdAt: clockNow,
    );
    recipientCorrections[id] = row;
    final code = booking(bookingId).code;
    _log(
      adminId,
      'correct_recipient',
      'recipient_corrections',
      id,
      '${kind.name} $code: ${reason.trim()}',
    );
    _notify(
      NotificationType.recipientCorrected,
      owner,
      'Rekening $code dikoreksi admin',
      'Rekening tujuan diubah ke ${account.masked}. Alasan: ${reason.trim()}. '
          'Bukan kamu yang meminta? Hubungi Bantuan segera.',
      bookingId: bookingId,
    );
    notify();
    return row;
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
    if (approve && !_hasAccount(profiles[v.partnerId]?.payoutAccount)) {
      _fail('partner_no_account', 'Mitra belum mengisi rekening pencairan.');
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
    _recomputeRating(b.venueId);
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
    ratings[bookingId] = hidden
        ? r.copyWith(hiddenAt: clockNow, hiddenReason: reason!.trim())
        : r.copyWith(hiddenAt: null, hiddenReason: null);
    _recomputeRating(booking(bookingId).venueId);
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
    for (final d in disputes.values.toList()) {
      final b = booking(d.bookingId);
      if (d.hasDamages &&
          !d.damagesSettled &&
          d.damagesOverdueAt == null &&
          d.damagesDueAt != null &&
          now.isAfter(d.damagesDueAt!) &&
          // Bukti yang menunggu verifikasi admin: penyewa sudah membayar.
          !payments.values.any(
            (p) => p.disputeId == d.id && p.status == PaymentStatus.pending,
          )) {
        disputes[d.id] = d.copyWith(damagesOverdueAt: now);
        _warnRenter(b, d.id, RenterWarningReason.damagesUnpaid);
        _notify(
          NotificationType.renterWarning,
          b.renterId,
          'Ganti rugi belum dibayar',
          'Tenggat ${BookingPolicy.damagesPayDays} hari lewat. Kamu tak bisa booking baru sampai ganti rugi dibayar.',
          bookingId: b.id,
        );
        _notifyAdmins(
          NotificationType.damageClaim,
          'Ganti rugi menunggak ${b.code}',
          'Penyewa diblokir dari booking baru sampai membayar atau dibebaskan.',
          bookingId: b.id,
        );
      }
      if (d.status == DisputeStatus.open &&
          !d.respondOverdue &&
          (d.reporterRole == UserRole.renter
                  ? d.partnerRespondedAt
                  : d.renterRespondedAt) ==
              null &&
          now.isAfter(d.partnerDeadline)) {
        disputes[d.id] = d.copyWith(respondOverdue: true);
        final code = b.code;
        _notifyAdmins(
          NotificationType.disputeOverdue,
          '${d.reporterRole == UserRole.renter ? 'Mitra' : 'Penyewa'} tidak menanggapi $code',
          'Tenggat 24 jam lewat. Sengketa bisa diputuskan sekarang.',
          bookingId: d.bookingId,
        );
      }
    }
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
        case BookingStatus.partiallyPaid:
          final d = b.paymentDeadline;
          if (d != null && now.isAfter(d)) {
            // Pelunasan lewat batas: batal otomatis, uang yang masuk dikembalikan.
            final refund = (b.paidAmount - BookingPolicy.serviceFee).clamp(
              0,
              b.paidAmount,
            );
            bookings[b.id] = b.copyWith(
              status: BookingStatus.cancelled,
              cancelledBy: CancelledBy.admin,
              cancelReason: 'Pelunasan melewati batas waktu',
              cancelledAt: now,
              topupAmount: null,
            );
            final cid = _id('cancellation');
            cancellations[cid] = Cancellation(
              id: cid,
              bookingId: b.id,
              cancelledBy: CancelledBy.admin,
              refundAmount: refund,
              requestedAt: now,
              reason: 'Pelunasan melewati batas waktu',
              status: refund > 0 ? RefundStatus.processing : RefundStatus.done,
              completedAt: refund > 0 ? null : now,
            );
            _notify(
              NotificationType.paymentExpired,
              b.renterId,
              'Booking ${b.code} dibatalkan',
              refund > 0
                  ? 'Pelunasan melewati batas. ${_rp(refund)} dikembalikan; isi rekening refund di detail booking.'
                  : 'Pelunasan melewati batas waktu.',
              bookingId: b.id,
            );
            _notify(
              NotificationType.paymentExpired,
              partnerId,
              'Booking ${b.code} dibatalkan',
              'Penyewa tidak melunasi tepat waktu. Slot dibuka kembali.',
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

  /// Rata-rata & jumlah ulasan tempat dari ulasan yang tampil (cermin trigger SQL).
  void recomputeAllRatings() {
    for (final id in venues.keys.toList()) {
      _recomputeRating(id);
    }
  }

  void _recomputeRating(String venueId) {
    final vals = [
      for (final e in ratings.entries)
        if (e.value.hiddenAt == null && booking(e.key).venueId == venueId)
          e.value.value,
    ];
    final v = venueOf(venueId);
    putVenue(
      v.copyWith(
        rating: vals.isEmpty
            ? 0
            : (vals.reduce((a, b) => a + b) / vals.length * 10).round() / 10,
        ratingCount: vals.length,
      ),
    );
  }

  /// Pengajuan tempat baru dan data referensi untuk seed.
  void putVenue(Venue v) => venues[v.id] = v;
}

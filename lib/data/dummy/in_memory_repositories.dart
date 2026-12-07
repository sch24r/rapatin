import 'dart:async';

import '../../core/errors.dart';
import '../../core/qris/qris_codec.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../repositories/repositories.dart';
import 'in_memory_backend.dart';
import 'ids.dart';

/// Implementasi repository di atas [InMemoryBackend]. Semua peran memakai
/// backend yang sama, jadi aksi satu peran langsung terlihat peran lain.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository(this._db, {this.latency = Duration.zero});

  final _listeners = <void Function()>[];

  @override
  void addListener(void Function() listener) => _listeners.add(listener);

  @override
  void removeListener(void Function() listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final l in [..._listeners]) {
      l();
    }
  }

  final InMemoryBackend _db;
  final Duration latency;
  Profile? _user;

  @override
  Profile? get currentUser => _user;

  @override
  String? get demoHint =>
      'Akun demo (kata sandi rapatin-demo): penyewa1@rapatin.id, '
      'mitra1@rapatin.id, admin@rapatin.id';

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<Profile> signIn({
    required String email,
    required String password,
  }) async {
    await _wait();
    final e = email.trim().toLowerCase();
    final stored = _db.passwords[e];
    final p = _db.profiles.values
        .where((x) => x.email.toLowerCase() == e)
        .firstOrNull;
    if (stored == null || stored != password || p == null) {
      throw const RuleViolation(
        'invalid_credentials',
        'Email atau kata sandi salah.',
      );
    }
    _user = p;
    notifyListeners();
    return p;
  }

  @override
  Future<Profile> signUp({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    String? phone,
    String? campus,
  }) async {
    await _wait();
    if (role == UserRole.admin) {
      throw const RuleViolation('forbidden', 'Akun admin dibuat manual.');
    }
    final e = email.trim().toLowerCase();
    if (_db.passwords.containsKey(e)) {
      throw const RuleViolation('email_taken', 'Email sudah terdaftar.');
    }
    if (password.length < 8) {
      throw const RuleViolation(
        'weak_password',
        'Kata sandi minimal 8 karakter.',
      );
    }
    final id = Ids.of('profile', 100 + _db.profiles.length);
    final p = Profile(
      id: id,
      role: role,
      name: name.trim(),
      email: e,
      phone: phone,
      campus: campus,
      createdAt: _db.clockNow,
    );
    _db.profiles[id] = p;
    _db.passwords[e] = password;
    _user = p;
    notifyListeners();
    return p;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    notifyListeners();
  }

  @override
  Future<Profile> updateProfile(Profile profile) async {
    await _wait();
    final cur = _user;
    if (cur == null || cur.id != profile.id) {
      throw const RuleViolation('forbidden', 'Tidak diizinkan.');
    }
    // Peran tidak boleh berubah (trigger `profiles_role_immutable`).
    final u = profile.copyWith(role: cur.role, email: cur.email);
    _db.profiles[u.id] = u;
    _user = u;
    _db.notify();
    notifyListeners();
    return u;
  }

  @override
  Future<Profile> updatePayoutAccount(BankAccount account) async {
    final cur = _user;
    if (cur == null || cur.role != UserRole.partner) {
      throw const RuleViolation('forbidden', 'Hanya mitra.');
    }
    if ((account.accountNumber ?? '').length < 8 ||
        account.accountName.trim().length < 3 ||
        account.bank.isEmpty) {
      throw const RuleViolation(
        'payout_account_invalid',
        'Lengkapi bank, nomor rekening, dan nama pemilik rekening.',
      );
    }
    return updateProfile(cur.copyWith(payoutAccount: account));
  }
}

String _uid(InMemoryAuthRepository auth) =>
    auth.currentUser?.id ??
    (throw const RuleViolation('unauthenticated', 'Silakan masuk.'));

class InMemoryOrganizationRepository implements OrganizationRepository {
  InMemoryOrganizationRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Future<List<Organization>> mine() async =>
      _db.organizations.values.where((o) => o.ownerId == _uid(_auth)).toList();

  @override
  Future<Organization> save(Organization o) async {
    final id = o.id.isEmpty
        ? Ids.of('organization', 100 + _db.organizations.length)
        : o.id;
    final u = o.copyWith(id: id, ownerId: _uid(_auth));
    _db.organizations[id] = u;
    _db.notify();
    return u;
  }

  @override
  Future<void> delete(String id) async {
    _db.organizations.remove(id);
    _db.notify();
  }
}

class InMemoryVenueRepository implements VenueRepository {
  InMemoryVenueRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;
  var _seq = 0;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<List<Venue>> listVerified() async => _db.venues.values
      .where((v) => v.verification == VerificationStatus.verified)
      .toList();

  @override
  Future<Venue> byId(String id) async => _db.venueOf(id);

  @override
  Future<Venue?> mine(String partnerId) async =>
      _db.venues.values.where((v) => v.partnerId == partnerId).firstOrNull;

  @override
  Future<Venue> save(Venue venue, {VenueContact? contact}) async {
    final uid = _uid(_auth);
    if (_auth.currentUser?.role != UserRole.partner) {
      throw const RuleViolation('forbidden', 'Hanya mitra.');
    }
    final existing = _db.venues[venue.id];
    final id = venue.id.isEmpty
        ? Ids.of('venue', 100 + _db.venues.length)
        : venue.id;
    var u = venue.copyWith(id: id, partnerId: uid);
    // ID kosong = baris baru (di Supabase diberi `gen_random_uuid()`).
    u = u.copyWith(
      rooms: [
        for (final r in u.rooms)
          r.id.isEmpty
              ? r.copyWith(id: Ids.of('room', 1000 + _seq++), venueId: id)
              : r.copyWith(venueId: id),
      ],
      menu: [
        for (final m in u.menu)
          m.id.isEmpty
              ? m.copyWith(id: Ids.of('menu', 1000 + _seq++), venueId: id)
              : m.copyWith(venueId: id),
      ],
      promos: [
        for (final p in u.promos)
          p.id.isEmpty
              ? p.copyWith(id: Ids.of('promo', 1000 + _seq++), venueId: id)
              : p.copyWith(venueId: id),
      ],
    );
    if (existing == null) {
      u = u.copyWith(
        verification: VerificationStatus.pending,
        createdAt: _db.clockNow,
      );
    } else if (existing.verification == VerificationStatus.rejected) {
      u = u.copyWith(
        verification: VerificationStatus.pending,
        verificationNote: null,
      );
    } else {
      // Mitra tidak bisa mengubah kolom verifikasi.
      u = u.copyWith(
        verification: existing.verification,
        verifiedAt: existing.verifiedAt,
        verifiedBy: existing.verifiedBy,
        verificationNote: existing.verificationNote,
        rating: existing.rating,
        ratingCount: existing.ratingCount,
      );
    }
    _db.putVenue(u);
    if (contact != null) _db.contacts[id] = contact.copyWith(venueId: id);
    _db.notify();
    return u;
  }

  @override
  Future<List<BusySlot>> busySlots(String roomId, DateTime day) async {
    final from = DateTime(day.year, day.month, day.day);
    final to = from.add(const Duration(days: 1));
    final out = <BusySlot>[
      for (final b in _db.bookings.values)
        if (b.roomId == roomId &&
            b.status.holdsSlot &&
            b.startsAt.isBefore(to) &&
            from.isBefore(b.endsAt))
          BusySlot(b.startsAt, b.endsAt),
      for (final bl in _db.blocks.values)
        if (bl.roomId == roomId) ..._blockSlots(bl, from, to),
    ];
    return out;
  }

  Iterable<BusySlot> _blockSlots(
    SlotBlock bl,
    DateTime from,
    DateTime to,
  ) sync* {
    if (!bl.weeklyRepeat) {
      if (bl.startsAt.isBefore(to) && from.isBefore(bl.endsAt)) {
        yield BusySlot(bl.startsAt, bl.endsAt);
      }
      return;
    }
    if (from.weekday == bl.startsAt.weekday) {
      yield BusySlot(
        DateTime(
          from.year,
          from.month,
          from.day,
          bl.startsAt.hour,
          bl.startsAt.minute,
        ),
        DateTime(
          from.year,
          from.month,
          from.day,
          bl.endsAt.hour,
          bl.endsAt.minute,
        ),
      );
    }
  }

  @override
  Future<List<SlotBlock>> blocks(String venueId) async {
    final rooms = _db.venueOf(venueId).rooms.map((r) => r.id).toSet();
    return _db.blocks.values.where((b) => rooms.contains(b.roomId)).toList();
  }

  @override
  Future<SlotBlock> addBlock(SlotBlock block) async {
    for (final b in _db.bookings.values) {
      if (b.roomId == block.roomId &&
          b.status.holdsSlot &&
          b.startsAt.isBefore(block.endsAt) &&
          block.startsAt.isBefore(b.endsAt)) {
        throw const RuleViolation(
          'slot_has_booking',
          'Jam ini sudah ada booking. Batalkan bookingnya lebih dulu.',
        );
      }
    }
    final id = Ids.of('block', 100 + _db.blocks.length);
    final u = block.copyWith(id: id);
    _db.blocks[id] = u;
    _db.notify();
    return u;
  }

  @override
  Future<void> removeBlock(String id) async {
    _db.blocks.remove(id);
    _db.notify();
  }
}

class InMemoryBookingRepository implements BookingRepository {
  InMemoryBookingRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  UserRole get _role => _auth.currentUser?.role ?? UserRole.renter;

  BookingView _view(String id) => _db.view(_db.booking(id), as_: _role);

  List<BookingView> _sorted(Iterable<Booking> l) {
    final v = l.map((b) => _db.view(b, as_: _role)).toList()
      ..sort((a, b) => b.booking.startsAt.compareTo(a.booking.startsAt));
    return v;
  }

  @override
  Future<List<BookingView>> forRenter() async {
    _db.tick();
    final uid = _uid(_auth);
    return _sorted(_db.bookings.values.where((b) => b.renterId == uid));
  }

  @override
  Future<List<BookingView>> forPartner() async {
    _db.tick();
    final uid = _uid(_auth);
    final mine = _db.venues.values
        .where((v) => v.partnerId == uid)
        .map((v) => v.id)
        .toSet();
    return _sorted(_db.bookings.values.where((b) => mine.contains(b.venueId)));
  }

  @override
  Future<BookingView> byId(String id) async {
    _db.tick();
    return _view(id);
  }

  @override
  Future<BookingView> create(NewBooking n) async {
    final b = _db.createBooking(
      renterId: _uid(_auth),
      organizationId: n.organizationId,
      roomId: n.roomId,
      startsAt: n.startsAt,
      endsAt: n.endsAt,
      guestCount: n.guestCount,
      eventName: n.eventName,
      notes: n.notes,
      acceptedVenueRules: n.acceptedVenueRules,
    );
    return _view(b.id);
  }

  @override
  Future<BookingView> cancel(
    String bookingId, {
    String? reason,
    BankAccount? refundAccount,
  }) async {
    _db.cancelBooking(
      actorId: _uid(_auth),
      bookingId: bookingId,
      reason: reason,
      refundAccount: refundAccount,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> submitProof(String bookingId, PaymentProofInput i) async {
    _db.submitPaymentProof(
      renterId: _uid(_auth),
      bookingId: bookingId,
      bytes: i.bytes,
      transferredAmount: i.transferredAmount,
      senderBank: i.senderBank,
      senderAccountName: i.senderAccountName,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> submitRefundAccount(
    String bookingId,
    BankAccount account,
  ) async {
    _db.submitRefundAccount(
      renterId: _uid(_auth),
      bookingId: bookingId,
      account: account,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> requestReschedule(
    String bookingId,
    DateTime newStartsAt,
  ) async {
    _db.requestReschedule(
      renterId: _uid(_auth),
      bookingId: bookingId,
      newStartsAt: newStartsAt,
    );
    return _view(bookingId);
  }

  @override
  Future<void> rate(
    String bookingId,
    int value,
    List<String> labels,
    String? comment,
  ) async {
    final b = _db.booking(bookingId);
    if (b.renterId != _uid(_auth) || b.status != BookingStatus.completed) {
      throw const RuleViolation(
        'forbidden',
        'Rating hanya untuk booking selesai milikmu.',
      );
    }
    _db.notify();
  }

  @override
  Future<BookingView> respond(
    String bookingId, {
    required bool accept,
    RejectReason? reason,
  }) async {
    _db.respondBooking(
      partnerId: _uid(_auth),
      bookingId: bookingId,
      accept: accept,
      reason: reason,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> cancelAsPartner(String bookingId, String reason) async {
    _db.cancelBooking(
      actorId: _uid(_auth),
      bookingId: bookingId,
      reason: reason,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> respondReschedule(
    String requestId, {
    required bool approve,
  }) async {
    final r = _db.respondReschedule(
      partnerId: _uid(_auth),
      requestId: requestId,
      approve: approve,
    );
    return _view(r.bookingId);
  }

  @override
  Future<BookingView> checkIn(String code) async {
    final b = _db.checkIn(partnerId: _uid(_auth), code: code);
    return _view(b.id);
  }

  @override
  Future<BookingView> openDispute(
    String bookingId,
    String description,
    List<String> evidencePaths,
  ) async {
    _db.openDispute(
      reporterId: _uid(_auth),
      bookingId: bookingId,
      description: description,
      evidencePaths: evidencePaths,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> respondDispute(
    String disputeId,
    String response,
    List<String> evidencePaths,
  ) async {
    final d = _db.respondDispute(
      partnerId: _uid(_auth),
      disputeId: disputeId,
      response: response,
      evidencePaths: evidencePaths,
    );
    return _view(d.bookingId);
  }
}

class InMemoryPayoutRepository implements PayoutRepository {
  InMemoryPayoutRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<List<Payout>> forPartner() async {
    _db.tick();
    final uid = _uid(_auth);
    return _db.payouts.values.where((p) => p.partnerId == uid).toList()
      ..sort((a, b) => b.readyAt.compareTo(a.readyAt));
  }
}

class InMemoryNotificationRepository implements NotificationRepository {
  InMemoryNotificationRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<List<AppNotification>> mine() async {
    _db.tick();
    final uid = _uid(_auth);
    return _db.notifications.values.where((n) => n.recipientId == uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> markRead(String id) async => _db.markNotificationRead(id);

  @override
  Future<void> markAllRead() async => _db.markAllRead(_uid(_auth));
}

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository(this._db);
  final InMemoryBackend _db;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<PaymentSettings> paymentSettings() async {
    final s = _db.settings;
    // Penyewa tidak menerima rekening transfer keluar (RPC `get_qris`).
    return PaymentSettings(
      qrisEmv: s.qrisEmv,
      merchantName: s.merchantName,
      nmid: s.nmid,
      updatedAt: s.updatedAt,
    );
  }
}

class InMemoryAdminRepository implements AdminRepository {
  InMemoryAdminRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  String get _admin => _uid(_auth);

  @override
  Future<AdminSnapshot> load() async {
    _db.tick();
    final role = UserRole.admin;
    final bookings =
        _db.bookings.values.map((b) => _db.view(b, as_: role)).toList()
          ..sort((a, b) => b.booking.createdAt.compareTo(a.booking.createdAt));
    final counts = <String, int>{};
    for (final p in _db.penalties.values) {
      counts[p.partnerId] = (counts[p.partnerId] ?? 0) + 1;
    }
    return AdminSnapshot(
      now: _db.clockNow,
      bookings: bookings,
      venues: _db.venues.values.toList(),
      payoutsList: _db.payouts.values.toList(),
      settings: _db.settings,
      logs: _db.adminLogs.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      penaltyCounts: counts,
      threads: _db.supportThreads.values.toList(),
      partners: {
        for (final p in _db.profiles.values)
          if (p.role == UserRole.partner) p.id: p,
      },
    );
  }

  @override
  Future<void> verifyPayment(
    String paymentId, {
    required bool accept,
    String? rejectReason,
  }) async {
    _db.verifyPayment(
      adminId: _admin,
      paymentId: paymentId,
      accept: accept,
      rejectReason: rejectReason,
    );
  }

  @override
  Future<void> completeRefund(
    String cancellationId, {
    required String reference,
    required BankAccount sentFrom,
  }) async {
    _db.completeRefund(
      adminId: _admin,
      cancellationId: cancellationId,
      reference: reference,
      sentFrom: sentFrom,
    );
  }

  @override
  Future<void> markPayoutsPaid(
    List<String> payoutIds, {
    required String reference,
    required BankAccount sentFrom,
  }) async {
    _db.markPayoutsPaid(
      adminId: _admin,
      payoutIds: payoutIds,
      reference: reference,
      sentFrom: sentFrom,
    );
  }

  @override
  Future<void> verifyVenue(
    String venueId, {
    required bool approve,
    String? note,
  }) async {
    _db.verifyVenue(
      adminId: _admin,
      venueId: venueId,
      approve: approve,
      note: note,
    );
  }

  @override
  Future<void> resolveDispute(
    String disputeId,
    DisputeOutcome outcome, {
    int? partialRefund,
    String? note,
  }) async {
    _db.resolveDispute(
      adminId: _admin,
      disputeId: disputeId,
      outcome: outcome,
      partialRefund: partialRefund,
      note: note,
    );
  }

  @override
  Future<void> forceMajeure(String bookingId, String reason) async {
    _db.cancelBooking(
      actorId: _admin,
      bookingId: bookingId,
      reason: reason,
      forceMajeure: true,
    );
  }

  @override
  Future<void> cancelBooking(String bookingId, String reason) async {
    _db.cancelBooking(actorId: _admin, bookingId: bookingId, reason: reason);
  }

  @override
  Future<void> setQris(String emv) async {
    // Validasi yang sama dengan RPC `set_qris` (QrisCodec == qris_validate_static).
    try {
      final q = QrisCodec.prepareStatic(emv);
      _db.setQris(
        adminId: _admin,
        emv: q.emv,
        merchantName: q.name,
        nmid: q.nmid,
      );
    } on QrisException catch (e) {
      throw RuleViolation('invalid_qris', e.message);
    }
  }

  @override
  Future<void> clearQris() async => _db.clearQris(adminId: _admin);

  @override
  Future<void> setDisbursementAccount(BankAccount account) async =>
      _db.setDisbursementAccount(adminId: _admin, account: account);

  @override
  Future<void> sendSupportMessage(String threadId, String body) async =>
      _db.sendSupportMessage(adminId: _admin, threadId: threadId, body: body);

  @override
  Future<void> markThreadRead(String threadId) async =>
      _db.markThreadRead(threadId);
}

import '../../core/photo_store.dart';

import 'dart:async';

import '../../core/errors.dart';
import '../../core/validators.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/qris/qris_codec.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../domain/voucher.dart';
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
  Future<void> restore() async {}

  AuthLink? _link;

  @override
  AuthLink? get pendingLink => _link;

  @override
  void clearPendingLink() {
    if (_link == null) return;
    _link = null;
    notifyListeners();
  }

  /// Dummy: tautan disimulasikan lewat `?type=recovery|signup&email=` atau
  /// `?error=…` pada URI (dipakai test dan demo).
  @override
  Future<void> handleAuthLink(Uri uri) async {
    final q = uri.queryParameters;
    if (q.containsKey('error') || q.containsKey('error_code')) {
      _link = AuthLink(
        AuthLinkEvent.linkInvalid,
        reason: q['error_code'] == 'otp_expired'
            ? 'link_expired'
            : 'link_other_device',
      );
      notifyListeners();
      return;
    }
    final e = q['email']?.trim().toLowerCase();
    final p = e == null
        ? null
        : _db.profiles.values
              .where((x) => x.email.toLowerCase() == e)
              .firstOrNull;
    if (p == null) return;
    if (q['type'] == 'recovery') {
      _user = p;
      _link = const AuthLink(AuthLinkEvent.passwordRecovery);
      notifyListeners();
    } else if (q['type'] == 'signup') {
      _user = p;
      _link = const AuthLink(AuthLinkEvent.emailConfirmed);
      notifyListeners();
    }
  }

  @override
  Future<void> setNewPassword(String newPassword) async {
    await _wait();
    final u = _user;
    if (u == null) throw RuleViolation.code('session_expired');
    if (newPassword.length < Validators.minPassword) {
      throw RuleViolation.code('weak_password');
    }
    if (_db.passwords[u.email.toLowerCase()] == newPassword) {
      throw RuleViolation.code('same_password');
    }
    _db.passwords[u.email.toLowerCase()] = newPassword;
    _link = null;
    notifyListeners();
  }

  @override
  Future<void> resendConfirmation(String email) async {
    await _wait();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim())) {
      throw RuleViolation.code('invalid_email');
    }
  }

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
    UserRole? role,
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
    if (p.isSuspended) {
      throw RuleViolation.code('account_suspended');
    }
    if (role != null && p.role != role) {
      // Seperti Supabase: sesi lama ikut hilang, tapi akun yang salah tak
      // pernah dipublikasikan.
      if (_user != null) {
        _user = null;
        notifyListeners();
      }
      throw RuleViolation.code('wrong_role');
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
    if (password.length < Validators.minPassword) {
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
    _link = null;
    notifyListeners();
  }

  @override
  Future<void> resetPassword(String email) async {
    await _wait();
    final e = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      throw const RuleViolation('invalid_email', 'Format email belum benar.');
    }
    // Dummy tidak mengirim email; sengaja tidak membedakan akun terdaftar.
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _wait();
    final cur = _user;
    if (cur == null) {
      throw const RuleViolation('forbidden', 'Silakan masuk dulu.');
    }
    if (_db.passwords[cur.email] != currentPassword) {
      throw const RuleViolation(
        'invalid_credentials',
        'Kata sandi saat ini salah.',
      );
    }
    if (newPassword.length < Validators.minPassword) {
      throw const RuleViolation(
        'weak_password',
        'Kata sandi minimal 8 karakter.',
      );
    }
    _db.passwords[cur.email] = newPassword;
  }

  @override
  Future<Profile> updateProfile(Profile profile) async {
    await _wait();
    final cur = _user;
    if (cur == null || cur.id != profile.id) {
      throw const RuleViolation('forbidden', 'Tidak diizinkan.');
    }
    // Peran tidak boleh berubah (trigger `profiles_role_immutable`).
    // Rekening pencairan hanya lewat updatePayoutAccount (RPC set_payout_account).
    final u = profile.copyWith(
      role: cur.role,
      email: cur.email,
      payoutAccount: cur.payoutAccount,
    );
    _db.profiles[u.id] = u;
    _user = u;
    _db.notify();
    notifyListeners();
    return u;
  }

  @override
  Future<void> deleteAccount() async {
    await _wait();
    final cur = _user;
    if (cur == null) {
      throw const RuleViolation('unauthenticated', 'Silakan masuk.');
    }
    _db.deleteAccount(cur.id);
    _user = null;
    notifyListeners();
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
    await _wait();
    final u = cur.copyWith(payoutAccount: account);
    _db.profiles[u.id] = u;
    _user = u;
    notifyListeners();
    _db.payoutAccountChanged(cur.id, account, lama: cur.payoutAccount);
    return u;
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
  Stream<void> get changes => _db.changes;

  @override
  Future<List<Organization>> mine() async => _db.organizations.values
      .where((o) => o.ownerId == _uid(_auth) && o.archivedAt == null)
      .toList();

  @override
  Future<Organization> save(Organization o) async {
    final id = o.id.isEmpty
        ? Ids.of('organization', 100 + _db.organizations.length)
        : o.id;
    final lama = _db.organizations[id];
    if (lama != null && lama.ownerId != _uid(_auth)) {
      throw RuleViolation.code('forbidden'); // RLS: hanya pemilik
    }
    // Arsip hanya lewat archive(); mengedit tidak menghidupkan kembali.
    final u = o.copyWith(
      id: id,
      ownerId: _uid(_auth),
      archivedAt: lama?.archivedAt,
    );
    _db.organizations[id] = u;
    _db.notify();
    return u;
  }

  @override
  Future<void> archive(String id) async =>
      _db.archiveOrganization(_uid(_auth), id);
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
      .where(
        (v) =>
            v.verification == VerificationStatus.verified &&
            v.archivedAt == null,
      )
      .toList();

  @override
  Future<Venue> byId(String id) async => _db.venueOf(id);

  @override
  Future<Venue?> mine(String partnerId) async =>
      _db.venues.values.where((v) => v.partnerId == partnerId).firstOrNull;

  @override
  Future<VenueContact?> myContact() async {
    final v = _mineOrThrow();
    return _db.contacts[v.id];
  }

  @override
  Future<Venue> saveVenue(Venue venue, {VenueContact? contact}) async {
    final uid = _uid(_auth);
    final existing = _db.venues.values
        .where((v) => v.partnerId == uid)
        .firstOrNull;
    // Anak (ruang/menu/promo) dikelola metode granular, bukan di sini.
    final base = existing == null
        ? venue.copyWith(rooms: const [], menu: const [], promos: const [])
        : venue.copyWith(
            id: existing.id,
            rooms: existing.rooms,
            menu: existing.menu,
            promos: existing.promos,
            archivedAt: existing.archivedAt,
            archivedBy: existing.archivedBy,
            archiveReason: existing.archiveReason,
          );
    return _persist(base, contact: contact);
  }

  Future<Venue> _persist(Venue venue, {VenueContact? contact}) async {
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

  Venue _mineOrThrow() {
    final uid = _uid(_auth);
    if (_auth.currentUser?.role != UserRole.partner) {
      throw const RuleViolation('forbidden', 'Hanya mitra.');
    }
    return _db.venues.values.where((v) => v.partnerId == uid).firstOrNull ??
        (throw const RuleViolation(
          'venue_not_found',
          'Tempat belum didaftarkan.',
        ));
  }

  @override
  Future<Room> saveRoom(Room room) async {
    final v = _mineOrThrow();
    final id = room.id.isEmpty ? Ids.of('room', 1000 + _seq++) : room.id;
    final r = room.copyWith(id: id, venueId: v.id);
    final has = v.rooms.any((x) => x.id == id);
    // Sama dengan trigger rooms_guard_rate: baru atau tarif berubah.
    final lama = has ? v.rooms.firstWhere((x) => x.id == id).hourlyRate : null;
    if ((lama == null || lama != r.hourlyRate) &&
        r.hourlyRate < BookingPolicy.minRoomRate) {
      throw RuleViolation.code('min_rate');
    }
    final lamaOrder = has
        ? v.rooms.firstWhere((x) => x.id == id).minOrderPerPerson
        : null;
    if ((lamaOrder == null || lamaOrder != r.minOrderPerPerson) &&
        r.minOrderPerPerson < BookingPolicy.minOrderPerPerson) {
      throw RuleViolation.code('min_order');
    }
    final saved = await _persist(
      v.copyWith(
        rooms: has
            ? [for (final x in v.rooms) x.id == id ? r : x]
            : [...v.rooms, r],
      ),
    );
    return saved.rooms.firstWhere((x) => x.id == id);
  }

  @override
  Future<void> archiveRoom(String roomId) async =>
      _db.archiveRoom(_uid(_auth), roomId);

  @override
  Future<MenuItem> saveMenuItem(MenuItem item) async {
    final v = _mineOrThrow();
    final id = item.id.isEmpty ? Ids.of('menu', 1000 + _seq++) : item.id;
    final m = item.copyWith(id: id, venueId: v.id);
    final has = v.menu.any((x) => x.id == id);
    await _persist(
      v.copyWith(
        menu: has
            ? [for (final x in v.menu) x.id == id ? m : x]
            : [...v.menu, m],
      ),
    );
    return m;
  }

  @override
  Future<List<VenueReview>> reviews(
    String venueId, {
    int limit = 20,
    int offset = 0,
  }) async {
    final v = _db.venues[venueId];
    final bisaLihat =
        v != null &&
        ((v.verification == VerificationStatus.verified && !v.isArchived) ||
            v.partnerId == _uid(_auth));
    if (!bisaLihat) return const [];
    return _db.reviewsOf(venueId).skip(offset).take(limit).toList();
  }

  @override
  Future<void> replyReview(String bookingId, String? reply) async => _db
      .replyRating(partnerId: _uid(_auth), bookingId: bookingId, reply: reply);

  @override
  Future<void> deleteMenuItem(String id) async {
    final v = _mineOrThrow();
    await _persist(
      v.copyWith(
        menu: [
          for (final x in v.menu)
            if (x.id != id) x,
        ],
      ),
    );
  }

  @override
  Future<Promo> savePromo(Promo promo) async {
    final v = _mineOrThrow();
    final id = promo.id.isEmpty ? Ids.of('promo', 1000 + _seq++) : promo.id;
    final p = promo.copyWith(id: id, venueId: v.id);
    final has = v.promos.any((x) => x.id == id);
    await _persist(
      v.copyWith(
        promos: has
            ? [for (final x in v.promos) x.id == id ? p : x]
            : [...v.promos, p],
      ),
    );
    return p;
  }

  @override
  Future<void> archivePromo(String id) async {
    final v = _mineOrThrow();
    await _persist(
      v.copyWith(
        promos: [
          for (final x in v.promos)
            x.id == id
                ? x.copyWith(isActive: false, archivedAt: _db.clockNow)
                : x,
        ],
      ),
    );
  }

  @override
  Future<void> archiveMine() async {
    final v = _mineOrThrow();
    _db.archiveVenue(actorId: _uid(_auth), venueId: v.id);
  }

  @override
  Future<void> reopenMine() async {
    final v = _mineOrThrow();
    _db.reopenVenue(actorId: _uid(_auth), venueId: v.id);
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

  /// Meniru unggahan Storage: `dispute-evidence/<uid>/<n>-<nama>`.
  List<String> _storeEvidence(String bookingId, List<EvidenceFile> files) {
    final uid = _uid(_auth);
    return [
      for (final (i, f) in files.indexed)
        () {
          final path = 'dispute-evidence/$uid/$bookingId-$i-${f.name}';
          photoStore.putAt(path, f.bytes);
          return path;
        }(),
    ];
  }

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
    // Meniru RLS Supabase: penyewa/mitra hanya melihat booking miliknya.
    final b = _db.bookings[id];
    final u = _auth.currentUser;
    if (b != null &&
        u != null &&
        u.role != UserRole.admin &&
        b.renterId != u.id &&
        _db.venues[b.venueId]?.partnerId != u.id) {
      throw RuleViolation.code('booking_not_found');
    }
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
      voucherId: n.voucherId,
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
      senderBank: i.senderBank,
      senderAccountName: i.senderAccountName,
    );
    return _view(bookingId);
  }

  @override
  Future<List<RenterWarning>> myWarnings() async => [
    for (final w in _db.renterWarnings.values)
      if (w.renterId == _uid(_auth)) w,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<PartnerPenalty>> myPenalties() async => [
    for (final p in _db.penalties.values)
      if (p.partnerId == _uid(_auth)) p,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<BookingView> submitDamagesProof(
    String disputeId,
    PaymentProofInput i,
  ) async {
    final p = _db.submitDamagesProof(
      renterId: _uid(_auth),
      disputeId: disputeId,
      bytes: i.bytes,
      senderBank: i.senderBank,
      senderAccountName: i.senderAccountName,
    );
    return _view(p.bookingId);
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
  Future<void> setRatingAnonymous(String bookingId, bool anonymous) async =>
      _db.setRatingAnonymous(_uid(_auth), bookingId, anonymous);

  @override
  Future<void> rate(
    String bookingId,
    int value,
    List<String> labels,
    String? comment, {
    bool anonymous = false,
  }) async {
    _db.rateBooking(
      renterId: _uid(_auth),
      bookingId: bookingId,
      value: value,
      labels: labels,
      comment: comment,
      anonymous: anonymous,
    );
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
    List<EvidenceFile> evidence, {
    int? damages,
  }) async {
    _db.openDispute(
      reporterId: _uid(_auth),
      bookingId: bookingId,
      description: description,
      evidencePaths: _storeEvidence(bookingId, evidence),
      damages: damages,
    );
    return _view(bookingId);
  }

  @override
  Future<BookingView> respondDispute(
    String disputeId,
    String response,
    List<EvidenceFile> evidence,
  ) async {
    final d = _db.respondDispute(
      responderId: _uid(_auth),
      disputeId: disputeId,
      response: response,
      evidencePaths: _storeEvidence(disputeId, evidence),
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

  @override
  Future<List<PayoutAccountChange>> accountChanges() async {
    final uid = _uid(_auth);
    return _db.payoutAccountChanges[uid]?.reversed.toList() ?? const [];
  }

  @override
  Future<List<RecipientCorrection>> myCorrections() async {
    final uid = _uid(_auth);
    return _db.recipientCorrections.values
        .where((c) => c.ownerId == uid)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}

class InMemoryFavoriteRepository implements FavoriteRepository {
  InMemoryFavoriteRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<Set<String>> ids() async => {...?_db.favorites[_uid(_auth)]};

  @override
  Future<void> add(String venueId) async {
    final v = _db.venues[venueId];
    if (v == null) throw RuleViolation.code('venue_not_found');
    (_db.favorites[_uid(_auth)] ??= <String>{}).add(venueId);
    _db.notify();
  }

  @override
  Future<void> remove(String venueId) async {
    _db.favorites[_uid(_auth)]?.remove(venueId);
    _db.notify();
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
    return _db.notifications.values
        .where((n) => n.recipientId == uid && n.dismissedAt == null)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> markRead(String id) async => _db.markNotificationRead(id);

  @override
  Future<void> markAllRead() async => _db.markAllRead(_uid(_auth));

  @override
  Future<void> dismiss(String id) async =>
      _db.dismissNotification(_uid(_auth), id);

  @override
  Future<void> dismissAll() async => _db.dismissAllNotifications(_uid(_auth));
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

  @override
  Future<PaymentSettings> bookingQris(String bookingId) async =>
      _db.qrisOf(_db.booking(bookingId).qrisVersionId);

  @override
  Future<PaymentSettings> damagesQris(String disputeId) async =>
      _db.qrisOf(_db.disputes[disputeId]?.damagesQrisVersionId);
}

class InMemorySupportRepository implements SupportRepository {
  InMemorySupportRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<List<SupportThread>> mine() async => _db.supportThreadsOf(_uid(_auth));

  @override
  Future<SupportThread> open({
    required String subject,
    required String body,
  }) async =>
      _db.openSupportThread(userId: _uid(_auth), subject: subject, body: body);

  @override
  Future<SupportThread> send(String threadId, String body) async =>
      _db.sendUserSupportMessage(
        userId: _uid(_auth),
        threadId: threadId,
        body: body,
      );

  @override
  Future<void> markRead(String threadId) async =>
      _db.markSupportReadByUser(_uid(_auth), threadId);
}

class InMemoryAdminRepository implements AdminRepository {
  InMemoryAdminRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  String get _admin => _uid(_auth);

  @override
  Future<void> saveVoucher(Voucher v) async => _db.saveVoucher(_admin, v);

  @override
  Future<void> setVoucherActive(String id, bool active) async =>
      _db.setVoucherActive(_admin, id, active);

  @override
  Future<void> deleteVoucher(String id) async => _db.deleteVoucher(_admin, id);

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
      qrisVersions: _db.qrisVersions.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      corrections: _db.recipientCorrections.values.toList(),
      logs: _db.adminLogs.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      penaltyCounts: counts,
      threads: _db.supportThreads.values.toList(),
      renterWarnings: _db.renterWarnings.values.toList(),
      partnerPenalties: _db.penalties.values.toList(),
      vouchers: _db.vouchers.values.toList().reversed.toList(),
      voucherClaims: [
        for (final e in _db.voucherClaims.entries)
          (voucherId: e.key.$1, userId: e.key.$2, claimedAt: e.value),
      ],
      partners: {
        for (final p in _db.profiles.values)
          if (p.role == UserRole.partner) p.id: p,
      },
      users: [
        for (final p in _db.profiles.values)
          if (p.role != UserRole.admin) p,
      ],
    );
  }

  @override
  Future<void> verifyPayment(
    String paymentId, {
    required bool accept,
    String? rejectReason,
    int? amount,
  }) async {
    _db.verifyPayment(
      adminId: _admin,
      paymentId: paymentId,
      accept: accept,
      rejectReason: rejectReason,
      amount: amount,
    );
  }

  @override
  Future<void> issueTopupQris(String bookingId) async {
    _db.issueTopupQris(adminId: _admin, bookingId: bookingId);
  }

  @override
  Future<void> correctPaymentAmount(
    String paymentId,
    int amount, {
    String? note,
  }) async {
    _db.correctPaymentAmount(
      adminId: _admin,
      paymentId: paymentId,
      amount: amount,
      note: note,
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
    int? damages,
  }) async {
    _db.resolveDispute(
      adminId: _admin,
      disputeId: disputeId,
      outcome: outcome,
      partialRefund: partialRefund,
      note: note,
      damages: damages,
    );
  }

  @override
  Future<void> verifyDamages(
    String paymentId,
    bool accept, {
    String? rejectReason,
    int? amount,
  }) async {
    _db.verifyDamagesPayment(
      adminId: _admin,
      paymentId: paymentId,
      accept: accept,
      rejectReason: rejectReason,
      amount: amount,
    );
  }

  @override
  Future<void> forwardDamages(String disputeId, String reference) async {
    _db.forwardDamages(
      adminId: _admin,
      disputeId: disputeId,
      reference: reference,
    );
  }

  @override
  Future<void> waiveDamages(String disputeId, String reason) async {
    _db.waiveDamages(adminId: _admin, disputeId: disputeId, reason: reason);
  }

  @override
  Future<void> forceMajeureBulk(List<String> bookingIds, String reason) async {
    // Atomik: periksa semuanya dulu sebelum membatalkan satu pun.
    if (reason.trim().isEmpty) {
      throw RuleViolation.code('reason_required');
    }
    for (final id in bookingIds) {
      if (_db.booking(id).status != BookingStatus.paid) {
        throw RuleViolation.code('invalid_status');
      }
    }
    for (final id in bookingIds) {
      _db.cancelBooking(
        actorId: _admin,
        bookingId: id,
        reason: reason,
        forceMajeure: true,
      );
    }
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
  Future<void> suspendVenue(String venueId, String reason) async {
    _db.archiveVenue(actorId: _admin, venueId: venueId, reason: reason);
  }

  @override
  Future<void> reopenVenue(String venueId) async {
    _db.reopenVenue(actorId: _admin, venueId: venueId);
  }

  @override
  Future<void> setUserSuspended(
    String userId, {
    required bool suspend,
    String? reason,
  }) async {
    _db.setUserSuspended(
      adminId: _admin,
      userId: userId,
      suspend: suspend,
      reason: reason,
    );
  }

  @override
  Future<void> hideReview(
    String bookingId, {
    required bool hidden,
    String? reason,
  }) async => _db.hideRating(
    adminId: _admin,
    bookingId: bookingId,
    hidden: hidden,
    reason: reason,
  );

  @override
  Future<void> cancelBooking(String bookingId, String reason) async {
    _db.cancelBooking(actorId: _admin, bookingId: bookingId, reason: reason);
  }

  @override
  Future<void> moveBookingQris(String bookingId, String reason) async {
    _db.moveBookingQris(adminId: _admin, bookingId: bookingId, reason: reason);
  }

  @override
  Future<void> moveDamagesQris(String disputeId, String reason) async {
    _db.moveDamagesQris(adminId: _admin, disputeId: disputeId, reason: reason);
  }

  @override
  Future<int> moveQrisBulk(String versionId, String reason) async =>
      _db.moveQrisBulk(adminId: _admin, versionId: versionId, reason: reason);

  @override
  Future<({int cancelled, int skipped})> cancelBookingsByQris(
    String versionId,
    String reason,
  ) async => _db.cancelBookingsByQris(
    adminId: _admin,
    versionId: versionId,
    reason: reason,
  );

  @override
  Future<void> correctRecipient({
    required RecipientKind kind,
    required String itemId,
    required String? threadId,
    required BankAccount account,
    required String reason,
  }) async {
    _db.correctRecipient(
      adminId: _admin,
      kind: kind,
      itemId: itemId,
      threadId: threadId,
      account: account,
      reason: reason,
    );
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

class InMemoryVoucherRepository implements VoucherRepository {
  InMemoryVoucherRepository(this._db, this._auth);
  final InMemoryBackend _db;
  final InMemoryAuthRepository _auth;

  @override
  Stream<void> get changes => _db.changes;

  @override
  Future<List<VoucherClaim>> mine() async => _db.vouchersOf(_uid(_auth));

  @override
  Future<void> claim(String code) async => _db.claimVoucher(_uid(_auth), code);
}

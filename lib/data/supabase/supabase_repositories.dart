import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/errors.dart';
import '../../core/storage/file_storage.dart';
import '../../core/wib.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../domain/voucher.dart';
import '../repositories/repositories.dart';
import 'mappers.dart';
import 'supabase_support.dart';

/// `camelCase` → `snake_case` (nama enum Dart = label enum Postgres).
String snake(Enum e) =>
    e.name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');

String _uid(sb.SupabaseClient c) =>
    c.auth.currentUser?.id ?? (throw RuleViolation.code('unauthenticated'));

/// Payload tulis dari `toJson()` model: buang kunci yang diurus server.
Map<String, dynamic> _payload(
  Map<String, dynamic> json, {
  Iterable<String> buang = const [],
}) {
  final m = {...json};
  for (final k in buang) {
    m.remove(k);
  }
  if (m['id'] == '') m.remove('id');
  return m;
}

/// `toJson()` membuang kunci bernilai null (`include_if_null: false`), sehingga
/// kolom nullable tak pernah bisa dikosongkan lewat `update`. Tulis null eksplisit.
Map<String, dynamic> isiNull(Map<String, dynamic> m, Iterable<String> kolom) =>
    {
      ...m,
      for (final k in kolom)
        if (!m.containsKey(k)) k: null,
    };

String _ekstensi(String nama) {
  final i = nama.lastIndexOf('.');
  final e = i < 0 ? 'jpg' : nama.substring(i + 1).toLowerCase();
  return e == 'jpeg' ? 'jpg' : e;
}

// ───────────────────────── Organisasi ─────────────────────────

class SupabaseOrganizationRepository implements OrganizationRepository {
  SupabaseOrganizationRepository(this._c)
    : _signal = RealtimeSignal(_c, ['organizations']);
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<List<Organization>> mine() => guard(() async {
    final rows = await _c
        .from('organizations')
        .select()
        .eq('owner_id', _uid(_c))
        .isFilter('archived_at', null)
        .order('created_at');
    return [for (final r in daftarBaris(rows)) Organization.fromJson(r)];
  });

  @override
  Future<Organization> save(Organization o) => guard(() async {
    final data = {
      'name': o.name.trim(),
      'type': o.type,
      'position': o.position,
      'campus': o.campus,
      'group_size': o.groupSize,
      'budget_per_person': o.budgetPerPerson,
    };
    final row = o.id.isEmpty
        ? await _c
              .from('organizations')
              .insert({...data, 'owner_id': _uid(_c)})
              .select()
              .single()
        : await _c
              .from('organizations')
              .update(data)
              .eq('id', o.id)
              .select()
              .single();
    return Organization.fromJson(baris(row));
  });

  @override
  Future<void> archive(String id) =>
      guard(() => _c.rpc('archive_organization', params: {'p_id': id}));
}

// ───────────────────────── Tempat ─────────────────────────

class SupabaseVenueRepository implements VenueRepository {
  SupabaseVenueRepository(this._c)
    : _signal = RealtimeSignal(_c, [
        'venues',
        'rooms',
        'menu_items',
        'promos',
        'promo_rooms',
        'slot_blocks',
        'venue_contacts',
      ]);
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<List<Venue>> listVerified() => guard(() async {
    final rows = await _c
        .from('venues')
        .select(venueSelect)
        .eq('verification', 'verified')
        .isFilter('archived_at', null)
        .order('rating', ascending: false);
    return [for (final r in daftarBaris(rows)) venueDariBaris(r)];
  });

  @override
  Future<Venue> byId(String id) => guard(() async {
    final row = await _c
        .from('venues')
        .select(venueSelect)
        .eq('id', id)
        .maybeSingle();
    if (row == null) throw RuleViolation.code('venue_not_found');
    return venueDariBaris(baris(row));
  });

  @override
  Future<Venue?> mine(String partnerId) => guard(() async {
    final row = await _c
        .from('venues')
        .select(venueSelect)
        .eq('partner_id', partnerId)
        .maybeSingle();
    return row == null ? null : venueDariBaris(baris(row));
  });

  Future<String> _venueId() async {
    final row = await _c
        .from('venues')
        .select('id')
        .eq('partner_id', _uid(_c))
        .maybeSingle();
    if (row == null) throw RuleViolation.code('venue_not_found');
    return row['id'] as String;
  }

  @override
  Future<Venue> saveVenue(Venue v, {VenueContact? contact}) => guard(() async {
    final uid = _uid(_c);
    final ada = await _c
        .from('venues')
        .select('id, verification')
        .eq('partner_id', uid)
        .maybeSingle();
    final data = {
      'name': v.name.trim(),
      'area': v.area,
      'address': v.address.trim(),
      'description': v.description,
      'open_minute': v.openMinute,
      'close_minute': v.closeMinute,
      'closed_weekdays': v.closedWeekdays,
      'photos': v.photos,
      'facilities': [for (final f in v.facilities) snake(f)],
      'house_rules': v.houseRules,
      'price_includes_tax': v.priceIncludesTax,
    };
    final String id;
    if (ada == null) {
      final row = await _c
          .from('venues')
          .insert({...data, 'partner_id': uid})
          .select('id')
          .single();
      id = row['id'] as String;
    } else {
      id = ada['id'] as String;
      await _c
          .from('venues')
          .update({
            ...data,
            // Tempat yang ditolak diajukan ulang saat disimpan.
            if (ada['verification'] == 'rejected') 'verification': 'pending',
          })
          .eq('id', id);
    }
    if (contact != null) {
      await _c.from('venue_contacts').upsert({
        'venue_id': id,
        'phone': contact.phone,
        'whatsapp': contact.whatsapp,
      });
    }
    return byId(id);
  });

  @override
  Future<VenueContact?> myContact() => guard(() async {
    final id = await _venueId();
    final row = await _c
        .from('venue_contacts')
        .select()
        .eq('venue_id', id)
        .maybeSingle();
    return row == null ? null : kontakDariBaris(baris(row));
  });

  @override
  Future<List<BusySlot>> busySlots(String roomId, DateTime day) =>
      guard(() async {
        final dari = DateTime(day.year, day.month, day.day);
        final rows = await _c.rpc(
          'room_busy_slots',
          params: {
            'p_room_id': roomId,
            'p_from': wibKeIso(dari),
            'p_to': wibKeIso(dari.add(const Duration(days: 1))),
          },
        );
        return [
          for (final r in daftarBaris(rows))
            BusySlot(
              DateTime.parse(r['starts_at'] as String),
              DateTime.parse(r['ends_at'] as String),
            ),
        ];
      });

  @override
  Future<List<SlotBlock>> blocks(String venueId) => guard(() async {
    final rows = await _c
        .from('slot_blocks')
        .select('*, rooms!inner(venue_id)')
        .eq('rooms.venue_id', venueId)
        .order('starts_at');
    return [
      for (final r in daftarBaris(rows))
        SlotBlock.fromJson({...r}..remove('rooms')),
    ];
  });

  @override
  Future<SlotBlock> addBlock(SlotBlock b) => guard(() async {
    final row = await _c
        .from('slot_blocks')
        .insert({
          'room_id': b.roomId,
          'starts_at': wibKeIso(b.startsAt),
          'ends_at': wibKeIso(b.endsAt),
          'reason': b.reason,
          'weekly_repeat': b.weeklyRepeat,
        })
        .select()
        .single();
    return SlotBlock.fromJson(baris(row));
  });

  @override
  Future<void> removeBlock(String id) =>
      guard(() => _c.from('slot_blocks').delete().eq('id', id));

  @override
  Future<Room> saveRoom(Room r) => guard(() async {
    final venueId = await _venueId();
    final data = isiNull(
      _payload(
        {
          ...r.toJson(),
          'facilities': [for (final f in r.facilities) snake(f)],
        },
        buang: const ['archived_at', 'venue_id'],
      ),
      const ['photo'],
    );
    final row = r.id.isEmpty
        ? await _c
              .from('rooms')
              .insert({...data, 'venue_id': venueId})
              .select()
              .single()
        : await _c.from('rooms').update(data).eq('id', r.id).select().single();
    return Room.fromJson(baris(row));
  });

  @override
  Future<List<VenueReview>> reviews(
    String venueId, {
    int limit = 20,
    int offset = 0,
  }) => guard(() async {
    final rows = await _c.rpc(
      'venue_reviews',
      params: {'p_venue_id': venueId, 'p_limit': limit, 'p_offset': offset},
    );
    return [for (final r in daftarBaris(rows)) VenueReview.fromJson(r)];
  });

  @override
  Future<void> replyReview(String bookingId, String? reply) => guard(
    () => _c.rpc(
      'reply_rating',
      params: {'p_booking_id': bookingId, 'p_reply': reply},
    ),
  );

  @override
  Future<void> archiveRoom(String roomId) =>
      guard(() => _c.rpc('archive_room', params: {'p_id': roomId}));

  @override
  Future<MenuItem> saveMenuItem(MenuItem m) => guard(() async {
    final venueId = await _venueId();
    final data = isiNull(
      _payload(m.toJson(), buang: const ['venue_id']),
      const ['description', 'photo'],
    );
    final row = m.id.isEmpty
        ? await _c
              .from('menu_items')
              .insert({...data, 'venue_id': venueId})
              .select()
              .single()
        : await _c
              .from('menu_items')
              .update(data)
              .eq('id', m.id)
              .select()
              .single();
    return MenuItem.fromJson(baris(row));
  });

  @override
  Future<void> deleteMenuItem(String id) =>
      guard(() => _c.from('menu_items').delete().eq('id', id));

  @override
  Future<Promo> savePromo(Promo p) => guard(() async {
    final venueId = await _venueId();
    final data = isiNull(
      _payload(
        p.toJson(),
        buang: const ['archived_at', 'room_ids', 'venue_id'],
      ),
      const ['min_guests'],
    );
    final row = p.id.isEmpty
        ? await _c
              .from('promos')
              .insert({...data, 'venue_id': venueId})
              .select('id')
              .single()
        : await _c
              .from('promos')
              .update(data)
              .eq('id', p.id)
              .select('id')
              .single();
    final id = row['id'] as String;
    // Ruang promo: kosong = semua ruang. Sinkronkan tautan.
    await _c.from('promo_rooms').delete().eq('promo_id', id);
    if (p.roomIds.isNotEmpty) {
      await _c.from('promo_rooms').insert([
        for (final r in p.roomIds) {'promo_id': id, 'room_id': r},
      ]);
    }
    final lengkap = await _c
        .from('promos')
        .select('*, promo_rooms(room_id)')
        .eq('id', id)
        .single();
    return promoDariBaris(baris(lengkap));
  });

  @override
  Future<void> archivePromo(String id) =>
      guard(() => _c.rpc('archive_promo', params: {'p_id': id}));

  @override
  Future<void> archiveMine() => guard(() async {
    final id = await _venueId();
    await _c.rpc('archive_venue', params: {'p_venue_id': id});
  });

  @override
  Future<void> reopenMine() => guard(() async {
    final id = await _venueId();
    await _c.rpc('reopen_venue', params: {'p_venue_id': id});
  });
}

// ───────────────────────── Booking ─────────────────────────

class SupabaseBookingRepository implements BookingRepository {
  SupabaseBookingRepository(this._c, this._storage)
    : _signal = RealtimeSignal(_c, [
        'bookings',
        'payments',
        'reschedule_requests',
        'disputes',
        'cancellations',
        'ratings',
        'renter_warnings',
        'partner_penalties',
      ]);
  final sb.SupabaseClient _c;
  final FileStorage _storage;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  Future<List<BookingView>> _daftar(
    Future<dynamic> Function(
      sb.PostgrestFilterBuilder<List<Map<String, dynamic>>> q,
    )
    saring,
  ) => guard(() async {
    final rows = await saring(_c.from('bookings').select(bookingSelect));
    return [for (final r in daftarBaris(rows)) bookingViewDariBaris(r)];
  });

  @override
  Future<List<BookingView>> forRenter() => _daftar(
    (q) => q.eq('renter_id', _uid(_c)).order('created_at', ascending: false),
  );

  @override
  Future<List<RenterWarning>> myWarnings() => guard(() async {
    final rows = await _c
        .from('renter_warnings')
        .select()
        .eq('renter_id', _uid(_c))
        .order('created_at', ascending: false);
    return [for (final r in daftarBaris(rows)) RenterWarning.fromJson(r)];
  });

  @override
  Future<List<PartnerPenalty>> myPenalties() => guard(() async {
    final rows = await _c
        .from('partner_penalties')
        .select()
        .eq('partner_id', _uid(_c))
        .order('created_at', ascending: false);
    return [for (final r in daftarBaris(rows)) PartnerPenalty.fromJson(r)];
  });

  @override
  Future<List<BookingView>> forPartner() =>
      _daftar((q) => q.order('created_at', ascending: false));

  @override
  Future<BookingView> byId(String id) => guard(() async {
    final row = await _c
        .from('bookings')
        .select(bookingSelect)
        .eq('id', id)
        .maybeSingle();
    if (row == null) throw RuleViolation.code('booking_not_found');
    return bookingViewDariBaris(baris(row));
  });

  Future<BookingView> _rpcBooking(
    String fn,
    Map<String, dynamic> params, {
    String idKey = 'id',
  }) => guard(() async {
    final res = await _c.rpc(fn, params: params);
    final row = res is List ? res.first : res;
    return byId((row as Map)[idKey] as String);
  });

  @override
  Future<BookingView> create(NewBooking b) => _rpcBooking(
    b.voucherId == null ? 'create_booking' : 'create_booking_with_voucher',
    {
      if (b.voucherId != null) 'p_voucher_id': b.voucherId,
      'p_organization_id': b.organizationId,
      'p_room_id': b.roomId,
      'p_starts_at': wibKeIso(b.startsAt),
      'p_ends_at': wibKeIso(b.endsAt),
      'p_guest_count': b.guestCount,
      'p_event_name': b.eventName,
      'p_notes': b.notes,
      'p_accepted_rules': b.acceptedVenueRules,
    },
  );

  @override
  Future<BookingView> cancel(
    String bookingId, {
    String? reason,
    BankAccount? refundAccount,
  }) => _rpcBooking('cancel_booking', {
    'p_booking_id': bookingId,
    'p_reason': reason,
    'p_refund_bank': refundAccount?.bank,
    'p_refund_account_number': refundAccount?.accountNumber,
    'p_refund_account_name': refundAccount?.accountName,
  });

  @override
  Future<BookingView> submitProof(String bookingId, PaymentProofInput input) =>
      guard(() async {
        // Unggah dulu; baris payments hanya dibuat bila berkas sudah ada.
        final path = await _storage.upload(
          StorageBucket.paymentProofs,
          input.bytes,
        );
        try {
          await _c.rpc(
            'submit_payment_proof',
            params: {
              'p_booking_id': bookingId,
              'p_proof_path': path,
              'p_proof_hash': sha256.convert(input.bytes).toString(),
              'p_sender_bank': input.senderBank,
              'p_sender_account_name': input.senderAccountName,
            },
          );
        } catch (_) {
          await _storage.delete(path); // jangan tinggalkan berkas yatim
          rethrow;
        }
        return byId(bookingId);
      });

  @override
  Future<BookingView> submitDamagesProof(
    String disputeId,
    PaymentProofInput input,
  ) => guard(() async {
    final path = await _storage.upload(
      StorageBucket.paymentProofs,
      input.bytes,
    );
    try {
      final res = await _c.rpc(
        'submit_damages_proof',
        params: {
          'p_dispute_id': disputeId,
          'p_proof_path': path,
          'p_proof_hash': sha256.convert(input.bytes).toString(),
          'p_sender_bank': input.senderBank,
          'p_sender_account_name': input.senderAccountName,
        },
      );
      final row = res is List ? res.first : res;
      return await byId((row as Map)['booking_id'] as String);
    } catch (_) {
      await _storage.delete(path);
      rethrow;
    }
  });

  @override
  Future<BookingView> submitRefundAccount(String id, BankAccount a) =>
      guard(() async {
        await _c.rpc(
          'submit_refund_account',
          params: {
            'p_booking_id': id,
            'p_bank': a.bank,
            'p_account_number': a.accountNumber ?? '',
            'p_account_name': a.accountName,
          },
        );
        return byId(id);
      });

  @override
  Future<BookingView> requestReschedule(String id, DateTime baru) =>
      guard(() async {
        await _c.rpc(
          'request_reschedule',
          params: {'p_booking_id': id, 'p_new_starts_at': wibKeIso(baru)},
        );
        return byId(id);
      });

  @override
  Future<void> setRatingAnonymous(String bookingId, bool anonymous) => guard(
    () => _c.rpc(
      'set_rating_anonymous',
      params: {'p_booking_id': bookingId, 'p_anonymous': anonymous},
    ),
  );

  @override
  Future<void> rate(
    String bookingId,
    int value,
    List<String> labels,
    String? comment, {
    bool anonymous = false,
  }) => guard(
    () => _c.rpc(
      'rate_booking',
      params: {
        'p_booking_id': bookingId,
        'p_value': value,
        'p_labels': labels,
        'p_comment': comment,
        'p_anonymous': anonymous,
      },
    ),
  );

  @override
  Future<BookingView> respond(
    String bookingId, {
    required bool accept,
    RejectReason? reason,
  }) => _rpcBooking('respond_booking', {
    'p_booking_id': bookingId,
    'p_accept': accept,
    'p_reason': reason == null ? null : snake(reason),
  });

  @override
  Future<BookingView> cancelAsPartner(String bookingId, String reason) =>
      _rpcBooking('cancel_booking', {
        'p_booking_id': bookingId,
        'p_reason': reason,
      });

  @override
  Future<BookingView> respondReschedule(
    String requestId, {
    required bool approve,
  }) => _rpcBooking('respond_reschedule', {
    'p_request_id': requestId,
    'p_approve': approve,
  }, idKey: 'booking_id');

  @override
  Future<BookingView> checkIn(String code) =>
      _rpcBooking('check_in_booking', {'p_code': code});

  Future<List<String>> _unggah(List<EvidenceFile> files) async {
    final out = <String>[];
    try {
      for (final f in files) {
        out.add(
          await _storage.upload(
            StorageBucket.disputeEvidence,
            f.bytes,
            ext: _ekstensi(f.name),
          ),
        );
      }
    } catch (_) {
      for (final p in out) {
        await _storage.delete(p);
      }
      rethrow;
    }
    return out;
  }

  @override
  Future<BookingView> openDispute(
    String bookingId,
    String description,
    List<EvidenceFile> evidence, {
    int? damages,
  }) => guard(() async {
    final paths = await _unggah(evidence);
    try {
      await _c.rpc(
        'open_dispute',
        params: {
          'p_booking_id': bookingId,
          'p_description': description,
          'p_evidence': paths,
          'p_damages': damages,
        },
      );
    } catch (_) {
      for (final p in paths) {
        await _storage.delete(p);
      }
      rethrow;
    }
    return byId(bookingId);
  });

  @override
  Future<BookingView> respondDispute(
    String disputeId,
    String response,
    List<EvidenceFile> evidence,
  ) => guard(() async {
    final paths = await _unggah(evidence);
    final Object? res;
    try {
      res = await _c.rpc(
        'respond_dispute',
        params: {
          'p_dispute_id': disputeId,
          'p_response': response,
          'p_evidence': paths,
        },
      );
    } catch (_) {
      for (final p in paths) {
        await _storage.delete(p);
      }
      rethrow;
    }
    final row = res is List ? res.first : res;
    return byId((row as Map)['booking_id'] as String);
  });
}

// ───────────────────────── Pencairan, favorit, notifikasi, pengaturan ─────

class SupabasePayoutRepository implements PayoutRepository {
  SupabasePayoutRepository(this._c)
    : _signal = RealtimeSignal(_c, [
        'payouts',
        'payout_account_changes',
        'recipient_corrections',
      ]);
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<List<Payout>> forPartner() => guard(() async {
    final rows = await _c
        .from('payouts')
        .select()
        .eq('partner_id', _uid(_c))
        .order('ready_at', ascending: false);
    return [for (final r in daftarBaris(rows)) Payout.fromJson(r)];
  });

  @override
  Future<List<PayoutAccountChange>> accountChanges() => guard(() async {
    final rows = await _c
        .from('payout_account_changes')
        .select()
        .eq('user_id', _uid(_c))
        .order('changed_at', ascending: false);
    return [for (final r in daftarBaris(rows)) PayoutAccountChange.fromJson(r)];
  });

  @override
  Future<List<RecipientCorrection>> myCorrections() => guard(() async {
    final rows = await _c
        .from('recipient_corrections')
        .select()
        .eq('owner_id', _uid(_c))
        .order('created_at', ascending: false);
    return [for (final r in daftarBaris(rows)) RecipientCorrection.fromJson(r)];
  });
}

class SupabaseFavoriteRepository implements FavoriteRepository {
  SupabaseFavoriteRepository(this._c)
    : _signal = RealtimeSignal(_c, ['venue_favorites']);
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<Set<String>> ids() => guard(() async {
    final rows = await _c
        .from('venue_favorites')
        .select('venue_id')
        .eq('user_id', _uid(_c));
    return {for (final r in rows) r['venue_id'] as String};
  });

  @override
  Future<void> add(String venueId) => guard(
    () => _c.from('venue_favorites').upsert({
      'user_id': _uid(_c),
      'venue_id': venueId,
    }),
  );

  @override
  Future<void> remove(String venueId) => guard(
    () => _c
        .from('venue_favorites')
        .delete()
        .eq('user_id', _uid(_c))
        .eq('venue_id', venueId),
  );
}

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._c)
    : _signal = RealtimeSignal(_c, ['notifications']);
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<List<AppNotification>> mine() => guard(() async {
    final rows = await _c
        .from('notifications')
        .select()
        .eq('recipient_id', _uid(_c))
        .isFilter('dismissed_at', null)
        .order('created_at', ascending: false)
        .limit(200);
    return [for (final r in daftarBaris(rows)) AppNotification.fromJson(r)];
  });

  @override
  Future<void> markRead(String id) =>
      guard(() => _c.rpc('mark_notification_read', params: {'p_id': id}));

  @override
  Future<void> markAllRead() =>
      guard(() => _c.rpc('mark_all_notifications_read'));

  @override
  Future<void> dismiss(String id) =>
      guard(() => _c.rpc('dismiss_notification', params: {'p_id': id}));

  @override
  Future<void> dismissAll() => guard(() => _c.rpc('dismiss_all_notifications'));
}

class SupabaseSettingsRepository implements SettingsRepository {
  SupabaseSettingsRepository(this._c);
  final sb.SupabaseClient _c;

  /// Penyewa tak boleh membaca `payment_settings` (RLS admin), jadi tak ada
  /// event realtime untuknya: periksa ulang QRIS aktif tiap menit.
  @override
  Stream<void> get changes => Stream.periodic(const Duration(minutes: 1));

  @override
  Future<PaymentSettings> paymentSettings() => guard(() async {
    final rows = await _c.rpc('get_qris');
    final list = daftarBaris(rows);
    if (list.isEmpty) return const PaymentSettings();
    return paymentSettingsDariBaris(list.first);
  });

  Future<PaymentSettings> _qris(String fn, Map<String, dynamic> params) =>
      guard(() async {
        final list = daftarBaris(await _c.rpc(fn, params: params));
        if (list.isEmpty) return const PaymentSettings();
        return paymentSettingsDariBaris(list.first);
      });

  @override
  Future<PaymentSettings> bookingQris(String bookingId) =>
      _qris('get_booking_qris', {'p_booking_id': bookingId});

  @override
  Future<PaymentSettings> damagesQris(String disputeId) =>
      _qris('get_damages_qris', {'p_dispute_id': disputeId});
}

class SupabaseSupportRepository implements SupportRepository {
  SupabaseSupportRepository(this._c)
    : _signal = RealtimeSignal(_c, ['support_threads', 'support_messages']);
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  static const _select = '*, support_messages(*), profiles(name, role)';

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<List<SupportThread>> mine() => guard(() async {
    final rows = await _c
        .from('support_threads')
        .select(_select)
        .eq('user_id', _uid(_c));
    final out = [for (final r in daftarBaris(rows)) supportDariBaris(r)]
      ..sort((a, b) => b.lastAt.compareTo(a.lastAt));
    return out;
  });

  Future<SupportThread> _ambil(String id) async {
    final row = await _c
        .from('support_threads')
        .select(_select)
        .eq('id', id)
        .single();
    return supportDariBaris(baris(row));
  }

  @override
  Future<SupportThread> open({required String subject, required String body}) =>
      guard(() async {
        final id = await _c.rpc(
          'send_support_message',
          params: {'p_thread_id': null, 'p_body': body, 'p_subject': subject},
        );
        return _ambil(id as String);
      });

  @override
  Future<SupportThread> send(String threadId, String body) => guard(() async {
    await _c.rpc(
      'send_support_message',
      params: {'p_thread_id': threadId, 'p_body': body},
    );
    return _ambil(threadId);
  });

  @override
  Future<void> markRead(String threadId) => guard(
    () => _c.rpc('mark_support_read', params: {'p_thread_id': threadId}),
  );
}

// ───────────────────────── Voucher ─────────────────────────

class SupabaseVoucherRepository implements VoucherRepository {
  SupabaseVoucherRepository(this._c)
    : _signal = RealtimeSignal(_c, ['bookings'], name: 'vouchers');
  final sb.SupabaseClient _c;
  final RealtimeSignal _signal;

  @override
  Stream<void> get changes => _signal.stream;

  @override
  Future<List<VoucherClaim>> mine() => guard(() async {
    final uid = _uid(_c);
    final claims = daftarBaris(
      await _c
          .from('voucher_claims')
          .select('claimed_at, voucher:vouchers(*)')
          .eq('user_id', uid)
          .order('claimed_at', ascending: false),
    );
    final used = daftarBaris(
      await _c
          .from('bookings')
          .select('code, voucher_id, status, paid_at')
          .eq('renter_id', uid)
          .not('voucher_id', 'is', null),
    );
    final kode = <String, String>{
      for (final b in used)
        if (b['status'] != 'rejected' &&
            b['status'] != 'expired' &&
            !(b['status'] == 'cancelled' && b['paid_at'] == null))
          b['voucher_id'] as String: b['code'] as String,
    };
    return [
      for (final r in claims)
        // Voucher terhapus hanya tampil bila sudah terpakai (riwayat).
        if ((r['voucher'] as Map)['deleted_at'] == null ||
            kode.containsKey((r['voucher'] as Map)['id']))
          VoucherClaim.fromJson({
            ...r,
            'booking_code': kode[(r['voucher'] as Map)['id']],
          }),
    ];
  });

  @override
  Future<void> claim(String code) =>
      guard(() => _c.rpc('claim_voucher', params: {'p_code': code}));
}

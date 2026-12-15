import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../repositories/repositories.dart';

/// Pemetaan baris PostgREST (sudah lewat `baris()` → waktu WIB) ke model
/// domain. Fungsi murni, diuji tanpa jaringan di `test/data/supabase_mappers_test.dart`.

/// `select` yang dipakai untuk tempat lengkap (ruang, menu, promo + ruang promo).
const venueSelect =
    '*, rooms(*), menu_items(*), promos(*, promo_rooms(room_id))';

/// `select` untuk booking beserta semua yang ditampilkan di layar.
const bookingSelect =
    '*, venues(*, venue_contacts(*)), rooms(*), organizations(name), '
    'renter:profiles!renter_id(name), payments(*), cancellations(*), '
    'payouts(*), disputes(*), reschedule_requests(*), ratings(*)';

BankAccount? _rekening(String? bank, String? nomor, String? nama) {
  if ((bank ?? '').isEmpty && (nomor ?? '').isEmpty && (nama ?? '').isEmpty) {
    return null;
  }
  return BankAccount(
    bank: bank ?? '',
    accountNumber: nomor,
    accountName: nama ?? '',
  );
}

Profile profileDariBaris(Map<String, dynamic> row) {
  final r = {...row}..remove('payout_account');
  final p = Profile.fromJson(r);
  return p.copyWith(
    payoutAccount: _rekening(
      row['bank_name'] as String?,
      row['bank_account_number'] as String?,
      row['bank_account_name'] as String?,
    ),
  );
}

/// Satu baris `promos` (+ `promo_rooms(room_id)`) → [Promo]. Kosong = semua ruang.
Promo promoDariBaris(Map<String, dynamic> row) => Promo.fromJson({
  ...Map<String, dynamic>.from(row)..remove('promo_rooms'),
  'room_ids': [
    for (final pr in (row['promo_rooms'] as List? ?? const []))
      (pr as Map)['room_id'] as String,
  ],
});

Venue venueDariBaris(Map<String, dynamic> row) {
  final rooms = [
    for (final r in (row['rooms'] as List? ?? const []))
      Room.fromJson(Map<String, dynamic>.from(r as Map)),
  ];
  final menu = [
    for (final m in (row['menu_items'] as List? ?? const []))
      MenuItem.fromJson(Map<String, dynamic>.from(m as Map)),
  ];
  final promos = [
    for (final p in (row['promos'] as List? ?? const []))
      promoDariBaris(Map<String, dynamic>.from(p as Map)),
  ];
  final base = {...row}
    ..remove('rooms')
    ..remove('menu_items')
    ..remove('promos')
    ..remove('venue_contacts');
  return Venue.fromJson(base)
      .copyWith(rooms: rooms, menu: menu, promos: promos);
}

VenueContact? kontakDariBaris(Object? v) {
  final m = v is List ? (v.isEmpty ? null : v.first) : v;
  if (m is! Map) return null;
  return VenueContact.fromJson(Map<String, dynamic>.from(m));
}

/// Satu-ke-satu (cancellations, payouts, ratings) bisa datang sebagai objek
/// atau list satu elemen tergantung relasi; samakan.
Map<String, dynamic>? _satu(Object? v) {
  final m = v is List ? (v.isEmpty ? null : v.first) : v;
  return m is Map ? Map<String, dynamic>.from(m) : null;
}

BookingView bookingViewDariBaris(Map<String, dynamic> row) {
  final venueRow = Map<String, dynamic>.from(row['venues'] as Map);
  final kontak = kontakDariBaris(venueRow['venue_contacts']);
  final reschedules = [
    for (final r in (row['reschedule_requests'] as List? ?? const []))
      RescheduleRequest.fromJson(Map<String, dynamic>.from(r as Map)),
  ]..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));
  final semuaBayar = [
    for (final p in (row['payments'] as List? ?? const []))
      Payment.fromJson(Map<String, dynamic>.from(p as Map)),
  ]..sort((a, b) => a.uploadedAt.compareTo(b.uploadedAt));
  final payments = [
    for (final p in semuaBayar)
      if (p.disputeId == null) p,
  ];
  final damagesPayments = [
    for (final p in semuaBayar)
      if (p.disputeId != null) p,
  ];
  final disputes = [
    for (final d in (row['disputes'] as List? ?? const []))
      Dispute.fromJson(Map<String, dynamic>.from(d as Map)),
  ]..sort((a, b) => a.openedAt.compareTo(b.openedAt));
  final canc = _satu(row['cancellations']);
  final pay = _satu(row['payouts']);
  final rat = _satu(row['ratings']);
  final b = {...row};
  for (final k in const [
    'venues',
    'rooms',
    'organizations',
    'renter',
    'payments',
    'cancellations',
    'payouts',
    'disputes',
    'reschedule_requests',
    'ratings',
  ]) {
    b.remove(k);
  }
  return BookingView(
    booking: Booking.fromJson(b),
    venue: venueDariBaris(venueRow),
    room: Room.fromJson(Map<String, dynamic>.from(row['rooms'] as Map)),
    renterName: _nama(row['renter']) ?? 'Pengguna',
    organizationName: _nama(row['organizations']) ?? 'Organisasi',
    payments: payments,
    damagesPayments: damagesPayments,
    cancellation: canc == null ? null : Cancellation.fromJson(canc),
    payout: pay == null ? null : Payout.fromJson(pay),
    disputes: disputes,
    reschedule: reschedules.isEmpty ? null : reschedules.last,
    rating: rat == null ? null : Rating.fromJson(rat),
    contact: kontak,
  );
}

String? _nama(Object? v) {
  final m = v is List ? (v.isEmpty ? null : v.first) : v;
  return m is Map ? m['name'] as String? : null;
}

PaymentSettings paymentSettingsDariBaris(Map<String, dynamic> row) {
  final r = {...row}..remove('disbursement_account');
  return PaymentSettings.fromJson(r).copyWith(
    disbursementAccount: _rekening(
      row['disbursement_bank'] as String?,
      row['disbursement_account_number'] as String?,
      row['disbursement_account_name'] as String?,
    ),
  );
}

/// Thread bantuan + pesannya. [namaPengirim] = id profil → (nama, peran).
/// `read_at` pada pesan pengguna berarti dibaca admin; pada pesan admin berarti
/// dibaca pengguna. Pengirim admin = pesan yang `sender_id`-nya bukan pemilik thread.
SupportThread supportDariBaris(
  Map<String, dynamic> row, {
  String? namaOverride,
}) {
  final userId = row['user_id'] as String;
  final profil = row['profiles'] is Map
      ? Map<String, dynamic>.from(row['profiles'] as Map)
      : const <String, dynamic>{};
  final pesan = [
    for (final m in (row['support_messages'] as List? ?? const []))
      SupportMessage(
        id: (m as Map)['id'] as String,
        fromAdmin: m['sender_id'] != userId,
        body: m['body'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        read: m['read_at'] != null,
      ),
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  final peran = profil['role'] as String?;
  return SupportThread(
    id: row['id'] as String,
    userId: userId,
    userName: namaOverride ?? (profil['name'] as String?) ?? 'Pengguna',
    role: peran == 'partner' ? UserRole.partner : UserRole.renter,
    subject: row['subject'] as String,
    messages: pesan,
    needsReply: row['needs_reply'] as bool? ?? false,
  );
}

import 'package:freezed_annotation/freezed_annotation.dart';

import '../core/clock_text.dart';
import '../core/policy/business_clock.dart';
import 'enums.dart';

part 'venue.freezed.dart';
part 'venue.g.dart';

/// Kontak kafe. Disimpan terpisah dari [Venue] dan baru dikirim ke penyewa
/// setelah booking lunas (`venue_contacts` + RLS).
@freezed
abstract class VenueContact with _$VenueContact {
  const factory VenueContact({
    required String venueId,
    required String phone,
    String? whatsapp,
  }) = _VenueContact;

  factory VenueContact.fromJson(Map<String, dynamic> json) =>
      _$VenueContactFromJson(json);
}

@freezed
abstract class Room with _$Room {
  const Room._();
  const factory Room({
    required String id,
    required String venueId,
    required String name,
    required int capacityMin,
    required int capacityMax,
    @Default(0) int hourlyRate,
    @Default(0) int minOrderPerPerson,
    @Default(3) int maxDurationHours,
    @Default([]) List<Facility> facilities,
    String? photo,
    @Default(true) bool isActive,

    /// Diarsipkan mitra: tersembunyi dari daftar, riwayat booking tetap utuh.
    DateTime? archivedAt,
  }) = _Room;

  factory Room.fromJson(Map<String, dynamic> json) => _$RoomFromJson(json);

  String get capacityLabel => '$capacityMin–$capacityMax orang';
}

@freezed
abstract class MenuItem with _$MenuItem {
  const factory MenuItem({
    required String id,
    required String venueId,
    required String name,
    required int price,
    String? description,
    String? photo,
  }) = _MenuItem;

  factory MenuItem.fromJson(Map<String, dynamic> json) =>
      _$MenuItemFromJson(json);
}

@freezed
abstract class Promo with _$Promo {
  const Promo._();
  const factory Promo({
    required String id,
    required String venueId,
    required String name,
    required int startMinute,
    required int endMinute,
    required List<int> weekdays,
    required int percent,
    int? minGuests,
    @Default([]) List<String> roomIds,
    @Default(true) bool isActive,
    DateTime? archivedAt,
  }) = _Promo;

  factory Promo.fromJson(Map<String, dynamic> json) => _$PromoFromJson(json);

  /// Promo berlaku untuk rentang [startsAt, endsAt) di [roomId].
  bool appliesTo({
    required String roomId,
    required DateTime startsAt,
    required DateTime endsAt,
    required int guests,
  }) {
    if (!isActive) return false;
    if (roomIds.isNotEmpty && !roomIds.contains(roomId)) return false;
    if (!weekdays.contains(startsAt.weekday)) return false;
    if (minGuests != null && guests < minGuests!) return false;
    final s = startsAt.hour * 60 + startsAt.minute;
    final e = endsAt.hour * 60 + endsAt.minute;
    return s >= startMinute && e <= endMinute;
  }
}

@freezed
abstract class SlotBlock with _$SlotBlock {
  const factory SlotBlock({
    required String id,
    required String roomId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? reason,
    @Default(false) bool weeklyRepeat,
  }) = _SlotBlock;

  factory SlotBlock.fromJson(Map<String, dynamic> json) =>
      _$SlotBlockFromJson(json);
}

@freezed
abstract class Venue with _$Venue {
  const Venue._();
  const factory Venue({
    required String id,
    required String partnerId,
    required String name,
    required String area,
    required String address,
    required int openMinute,
    required int closeMinute,
    @Default([]) List<int> closedWeekdays,
    String? description,
    @Default([]) List<String> photos,
    @Default([]) List<Facility> facilities,
    String? houseRules,
    @Default(false) bool priceIncludesTax,
    @Default(VerificationStatus.pending) VerificationStatus verification,
    String? verificationNote,
    String? verifiedBy,
    DateTime? verifiedAt,
    @Default(0) double rating,
    @Default(0) int ratingCount,
    DateTime? createdAt,

    /// Ditutup mitra / disuspend admin: hilang dari pencarian penyewa.
    DateTime? archivedAt,

    /// Siapa yang menutup (mitra pemilik atau admin) dan alasannya (suspend).
    String? archivedBy,
    String? archiveReason,
    @Default([]) List<Room> rooms,
    @Default([]) List<MenuItem> menu,
    @Default([]) List<Promo> promos,
  }) = _Venue;

  factory Venue.fromJson(Map<String, dynamic> json) => _$VenueFromJson(json);

  bool get isArchived => archivedAt != null;

  /// Ruang yang belum diarsipkan (yang tampil di layar kelola mitra).
  List<Room> get liveRooms => [
    for (final r in rooms)
      if (r.archivedAt == null) r,
  ];

  /// Fasilitas tempat = gabungan fasilitas ruang yang masih aktif. Turunan,
  /// bukan isian: selama ada ruang yang mencantumkannya, tempat memilikinya.
  List<Facility> get roomFacilities => [
    for (final f in Facility.values)
      if (liveRooms.any((r) => r.isActive && r.facilities.contains(f))) f,
  ];

  /// Promo yang belum diarsipkan.
  List<Promo> get livePromos => [
    for (final p in promos)
      if (p.archivedAt == null) p,
  ];

  BusinessHours get hours => BusinessHours(
    openMinute: openMinute,
    closeMinute: closeMinute,
    closedWeekdays: closedWeekdays.toSet(),
  );

  /// "Buka 10.00–22.00"
  String get openLabel => 'Buka ${_hm(openMinute)}–${_hm(closeMinute)}';

  /// Label promo terbaik yang aktif, mis. "Diskon 15% jam sepi".
  String? get promoLabel {
    final active = promos.where((p) => p.isActive);
    if (active.isEmpty) return null;
    final best = active.reduce((a, b) => a.percent >= b.percent ? a : b);
    return 'Diskon ${best.percent}% ${best.name}';
  }

  String get coverPhoto => photos.isEmpty ? '' : photos.first;

  int get maxCapacity => rooms.isEmpty
      ? 0
      : rooms.map((r) => r.capacityMax).reduce((a, b) => a > b ? a : b);

  int get cheapestMinOrder => rooms.isEmpty
      ? 0
      : rooms.map((r) => r.minOrderPerPerson).reduce((a, b) => a < b ? a : b);

  String get hoursLabel =>
      '${jamDariMenit(openMinute)}–${jamDariMenit(closeMinute)}';
}

String _hm(int minute) => jamDariMenit(minute);

/// Ulasan publik di halaman tempat. [reviewerName] sudah disamarkan oleh
/// server bila penyewa memilih anonim.
@freezed
abstract class VenueReview with _$VenueReview {
  const factory VenueReview({
    required String bookingId,
    required int value,
    @Default([]) List<String> labels,
    String? comment,
    required String reviewerName,
    @Default(false) bool anonymous,
    String? reply,
    DateTime? repliedAt,
    required DateTime createdAt,
  }) = _VenueReview;

  factory VenueReview.fromJson(Map<String, dynamic> json) =>
      _$VenueReviewFromJson(json);
}

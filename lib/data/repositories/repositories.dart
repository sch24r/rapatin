import 'dart:typed_data';

import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';

/// Antarmuka data. Implementasi sekarang: `lib/data/dummy/` (in-memory,
/// meniru RPC & cron). Implementasi Supabase menyusul tanpa mengubah UI.
/// Setiap metode ke backend melempar `RuleViolation` bila aturan dilanggar.

abstract interface class AuthRepository {
  /// Pendengar perubahan sesi (masuk/keluar/ubah profil). Sengaja bukan
  /// `Listenable` Flutter supaya lapisan data bisa dipakai tool Dart murni.
  void addListener(void Function() listener);
  void removeListener(void Function() listener);

  Profile? get currentUser;

  /// Teks bantuan di halaman masuk (akun demo). Null di produksi.
  String? get demoHint;

  Future<Profile> signIn({required String email, required String password});

  Future<Profile> signUp({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    String? phone,
    String? campus,
  });

  Future<void> signOut();

  Future<Profile> updateProfile(Profile profile);

  /// Ganti rekening pencairan mitra (bank + nomor + nama pemilik).
  Future<Profile> updatePayoutAccount(BankAccount account);
}

abstract interface class OrganizationRepository {
  Future<List<Organization>> mine();
  Future<Organization> save(Organization organization);
  Future<void> delete(String id);
}

class BusySlot {
  const BusySlot(this.startsAt, this.endsAt);
  final DateTime startsAt;
  final DateTime endsAt;
}

abstract interface class VenueRepository {
  Stream<void> get changes;

  /// Tempat terverifikasi (untuk penyewa).
  Future<List<Venue>> listVerified();
  Future<Venue> byId(String id);

  /// Tempat milik mitra (tanpa batasan verifikasi). Null bila belum mendaftar.
  Future<Venue?> mine(String partnerId);

  /// Mitra membuat/memperbarui tempat. Perubahan awal berstatus `pending`.
  Future<Venue> save(Venue venue, {VenueContact? contact});

  /// Slot terisi (booking menahan ruang + blokir) untuk [roomId] pada [day].
  Future<List<BusySlot>> busySlots(String roomId, DateTime day);

  Future<List<SlotBlock>> blocks(String venueId);
  Future<SlotBlock> addBlock(SlotBlock block);
  Future<void> removeBlock(String id);
}

class NewBooking {
  const NewBooking({
    required this.organizationId,
    required this.roomId,
    required this.startsAt,
    required this.endsAt,
    required this.guestCount,
    required this.eventName,
    this.notes,
    required this.acceptedVenueRules,
  });
  final String organizationId;
  final String roomId;
  final DateTime startsAt;
  final DateTime endsAt;
  final int guestCount;
  final String eventName;
  final String? notes;
  final bool acceptedVenueRules;
}

class PaymentProofInput {
  const PaymentProofInput({
    required this.bytes,
    required this.transferredAmount,
    required this.senderBank,
    required this.senderAccountName,
  });
  final Uint8List bytes;
  final int transferredAmount;
  final String senderBank;
  final String senderAccountName;
}

abstract interface class BookingRepository {
  Stream<void> get changes;

  Future<List<BookingView>> forRenter();
  Future<List<BookingView>> forPartner();
  Future<BookingView> byId(String id);

  // Penyewa
  Future<BookingView> create(NewBooking booking);
  Future<BookingView> cancel(
    String bookingId, {
    String? reason,
    BankAccount? refundAccount,
  });
  Future<BookingView> submitProof(String bookingId, PaymentProofInput input);
  Future<BookingView> submitRefundAccount(
    String bookingId,
    BankAccount account,
  );
  Future<BookingView> requestReschedule(String bookingId, DateTime newStartsAt);
  Future<void> rate(
    String bookingId,
    int value,
    List<String> labels,
    String? comment,
  );

  // Mitra
  Future<BookingView> respond(
    String bookingId, {
    required bool accept,
    RejectReason? reason,
  });
  Future<BookingView> cancelAsPartner(String bookingId, String reason);
  Future<BookingView> respondReschedule(
    String requestId, {
    required bool approve,
  });
  Future<BookingView> checkIn(String code);

  // Sengketa (penyewa & mitra)
  Future<BookingView> openDispute(
    String bookingId,
    String description,
    List<String> evidencePaths,
  );
  Future<BookingView> respondDispute(
    String disputeId,
    String response,
    List<String> evidencePaths,
  );
}

abstract interface class PayoutRepository {
  Stream<void> get changes;
  Future<List<Payout>> forPartner();
}

abstract interface class NotificationRepository {
  Stream<void> get changes;
  Future<List<AppNotification>> mine();
  Future<void> markRead(String id);
  Future<void> markAllRead();
}

abstract interface class SettingsRepository {
  Stream<void> get changes;

  /// Untuk penyewa: hanya QRIS (tanpa rekening transfer keluar).
  Future<PaymentSettings> paymentSettings();
}

/// Aksi admin. Setiap metode = satu RPC bernama sama di SQL.
abstract interface class AdminRepository {
  Stream<void> get changes;
  Future<AdminSnapshot> load();

  Future<void> verifyPayment(
    String paymentId, {
    required bool accept,
    String? rejectReason,
  });
  Future<void> completeRefund(
    String cancellationId, {
    required String reference,
    required BankAccount sentFrom,
  });
  Future<void> markPayoutsPaid(
    List<String> payoutIds, {
    required String reference,
    required BankAccount sentFrom,
  });
  Future<void> verifyVenue(
    String venueId, {
    required bool approve,
    String? note,
  });
  Future<void> resolveDispute(
    String disputeId,
    DisputeOutcome outcome, {
    int? partialRefund,
    String? note,
  });
  Future<void> forceMajeure(String bookingId, String reason);
  Future<void> cancelBooking(String bookingId, String reason);

  /// QRIS: simpan (teks EMV statis), hapus, dan rekening transfer keluar.
  Future<void> setQris(String emv);
  Future<void> clearQris();
  Future<void> setDisbursementAccount(BankAccount account);

  // Bantuan
  Future<void> sendSupportMessage(String threadId, String body);
  Future<void> markThreadRead(String threadId);
}

/// Satu pembacaan lengkap untuk dashboard admin.
class AdminSnapshot {
  const AdminSnapshot({
    required this.now,
    required this.bookings,
    required this.venues,
    required this.payoutsList,
    required this.settings,
    required this.logs,
    required this.penaltyCounts,
    required this.threads,
    this.partners = const {},
  });

  final DateTime now;
  final List<BookingView> bookings;
  final List<Venue> venues;
  final List<Payout> payoutsList;
  final PaymentSettings settings;
  final List<AdminLog> logs;
  final Map<String, int> penaltyCounts;
  final List<SupportThread> threads;

  /// Profil mitra menurut id (untuk antrian verifikasi tempat).
  final Map<String, Profile> partners;
}

class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.fromAdmin,
    required this.body,
    required this.createdAt,
    this.read = true,
  });
  final String id;
  final bool fromAdmin;
  final String body;
  final DateTime createdAt;
  final bool read;
}

class SupportThread {
  const SupportThread({
    required this.id,
    required this.userName,
    required this.role,
    required this.subject,
    required this.messages,
    required this.needsReply,
  });
  final String id;
  final String userName;
  final UserRole role;
  final String subject;
  final List<SupportMessage> messages;
  final bool needsReply;
  int get unread => messages.where((m) => !m.fromAdmin && !m.read).length;
}

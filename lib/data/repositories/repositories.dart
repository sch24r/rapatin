import 'dart:typed_data';

import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../domain/voucher.dart';

/// Antarmuka data. Implementasi: `lib/data/supabase/` (produksi) dan
/// `lib/data/dummy/` (in-memory, meniru RPC & cron; demo dan test).
/// Setiap metode ke backend melempar `RuleViolation` bila aturan dilanggar.

/// Hasil membuka tautan dari email (konfirmasi daftar / reset kata sandi) yang
/// menunggu ditampilkan UI. Penjaga rute mengarahkan ke layar yang sesuai
/// sampai [AuthRepository.clearPendingLink] dipanggil.
enum AuthLinkEvent {
  /// Tautan konfirmasi daftar berhasil dan sesi sudah terbuka.
  emailConfirmed,

  /// Tautan reset kata sandi berhasil; pengguna wajib menetapkan kata sandi baru.
  passwordRecovery,

  /// Tautan tak bisa dipakai (sudah dipakai, kedaluwarsa, atau dibuka di
  /// browser/perangkat lain dari tempat memintanya).
  linkInvalid,
}

class AuthLink {
  const AuthLink(this.event, {this.reason});
  final AuthLinkEvent event;

  /// Kode aturan (`errors.dart`) untuk [AuthLinkEvent.linkInvalid]:
  /// `link_expired` atau `link_other_device`.
  final String? reason;
}

abstract interface class AuthRepository {
  /// Pendengar perubahan sesi (masuk/keluar/ubah profil). Sengaja bukan
  /// `Listenable` Flutter supaya lapisan data bisa dipakai tool Dart murni.
  void addListener(void Function() listener);
  void removeListener(void Function() listener);

  Profile? get currentUser;

  /// Pulihkan sesi tersimpan saat aplikasi dibuka (Supabase). Dummy: tidak
  /// melakukan apa-apa. Aman dipanggil berulang.
  Future<void> restore();

  /// Tautan email yang baru dibuka dan belum ditangani UI; null bila tak ada.
  AuthLink? get pendingLink;

  /// UI sudah menangani [pendingLink] (layar tujuan ditutup).
  void clearPendingLink();

  /// Proses tautan masuk (web: URL halaman saat dibuka). Mengabaikan URL yang
  /// bukan tautan auth. Hasilnya muncul di [pendingLink].
  Future<void> handleAuthLink(Uri uri);

  /// Tetapkan kata sandi baru pada sesi hasil tautan reset ([AuthLinkEvent.passwordRecovery]).
  Future<void> setNewPassword(String newPassword);

  /// Kirim ulang email konfirmasi daftar.
  Future<void> resendConfirmation(String email);

  /// Teks bantuan di halaman masuk (akun demo). Null di produksi.
  String? get demoHint;

  /// [role] (opsional): peran yang diharapkan layar masuk. Bila profil
  /// berperan lain, sesi dibuang tanpa pernah dipublikasikan ke pendengar dan
  /// dilempar `wrong_role`, jadi router tak sempat melihat akun yang salah.
  Future<Profile> signIn({
    required String email,
    required String password,
    UserRole? role,
  });

  Future<Profile> signUp({
    required UserRole role,
    required String name,
    required String email,
    required String password,
    String? phone,
    String? campus,
  });

  Future<void> signOut();

  /// Kirim tautan atur ulang kata sandi. Tidak membocorkan apakah email
  /// terdaftar (selalu sukses bila format email benar).
  Future<void> resetPassword(String email);

  /// Ganti kata sandi akun yang sedang masuk. Melempar `RuleViolation`
  /// (`invalid_credentials`/`weak_password`) bila ditolak.
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<Profile> updateProfile(Profile profile);

  /// Hapus akun = anonimkan data pribadi dan arsipkan data milik; riwayat
  /// booking/uang tetap. Ditolak (`account_in_use`) bila masih ada booking
  /// berjalan atau dana mitra belum cair. Sesi berakhir setelahnya.
  Future<void> deleteAccount();

  /// Ganti rekening pencairan mitra (bank + nomor + nama pemilik).
  Future<Profile> updatePayoutAccount(BankAccount account);
}

abstract interface class OrganizationRepository {
  Stream<void> get changes;
  Future<List<Organization>> mine();
  Future<Organization> save(Organization organization);

  /// "Hapus" = arsip. Ditolak (`org_in_use`) bila masih ada booking berjalan;
  /// booking lama tetap menampilkan nama organisasi.
  Future<void> archive(String id);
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

  /// Mitra membuat/memperbarui data tempat saja (nama, alamat, jam, foto,
  /// fasilitas, aturan, kontak). Ruang, menu, dan promo di [venue] diabaikan:
  /// pakai `saveRoom`/`saveMenuItem`/`savePromo`. Tempat baru berstatus
  /// `pending`; tempat yang ditolak diajukan ulang.
  Future<Venue> saveVenue(Venue venue, {VenueContact? contact});

  /// Ulasan publik sebuah tempat, terbaru dulu. Nama sudah disamarkan bila
  /// penyewa memilih anonim.
  Future<List<VenueReview>> reviews(
    String venueId, {
    int limit = 20,
    int offset = 0,
  });

  /// Mitra membalas ulasan di tempatnya; [reply] kosong/null menghapus balasan.
  Future<void> replyReview(String bookingId, String? reply);

  /// Kontak tempat milik mitra (`venue_contacts`, hanya pemilik yang boleh baca).
  Future<VenueContact?> myContact();

  /// Slot terisi (booking menahan ruang + blokir) untuk [roomId] pada [day].
  Future<List<BusySlot>> busySlots(String roomId, DateTime day);

  Future<List<SlotBlock>> blocks(String venueId);
  Future<SlotBlock> addBlock(SlotBlock block);
  Future<void> removeBlock(String id);

  // Operasi granular per baris (satu tabel per metode di Supabase). Hanya
  // untuk tempat milik mitra yang sedang masuk.
  Future<Room> saveRoom(Room room);

  /// Arsip ruang (riwayat booking tetap). Ditolak (`room_in_use`) bila masih
  /// ada booking berjalan.
  Future<void> archiveRoom(String roomId);
  Future<MenuItem> saveMenuItem(MenuItem item);
  Future<void> deleteMenuItem(String id);
  Future<Promo> savePromo(Promo promo);

  /// Promo dinonaktifkan dan diarsipkan (booking lama tetap merujuknya).
  Future<void> archivePromo(String id);

  /// Mitra menutup tempatnya. Ditolak (`venue_in_use`) bila ada booking berjalan.
  Future<void> archiveMine();

  /// Buka kembali tempat yang ia tutup sendiri. Ditolak (`venue_suspended`)
  /// bila admin yang menyuspendnya.
  Future<void> reopenMine();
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
    this.voucherId,
  });
  final String organizationId;
  final String roomId;
  final DateTime startsAt;
  final DateTime endsAt;
  final int guestCount;
  final String eventName;
  final String? notes;
  final bool acceptedVenueRules;
  final String? voucherId;
}

/// Satu klaim voucher (untuk dashboard admin).
typedef ClaimRecord = ({String voucherId, String userId, DateTime claimedAt});

abstract interface class VoucherRepository {
  Stream<void> get changes;

  /// Voucher milik penyewa yang login, terbaru dulu.
  Future<List<VoucherClaim>> mine();
  Future<void> claim(String code);
}

/// Berkas bukti sengketa (foto). Implementasi repository yang mengunggahnya
/// ke penyimpanan dan mengubahnya jadi path.
class EvidenceFile {
  const EvidenceFile({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;
}

class PaymentProofInput {
  const PaymentProofInput({
    required this.bytes,
    required this.senderBank,
    required this.senderAccountName,
  });
  final Uint8List bytes;
  final String senderBank;
  final String senderAccountName;
}

abstract interface class BookingRepository {
  Stream<void> get changes;

  Future<List<BookingView>> forRenter();
  Future<List<BookingView>> forPartner();
  Future<BookingView> byId(String id);

  /// Peringatan akun milik penyewa yang masuk (terbaru dulu).
  Future<List<RenterWarning>> myWarnings();

  /// Penalti mitra yang masuk (terbaru dulu).
  Future<List<PartnerPenalty>> myPenalties();

  // Penyewa
  Future<BookingView> create(NewBooking booking);
  Future<BookingView> cancel(
    String bookingId, {
    String? reason,
    BankAccount? refundAccount,
  });
  Future<BookingView> submitProof(String bookingId, PaymentProofInput input);

  /// Bukti bayar ganti rugi sengketa (`submit_damages_proof`).
  Future<BookingView> submitDamagesProof(
    String disputeId,
    PaymentProofInput input,
  );
  Future<BookingView> submitRefundAccount(
    String bookingId,
    BankAccount account,
  );
  Future<BookingView> requestReschedule(String bookingId, DateTime newStartsAt);

  /// Penyewa mengubah pilihan tampil/samar namanya di ulasan yang sudah ia kirim.
  Future<void> setRatingAnonymous(String bookingId, bool anonymous);

  /// [anonymous]: nama penyewa disamarkan ("B*** S***") di ulasan publik.
  Future<void> rate(
    String bookingId,
    int value,
    List<String> labels,
    String? comment, {
    bool anonymous = false,
  });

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
  /// [damages]: ganti rugi yang diminta mitra (hanya laporan mitra).
  Future<BookingView> openDispute(
    String bookingId,
    String description,
    List<EvidenceFile> evidence, {
    int? damages,
  });
  Future<BookingView> respondDispute(
    String disputeId,
    String response,
    List<EvidenceFile> evidence,
  );
}

abstract interface class PayoutRepository {
  Stream<void> get changes;
  Future<List<Payout>> forPartner();

  /// Riwayat mitra mengganti rekening pencairan, terbaru dulu.
  Future<List<PayoutAccountChange>> accountChanges();

  /// Koreksi rekening oleh admin atas item milik mitra ini, terbaru dulu.
  Future<List<RecipientCorrection>> myCorrections();
}

/// Tempat favorit penyewa (`venue_favorites`, RLS: milik sendiri).
abstract interface class FavoriteRepository {
  Stream<void> get changes;
  Future<Set<String>> ids();
  Future<void> add(String venueId);
  Future<void> remove(String venueId);
}

abstract interface class NotificationRepository {
  Stream<void> get changes;
  Future<List<AppNotification>> mine();
  Future<void> markRead(String id);
  Future<void> markAllRead();

  /// "Hapus" notifikasi = sembunyikan dari daftar milik sendiri.
  Future<void> dismiss(String id);
  Future<void> dismissAll();
}

abstract interface class SettingsRepository {
  Stream<void> get changes;

  /// Untuk penyewa: hanya QRIS (tanpa rekening transfer keluar).
  Future<PaymentSettings> paymentSettings();

  /// QRIS milik booking (dikunci saat booking dibuat), bukan QRIS aktif.
  Future<PaymentSettings> bookingQris(String bookingId);

  /// QRIS milik ganti rugi sengketa (dikunci saat keputusan `damages`).
  Future<PaymentSettings> damagesQris(String disputeId);
}

/// Chat bantuan sisi pengguna (penyewa & mitra). Admin memakai
/// [AdminRepository.sendSupportMessage].
abstract interface class SupportRepository {
  Stream<void> get changes;

  /// Percakapan milik pengguna, terbaru dulu.
  Future<List<SupportThread>> mine();

  /// Mulai percakapan baru dengan pesan pertama. [subject] ringkas (maks. 150).
  Future<SupportThread> open({required String subject, required String body});

  /// Kirim pesan ke percakapan milik sendiri; admin perlu membalas lagi.
  Future<SupportThread> send(String threadId, String body);

  /// Tandai balasan admin sebagai sudah dibaca.
  Future<void> markRead(String threadId);
}

/// Aksi admin. Umumnya satu metode = satu RPC di SQL (`verifyPayment` →
/// `verify_payment`); `forceMajeure` dan `cancelBooking` berbagi
/// `cancel_booking`, dan `load()` menggabungkan beberapa query.
abstract interface class AdminRepository {
  Stream<void> get changes;
  Future<AdminSnapshot> load();

  /// [amount] = nominal yang masuk menurut admin (wajib saat [accept]).
  Future<void> verifyPayment(
    String paymentId, {
    required bool accept,
    String? rejectReason,
    int? amount,
  });

  /// Terbitkan QRIS dinamis untuk sisa tagihan booking yang dibayar sebagian.
  Future<void> issueTopupQris(String bookingId);

  /// Koreksi nominal pembayaran valid yang salah diisi (booking belum lunas).
  Future<void> correctPaymentAmount(
    String paymentId,
    int amount, {
    String? note,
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
    int? damages,
  });

  /// Admin menetapkan nominal ganti rugi yang masuk (atau menolak buktinya).
  Future<void> verifyDamages(
    String paymentId,
    bool accept, {
    String? rejectReason,
    int? amount,
  });
  Future<void> forwardDamages(String disputeId, String reference);
  Future<void> waiveDamages(String disputeId, String reason);
  Future<void> forceMajeure(String bookingId, String reason);

  /// Force majeure untuk banyak booking sekaligus (`force_majeure_bulk`):
  /// atomik, semua berhasil atau tak satu pun.
  Future<void> forceMajeureBulk(List<String> bookingIds, String reason);

  /// Suspend tempat (tersembunyi dari penyewa; riwayat tetap). Dicatat di log.
  Future<void> suspendVenue(String venueId, String reason);

  /// Buka kembali tempat yang disuspend (atau ditutup mitra). Dicatat di log.
  Future<void> reopenVenue(String venueId);

  /// Suspend/aktifkan akun penyewa atau mitra (bukan admin). [reason] wajib
  /// saat suspend. Dicatat di log; riwayat tetap.
  Future<void> setUserSuspended(
    String userId, {
    required bool suspend,
    String? reason,
  });
  Future<void> cancelBooking(String bookingId, String reason);

  /// Pindahkan satu booking ke QRIS aktif (QRIS lamanya tak bisa dipakai lagi).
  Future<void> moveBookingQris(String bookingId, String reason);

  /// Sama, untuk ganti rugi sengketa.
  Future<void> moveDamagesQris(String disputeId, String reason);

  /// Pindahkan semua transaksi berjalan di [versionId] ke QRIS aktif.
  /// Mengembalikan jumlah yang dipindah.
  Future<int> moveQrisBulk(String versionId, String reason);

  /// Batalkan booking belum bayar di [versionId]. Yang sudah ada uang/bukti
  /// dilewati (hitung di `skipped`).
  Future<({int cancelled, int skipped})> cancelBookingsByQris(
    String versionId,
    String reason,
  );

  /// Koreksi rekening tujuan yang belum final. Wajib [threadId]: thread Bantuan
  /// milik pemilik yang berisi pesannya sesudah transaksi dibuat.
  Future<void> correctRecipient({
    required RecipientKind kind,
    required String itemId,
    required String? threadId,
    required BankAccount account,
    required String reason,
  });

  /// Sembunyikan / tampilkan kembali ulasan di daftar publik. [reason] wajib
  /// saat menyembunyikan; dicatat di log. Data ulasan tidak dihapus.
  Future<void> hideReview(
    String bookingId, {
    required bool hidden,
    String? reason,
  });

  /// QRIS: simpan (teks EMV statis), hapus, dan rekening transfer keluar.
  Future<void> setQris(String emv);
  Future<void> clearQris();
  Future<void> setDisbursementAccount(BankAccount account);

  /// Buat ([Voucher.id] kosong) atau ubah voucher. Kode tak bisa diubah.
  Future<void> saveVoucher(Voucher voucher);
  Future<void> setVoucherActive(String id, bool active);

  /// Hapus lunak; klaim yang belum terpakai ikut hilang dari penyewa.
  Future<void> deleteVoucher(String id);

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
    this.renterWarnings = const [],
    this.partnerPenalties = const [],
    this.partners = const {},
    this.users = const [],
    this.qrisVersions = const [],
    this.corrections = const [],
    this.vouchers = const [],
    this.voucherClaims = const [],
  });

  final DateTime now;
  final List<BookingView> bookings;
  final List<Venue> venues;
  final List<Payout> payoutsList;
  final PaymentSettings settings;
  final List<AdminLog> logs;
  final Map<String, int> penaltyCounts;
  final List<SupportThread> threads;

  /// Semua peringatan penyewa (3 = penyewa bermasalah).
  final List<RenterWarning> renterWarnings;

  /// Semua penalti mitra (3 = mitra bermasalah di admin).
  final List<PartnerPenalty> partnerPenalties;

  /// Profil mitra menurut id (untuk antrian verifikasi tempat).
  final Map<String, Profile> partners;

  /// Semua penyewa dan mitra (manajemen pengguna). Admin tidak termasuk.
  final List<Profile> users;

  /// Semua versi QRIS yang pernah dipasang (terlama dulu).
  final List<QrisVersion> qrisVersions;

  /// Riwayat koreksi rekening tujuan oleh admin.
  final List<RecipientCorrection> corrections;

  /// Semua voucher, terbaru dulu.
  final List<Voucher> vouchers;
  final List<ClaimRecord> voucherClaims;
}

/// Satu pesan bantuan. [read] = sudah dibaca penerimanya: admin untuk pesan
/// pengguna, pengguna untuk pesan admin.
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

  SupportMessage copyWith({bool? read}) => SupportMessage(
    id: id,
    fromAdmin: fromAdmin,
    body: body,
    createdAt: createdAt,
    read: read ?? this.read,
  );
}

class SupportThread {
  const SupportThread({
    required this.id,
    required this.userId,
    required this.userName,
    required this.role,
    required this.subject,
    required this.messages,
    required this.needsReply,
  });
  final String id;
  final String userId;
  final String userName;
  final UserRole role;
  final String subject;
  final List<SupportMessage> messages;
  final bool needsReply;

  /// Pesan pengguna yang belum dibaca admin.
  int get unread => messages.where((m) => !m.fromAdmin && !m.read).length;

  /// Balasan admin yang belum dibaca pengguna.
  int get unreadForUser => messages.where((m) => m.fromAdmin && !m.read).length;

  DateTime get lastAt => messages.isEmpty
      ? DateTime.fromMillisecondsSinceEpoch(0)
      : messages.last.createdAt;

  SupportThread copyWith({List<SupportMessage>? messages, bool? needsReply}) =>
      SupportThread(
        id: id,
        userId: userId,
        userName: userName,
        role: role,
        subject: subject,
        messages: messages ?? this.messages,
        needsReply: needsReply ?? this.needsReply,
      );
}

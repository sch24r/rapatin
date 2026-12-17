import '../core/policy/booking_policy.dart';
import '../core/policy/booking_rules.dart';
import '../domain/account.dart';
import '../domain/booking.dart';
import '../domain/enums.dart';
import '../data/repositories/repositories.dart' show SupportThread;
import '../domain/venue.dart';

/// Item antrian dashboard admin. Semuanya pembungkus tipis di atas model
/// domain bersama (`lib/domain`); aturan & tenggat dihitung dari
/// `BookingPolicy`/`BookingRules`, bukan angka di UI.

/// Status antrian verifikasi bukti bayar (dari `PaymentStatus`).
enum StatusAntrian { menunggu, selesai, ditolak }

/// Rekening untuk ditampilkan (bank, nomor, atas nama).
class Rekening {
  const Rekening(this.bank, this.nomor, this.atasNama);
  final String bank;
  final String nomor;
  final String atasNama;

  String get ringkas => nomor.length < 4
      ? '$bank · $atasNama'
      : '$bank ••${nomor.substring(nomor.length - 4)}';
}

/// Bukti bayar yang diunggah penyewa.
class Verifikasi {
  const Verifikasi(this.booking, this.payment);

  final BookingView booking;
  final Payment payment;

  String get namaPenyewa => booking.renterName;
  DateTime get diunggah => payment.uploadedAt;

  /// Nominal yang ditetapkan admin (null sampai diverifikasi).
  int? get nominalMasuk => payment.confirmedAmount;
  String get bankPengirim => payment.senderBank;
  String get namaPengirim => payment.senderAccountName;
  DateTime? get diproses => payment.verifiedAt;
  String? get alasanTolak => payment.rejectReason;

  StatusAntrian get status => switch (payment.status) {
    PaymentStatus.pending => StatusAntrian.menunggu,
    PaymentStatus.valid => StatusAntrian.selesai,
    PaymentStatus.rejected => StatusAntrian.ditolak,
  };

  /// Tagihan yang masih terbuka untuk bukti ini: seluruh sisa booking.
  int get sisaTagihan =>
      booking.booking.totalAmount - booking.booking.paidAmount;

  /// Target 30 menit pada jam kerja admin.
  DateTime get tenggat => BookingRules.adminVerifyTarget(diunggah);

  @override
  bool operator ==(Object other) =>
      other is Verifikasi && other.payment.id == payment.id;
  @override
  int get hashCode => payment.id.hashCode;
}

/// Pembatalan yang perlu dikembalikan dananya.
class Refund {
  const Refund(this.booking, this.cancellation);

  final BookingView booking;
  final Cancellation cancellation;

  String get namaPenyewa => booking.renterName;
  DateTime get diajukan => cancellation.requestedAt;
  String get alasan => cancellation.reason ?? '—';

  /// Rekening tujuan refund yang diisi penyewa (nama pemilik wajib).
  Rekening get rekening => Rekening(
    cancellation.refundBank ?? '—',
    cancellation.refundAccountNumber ?? '—',
    cancellation.refundAccountName ?? '—',
  );
  RefundStatus get status => cancellation.status;
  int get nominal => cancellation.refundAmount;
  DateTime get tenggat => cancellation.refundDeadline;
  String? get referensi => cancellation.transferReference;
  DateTime? get selesaiAt => cancellation.completedAt;
  bool get forceMajeure => cancellation.forceMajeure;
  CancelledBy get oleh => cancellation.cancelledBy;

  @override
  bool operator ==(Object other) =>
      other is Refund && other.cancellation.id == cancellation.id;
  @override
  int get hashCode => cancellation.id.hashCode;
}

/// Dana mitra yang dicairkan admin.
class Pencairan {
  const Pencairan(this.booking, this.payout);

  final BookingView booking;
  final Payout payout;

  Rekening get rekening => Rekening(
    payout.recipientBank,
    payout.recipientAccountNumber,
    payout.recipientAccountName,
  );

  PayoutStatus get status => payout.status;
  int get kotor => payout.gross;
  int get nominal => payout.net;
  DateTime get siapCairAt => payout.readyAt;
  DateTime get tenggat => payout.adminDeadline;
  String? get referensi => payout.transferReference;
  DateTime? get dicairkanAt => payout.paidAt;

  @override
  bool operator ==(Object other) =>
      other is Pencairan && other.payout.id == payout.id;
  @override
  int get hashCode => payout.id.hashCode;
}

/// Ruang pada pengajuan tempat (tampilan tabel).
class RuangPengajuan {
  const RuangPengajuan(this.room);
  final Room room;

  String get nama => room.name;
  int get kapasitasMin => room.capacityMin;
  int get kapasitasMaks => room.capacityMax;
  int get sewaPerJam => room.hourlyRate;
  int get minOrderPerOrang => room.minOrderPerPerson;
  int get batasDurasiJam => room.maxDurationHours;
}

/// Pemilik/pengelola tempat (profil mitra).
class Pengelola {
  const Pengelola(this.profile);
  final Profile? profile;

  String get nama => profile?.name ?? '—';
  String get email => profile?.email ?? '—';
  String get hp => profile?.phone ?? '—';
  Rekening get rekening {
    final r = profile?.payoutAccount;
    return Rekening(
      r?.bank ?? '—',
      r?.accountNumber ?? '—',
      r?.accountName ?? '—',
    );
  }
}

/// Tempat yang didaftarkan mitra beserta pengelolanya.
class PengajuanTempat {
  const PengajuanTempat(this.venue, this._profile);

  final Venue venue;
  final Profile? _profile;

  Pengelola get pengelola => Pengelola(_profile);

  VerificationStatus get status => venue.verification;
  String get nama => venue.name;
  String get area => venue.area;
  String get alamat => venue.address;
  String get kontakWa => _profile?.phone ?? '—';
  int get jamBuka => venue.openMinute ~/ 60;
  int get jamTutup => venue.closeMinute ~/ 60;
  List<Facility> get fasilitas => venue.roomFacilities;
  String get deskripsi => venue.description ?? '—';
  List<String> get foto => venue.photos;
  List<RuangPengajuan> get ruang => [
    for (final r in venue.rooms) RuangPengajuan(r),
  ];
  String? get catatan => venue.verificationNote;
  DateTime? get diverifikasiAt => venue.verifiedAt;
  bool get disuspend => venue.archivedAt != null;
  DateTime get dibuat =>
      venue.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  /// Verifikasi tempat: 24 jam sejak didaftarkan.
  DateTime get tenggat => dibuat.add(const Duration(hours: 24));

  @override
  bool operator ==(Object other) =>
      other is PengajuanTempat && other.venue.id == venue.id;
  @override
  int get hashCode => venue.id.hashCode;
}

/// Sengketa beserta booking-nya.
class Sengketa {
  const Sengketa(this.booking, this.dispute);

  final BookingView booking;
  final Dispute dispute;

  bool get terbuka => dispute.status == DisputeStatus.open;

  /// Bukti bayar ganti rugi dari penyewa yang belum diverifikasi admin.
  List<Payment> get buktiGantiRugiMenunggu => [
    for (final p in booking.damagesPayments)
      if (p.disputeId == dispute.id && p.status == PaymentStatus.pending) p,
  ];

  bool get menungguVerifikasiGantiRugi =>
      dispute.hasDamages && buktiGantiRugiMenunggu.isNotEmpty;

  /// Ganti rugi lewat tenggat dan belum lunas/dibebaskan (penyewa diblokir).
  bool get gantiRugiMenunggak => dispute.blocksRenter;

  /// Admin masih harus bertindak: memutuskan, memverifikasi bukti, atau menindak tunggakan.
  bool get perluTindakan =>
      terbuka || menungguVerifikasiGantiRugi || gantiRugiMenunggak;

  @override
  bool operator ==(Object other) =>
      other is Sengketa && other.dispute.id == dispute.id;
  @override
  int get hashCode => dispute.id.hashCode;
}

/// Kebijakan angka yang dipakai UI admin.
abstract final class AdminPolicy {
  static const penaltyWarning = BookingPolicy.penaltyWarningCount;
}

/// Pembantu tampilan untuk [BookingView] di dashboard admin.
extension AdminBookingX on BookingView {
  String get eventName => booking.eventName;
  int get guestCount => booking.guestCount;
  int get total => booking.totalAmount;
  DateTime get startsAt => booking.startsAt;
  DateTime get endsAt => booking.endsAt;
  double get hours => booking.durationHours;
  int get roomFee => booking.roomFee;
  int get minOrderTotal => booking.minOrderTotal;
  int get discount => booking.discount;
  int get uniqueCode => booking.uniqueCode;
  bool get isPaid =>
      status == BookingStatus.paid || status == BookingStatus.completed;
}

/// Kode booking pertama yang disebut di subjek/pesan percakapan.
extension SupportThreadX on SupportThread {
  static final _polaKode = RegExp(r'RPT-\d{4}');

  String? get kodeBooking {
    final m = _polaKode.firstMatch(subject);
    if (m != null) return m.group(0);
    for (final p in messages) {
      final k = _polaKode.firstMatch(p.body);
      if (k != null) return k.group(0);
    }
    return null;
  }

  String get peranLabel => role == UserRole.partner ? 'Mitra' : 'Penyewa';
}

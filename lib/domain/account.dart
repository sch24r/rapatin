import 'package:freezed_annotation/freezed_annotation.dart';

import 'bank_account.dart';
import 'enums.dart';

part 'account.freezed.dart';
part 'account.g.dart';

@freezed
abstract class Profile with _$Profile {
  const Profile._();
  const factory Profile({
    required String id,
    required UserRole role,
    required String name,
    required String email,
    String? phone,
    String? campus,

    /// Peran pengelola di tempat (mitra): Pemilik / Manajer / Staf.
    String? partnerPosition,
    String? avatarPath,

    /// Rekening pencairan (mitra).
    BankAccount? payoutAccount,
    DateTime? createdAt,

    /// Disuspend admin: tidak bisa masuk. Riwayat tetap.
    DateTime? suspendedAt,
    String? suspendReason,

    /// Akun dihapus pemiliknya (data pribadi sudah dianonimkan).
    DateTime? deletedAt,
  }) = _Profile;

  factory Profile.fromJson(Map<String, dynamic> json) =>
      _$ProfileFromJson(json);

  bool get isSuspended => suspendedAt != null;
  bool get isDeleted => deletedAt != null;

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  String get initials {
    final w = name.trim().split(RegExp(r'\s+'));
    if (w.first.isEmpty) return '?';
    if (w.length >= 2) return '${w[0][0]}${w[1][0]}'.toUpperCase();
    final k = w.first;
    return (k.length >= 2 ? k.substring(0, 2) : k).toUpperCase();
  }
}

@freezed
abstract class Organization with _$Organization {
  const Organization._();
  const factory Organization({
    required String id,
    required String ownerId,
    required String name,
    @Default('Organisasi') String type,
    @Default('Ketua') String position,
    String? campus,
    int? groupSize,
    int? budgetPerPerson,
    DateTime? archivedAt,
  }) = _Organization;

  factory Organization.fromJson(Map<String, dynamic> json) =>
      _$OrganizationFromJson(json);

  String get summary => '$name · $position';
}

@freezed
abstract class PaymentSettings with _$PaymentSettings {
  const PaymentSettings._();
  const factory PaymentSettings({
    /// Teks EMV QRIS statis. `null` = belum ada → penyewa tidak bisa bertransaksi.
    String? qrisEmv,
    String? merchantName,
    String? nmid,

    /// Versi QRIS aktif (transaksi baru mengunci versi ini).
    String? qrisVersionId,
    String? updatedBy,
    DateTime? updatedAt,

    /// Rekening Rapatin untuk transfer keluar (refund & pencairan).
    BankAccount? disbursementAccount,
  }) = _PaymentSettings;

  factory PaymentSettings.fromJson(Map<String, dynamic> json) =>
      _$PaymentSettingsFromJson(json);

  bool get hasQris => qrisEmv != null && qrisEmv!.isNotEmpty;

  /// Nama penerima pembayaran: nama merchant (tag 59) dari QRIS admin, bukan
  /// nama tetap. Cadangan `QRIS Rapatin` bila QRIS belum dipasang.
  String get payeeName {
    final n = merchantName?.trim();
    return n == null || n.isEmpty ? 'QRIS Rapatin' : n;
  }

  /// `NAMA MERCHANT · NMID ID1020…` bila NMID ada.
  String get payeeLabel => nmid == null ? payeeName : '$payeeName · NMID $nmid';
}

@freezed
abstract class AppNotification with _$AppNotification {
  const AppNotification._();
  const factory AppNotification({
    required String id,
    required String recipientId,
    required NotificationType type,
    required String title,
    required String body,
    required DateTime createdAt,
    String? bookingId,
    @Default({}) Map<String, dynamic> data,
    DateTime? readAt,

    /// Disembunyikan pengguna ("hapus"); baris tetap ada.
    DateTime? dismissedAt,
  }) = _AppNotification;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      _$AppNotificationFromJson(json);

  bool get isUnread => readAt == null;
}

@freezed
abstract class AdminLog with _$AdminLog {
  const factory AdminLog({
    required String id,
    required String adminId,
    required String action,
    required String tableName,
    required String rowId,
    required DateTime createdAt,
    String? note,
  }) = _AdminLog;

  factory AdminLog.fromJson(Map<String, dynamic> json) =>
      _$AdminLogFromJson(json);
}

/// Satu QRIS yang pernah/sedang dipakai. Tidak pernah diubah; transaksi mengunci
/// versinya saat dibuat, jadi QRIS baru hanya berlaku untuk transaksi berikutnya.
@freezed
abstract class QrisVersion with _$QrisVersion {
  const factory QrisVersion({
    required String id,
    required String qrisEmv,
    String? merchantName,
    String? nmid,
    required DateTime createdAt,
  }) = _QrisVersion;

  factory QrisVersion.fromJson(Map<String, dynamic> json) =>
      _$QrisVersionFromJson(json);
}

/// Jenis rekening tujuan yang bisa dikoreksi admin.
enum RecipientKind { payout, refund, damages }

/// Riwayat koreksi rekening tujuan oleh admin (bukti: thread Bantuan pemilik).
@freezed
abstract class RecipientCorrection with _$RecipientCorrection {
  const factory RecipientCorrection({
    required String id,
    required RecipientKind kind,
    required String itemId,
    required String bookingId,
    required String ownerId,
    required String threadId,
    required String lastMessageId,
    String? oldBank,
    String? oldAccountNumber,
    String? oldAccountName,
    required String newBank,
    required String newAccountNumber,
    required String newAccountName,
    required String reason,
    required String adminId,
    required DateTime createdAt,
  }) = _RecipientCorrection;

  factory RecipientCorrection.fromJson(Map<String, dynamic> json) =>
      _$RecipientCorrectionFromJson(json);
}

/// Satu kali mitra mengganti rekening pencairan (`payout_account_changes`).
class PayoutAccountChange {
  const PayoutAccountChange({
    required this.id,
    required this.changedAt,
    required this.baru,
    this.lama,
  });

  final String id;
  final DateTime changedAt;
  final BankAccount? lama;
  final BankAccount baru;

  factory PayoutAccountChange.fromJson(Map<String, dynamic> j) {
    BankAccount? akun(String p, {bool wajib = false}) {
      final bank = j['${p}_bank'] as String?;
      if (bank == null || bank.isEmpty) return null;
      return BankAccount(
        bank: bank,
        accountNumber: j['${p}_account_number'] as String?,
        accountName: (j['${p}_account_name'] as String?) ?? '',
      );
    }

    return PayoutAccountChange(
      id: j['id'] as String,
      changedAt: DateTime.parse(j['changed_at'] as String),
      lama: akun('old'),
      baru: akun('new')!,
    );
  }
}

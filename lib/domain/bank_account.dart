import 'package:freezed_annotation/freezed_annotation.dart';

part 'bank_account.freezed.dart';
part 'bank_account.g.dart';

/// Bank atau e-wallet dengan nama pemilik. Dipakai untuk rekening refund
/// penyewa, rekening pencairan mitra, dan rekening transfer keluar admin.
@freezed
abstract class BankAccount with _$BankAccount {
  const BankAccount._();
  const factory BankAccount({
    required String bank,
    required String accountName,
    String? accountNumber,
  }) = _BankAccount;

  factory BankAccount.fromJson(Map<String, dynamic> json) =>
      _$BankAccountFromJson(json);

  String get masked {
    final n = accountNumber;
    if (n == null || n.length < 4) return '$bank · a.n. $accountName';
    return '$bank ••${n.substring(n.length - 4)} · a.n. $accountName';
  }
}

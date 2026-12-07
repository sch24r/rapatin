// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bank_account.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_BankAccount _$BankAccountFromJson(Map<String, dynamic> json) => _BankAccount(
  bank: json['bank'] as String,
  accountName: json['account_name'] as String,
  accountNumber: json['account_number'] as String?,
);

Map<String, dynamic> _$BankAccountToJson(_BankAccount instance) =>
    <String, dynamic>{
      'bank': instance.bank,
      'account_name': instance.accountName,
      'account_number': ?instance.accountNumber,
    };

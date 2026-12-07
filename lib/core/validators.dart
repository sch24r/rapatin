/// Aturan isian yang sama untuk penyewa, mitra, dan admin.
abstract final class Validators {
  /// Alasan (batal, tolak, sengketa, force majeure): minimal 10 karakter.
  static const minReason = 10;
  static const minAccountName = 3;
  static const ewallets = {'GoPay', 'OVO', 'DANA', 'ShopeePay'};

  static bool isEwallet(String? bank) => ewallets.contains(bank);

  static bool reasonOk(String s) => s.trim().length >= minReason;
  static String get reasonHint => 'Tulis minimal $minReason karakter.';

  static bool accountNameOk(String s) => s.trim().length >= minAccountName;

  /// Pesan galat nomor rekening/e-wallet, atau null bila valid.
  static String? accountNumber(String? raw) {
    final t = (raw ?? '').trim();
    if (t.isEmpty) return 'Wajib diisi.';
    if (!RegExp(r'^[0-9]{8,20}$').hasMatch(t)) {
      return 'Isi 8–20 angka, tanpa spasi atau titik.';
    }
    return null;
  }

  static String? accountName(String? raw) => accountNameOk(raw ?? '')
      ? null
      : 'Tulis nama pemilik rekening (minimal $minAccountName huruf).';
}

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

  /// Satu-satunya aturan kata sandi (daftar, atur ulang, ubah): min. 8 karakter.
  static const minPassword = 8;

  static String? password(String raw) => raw.length >= minPassword
      ? null
      : 'Kata sandi minimal $minPassword karakter.';

  /// Nama orang minimal 3 huruf (daftar & edit profil memakai aturan sama).
  static const minName = 3;

  /// Nomor HP Indonesia: 08…, 628…, atau +628… (spasi/strip diabaikan).
  static final _hp = RegExp(r'^(\+62|62|0)8\d{7,11}$');

  static String normalizePhone(String raw) =>
      raw.replaceAll(RegExp(r'[\s-]'), '');

  /// Pesan galat nama/HP pendaftaran, atau null bila valid.
  static String? signUpProfile({required String name, required String phone}) {
    if (name.trim().length < minName) {
      return 'Nama minimal $minName huruf.';
    }
    if (!_hp.hasMatch(normalizePhone(phone))) {
      return 'Isi nomor HP Indonesia yang aktif, mis. 0812xxxxxxx.';
    }
    return null;
  }

  static String? accountName(String? raw) => accountNameOk(raw ?? '')
      ? null
      : 'Tulis nama pemilik rekening (minimal $minAccountName huruf).';
}

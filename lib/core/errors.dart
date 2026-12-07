/// Pelanggaran aturan bisnis. [code] sama dengan pesan `raise exception` di
/// RPC SQL, supaya UI bisa memetakan galat dari backend dummy dan Supabase.
class RuleViolation implements Exception {
  const RuleViolation(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

/// Pesan galat ramah untuk UI.
String errorMessage(Object e) =>
    e is RuleViolation ? e.message : 'Terjadi kesalahan. Coba lagi.';

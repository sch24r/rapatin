import '../../data/models.dart';
import '../admin_data.dart';

/// Isi seluruh data dashboard pada satu waktu.
class AdminSnapshot {
  const AdminSnapshot({
    required this.waktu,
    required this.bookings,
    required this.verifikasi,
    required this.refund,
    required this.pencairan,
    required this.tempat,
    required this.chat,
  });

  /// Waktu data diambil. Dipakai untuk "hari ini" dan "bulan ini".
  final DateTime waktu;
  final List<Booking> bookings;
  final List<Verifikasi> verifikasi;
  final List<Refund> refund;
  final List<Pencairan> pencairan;
  final List<PengajuanTempat> tempat;
  final List<Percakapan> chat;
}

/// Galat yang pesannya aman ditampilkan ke admin.
class AdminRepoException implements Exception {
  const AdminRepoException(this.pesan);
  final String pesan;

  @override
  String toString() => pesan;
}

/// Pesan galat untuk ditampilkan di UI.
String pesanGalat(Object e) => e is AdminRepoException
    ? e.pesan
    : 'Terjadi kesalahan yang tidak terduga. Coba lagi.';

/// Sumber data dashboard admin.
///
/// Sekarang dipakai `DummyAdminRepository` (data contoh di memori). Di tahap 2
/// diganti implementasi Supabase:
/// - [muat]: select dari tabel booking, pembayaran, pembatalan, pencairan,
///   tempat, dan chat (dibatasi RLS `is_admin()`).
/// - aksi: memanggil fungsi RPC `admin_*` (poin A12) yang mengubah status,
///   menulis `notifikasi` dan `log_admin` dalam satu transaksi.
///
/// Setelah aksi berhasil, `AdminStore` memanggil [muat] ulang, jadi
/// implementasi tidak perlu mengembalikan data baru.
abstract interface class AdminRepository {
  Future<AdminSnapshot> muat();

  /// RPC `admin_terima_pembayaran`: booking jadi lunas, pencairan dibuat
  /// berstatus ditahan sampai `batas_pembatalan`.
  Future<void> terimaPembayaran(Verifikasi v);

  /// RPC `admin_tolak_pembayaran`: booking kembali menunggu pembayaran.
  Future<void> tolakPembayaran(Verifikasi v, String alasan);

  /// RPC `admin_selesaikan_refund`.
  Future<void> selesaikanRefund(Refund r, String referensi);

  /// RPC `admin_cairkan`: hanya item yang sudah siap dicairkan.
  Future<void> cairkan(List<Pencairan> daftar, String referensi);

  /// RPC `admin_verifikasi_tempat`.
  Future<void> verifikasiTempat(
    PengajuanTempat t, {
    required bool setuju,
    String? catatan,
  });

  Future<void> kirimPesan(Percakapan c, String teks);

  Future<void> tandaiDibaca(Percakapan c);
}

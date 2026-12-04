import 'dart:ui' show Color;

import '../data/models.dart';

/// Model data dashboard admin. Diisi oleh `AdminRepository`
/// (`data/admin_repository.dart`): sekarang data contoh, nanti Supabase.
/// Nama status dan kolom sengaja mengikuti ERD (`docs/erd_rapatin_v2.dbml`)
/// supaya penggantiannya tinggal memetakan baris tabel ke kelas di bawah.

/// Status antrian verifikasi bukti bayar (`pembayaran.status`:
/// menunggu_verifikasi / valid / ditolak).
enum StatusAntrian { menunggu, selesai, ditolak }

/// Sama dengan enum `refund_status` (`pembatalan.status`).
enum StatusRefund { diproses, selesai }

/// Sama dengan enum `pencairan_status` (`pencairan.status`).
enum StatusPencairan { ditahan, siapDicairkan, dicairkan, batal }

/// Sama dengan enum `verifikasi_status` (`tempat.status_verifikasi`).
enum StatusTempat { menunggu, terverifikasi, ditolak }

/// Label status yang tampil di UI. Untuk booking yang dibatalkan, label
/// diturunkan dari data pembatalan (tidak disimpan di `booking.status`).
class LabelStatus {
  const LabelStatus(this.teks, this.fg, this.bg);
  final String teks;
  final Color fg;
  final Color bg;
}

class Rekening {
  const Rekening(this.bank, this.nomor, this.atasNama);
  final String bank;
  final String nomor;
  final String atasNama;

  String get ringkas => '$bank ••${nomor.substring(nomor.length - 4)}';
}

/// Bukti bayar yang diunggah penyewa (tabel `pembayaran`).
class Verifikasi {
  Verifikasi({
    required this.booking,
    required this.namaPenyewa,
    required this.diunggah,
    required this.nominalTransfer,
    required this.bankPengirim,
  });

  Booking booking;
  final String namaPenyewa;
  final DateTime diunggah;

  /// `pembayaran.nominal_transfer` dan `bank_pengirim`: diisi penyewa saat
  /// mengunggah bukti.
  final int nominalTransfer;
  final String bankPengirim;

  StatusAntrian status = StatusAntrian.menunggu;
  String? alasanTolak;
  DateTime? diproses;

  int get seharusnya => booking.total;
  int get selisih => nominalTransfer - seharusnya;
  bool get cocok => selisih == 0;

  /// Admin wajib memverifikasi paling lama 1×24 jam.
  DateTime get tenggat => diunggah.add(const Duration(hours: 24));
}

/// Pengajuan pembatalan yang perlu direfund (tabel `pembatalan`).
class Refund {
  Refund({
    required this.booking,
    required this.namaPenyewa,
    required this.diajukan,
    required this.alasan,
    required this.rekening,
  });

  Booking booking;
  final String namaPenyewa;
  final DateTime diajukan;
  final String alasan;

  /// `pembatalan.bank_tujuan`, `no_rekening_tujuan`, `nama_rekening_tujuan`:
  /// diisi penyewa di form pengajuan pembatalan.
  final Rekening rekening;

  StatusRefund status = StatusRefund.diproses;
  String? referensi;
  DateTime? selesaiAt;

  /// Dana kembali penuh kecuali biaya layanan.
  int get nominal => booking.total - Booking.biayaLayanan;
  DateTime get tenggat => diajukan.add(const Duration(hours: 48));
}

/// Dana mitra yang diteruskan setelah masa pembatalan berakhir
/// (tabel `pencairan`).
class Pencairan {
  Pencairan({
    required this.booking,
    required this.rekening,
    required this.siapCairAt,
  });

  Booking booking;
  final Rekening rekening;

  /// `pencairan.siap_cair_at` = `booking.batas_pembatalan`.
  final DateTime siapCairAt;

  /// Dibuat `ditahan` saat pembayaran diterima. Pindah ke `siapDicairkan`
  /// otomatis (pg_cron) setelah [siapCairAt], bukan oleh admin.
  StatusPencairan status = StatusPencairan.ditahan;
  String? referensi;
  DateTime? dicairkanAt;

  int get kotor => booking.kotor;
  int get nominal => booking.bersih;

  /// Tenggat admin mentransfer: 2×24 jam setelah masa pembatalan berakhir.
  /// Usulan 1×24 jam masih menunggu keputusan tim (C2).
  DateTime get tenggat => siapCairAt.add(const Duration(hours: 48));
}

/// Batas pembatalan: MIN(waktu lunas + 48 jam, mulai acara − 24 jam).
DateTime batasPembatalan(Booking b, DateTime lunasAt) {
  final mulai = DateTime(
    b.tanggal.year,
    b.tanggal.month,
    b.tanggal.day,
    b.jamMulai,
  );
  final a = lunasAt.add(const Duration(hours: 48));
  final c = mulai.subtract(const Duration(hours: 24));
  return a.isBefore(c) ? a : c;
}

class RuangPengajuan {
  const RuangPengajuan({
    required this.nama,
    required this.kapasitasMin,
    required this.kapasitasMaks,
    required this.sewaPerJam,
    required this.minOrderPerOrang,
    required this.batasDurasiJam,
  });

  final String nama;
  final int kapasitasMin;
  final int kapasitasMaks;
  final int sewaPerJam;
  final int minOrderPerOrang;
  final int batasDurasiJam;
}

/// Pemilik/pengelola tempat (baris `profiles` ber-role mitra).
class Pengelola {
  const Pengelola({
    required this.nama,
    required this.email,
    required this.hp,
    required this.rekening,
  });

  final String nama;
  final String email;
  final String hp;
  final Rekening rekening;
}

/// Tempat baru yang didaftarkan mitra (tabel `tempat` + `ruang`).
class PengajuanTempat {
  PengajuanTempat({
    required this.nama,
    required this.area,
    required this.alamat,
    required this.kontakWa,
    required this.jamBuka,
    required this.jamTutup,
    required this.fasilitas,
    required this.deskripsi,
    required this.foto,
    required this.pengelola,
    required this.ruang,
    required this.dibuat,
  });

  final String nama;
  final String area;
  final String alamat;
  final String kontakWa;
  final int jamBuka;
  final int jamTutup;
  final List<Fasilitas> fasilitas;
  final String deskripsi;

  /// `tempat.foto`: nanti URL dari Storage. Sekarang aset contoh.
  final List<String> foto;
  final Pengelola pengelola;
  final List<RuangPengajuan> ruang;

  /// `tempat.created_at`.
  final DateTime dibuat;

  StatusTempat status = StatusTempat.menunggu;
  String? catatan;
  DateTime? diverifikasiAt;

  /// Admin wajib memverifikasi paling lama 1×24 jam.
  DateTime get tenggat => dibuat.add(const Duration(hours: 24));
}

/// Baris yang nanti di-insert ke tabel `notifikasi` oleh fungsi RPC.
class Notifikasi {
  const Notifikasi(this.untuk, this.kategori, this.judul, this.isi);
  final String untuk;
  final String kategori; // booking / pembayaran / dana
  final String judul;
  final String isi;
}

class Pesan {
  Pesan(this.teks, {required this.dariAdmin, required this.waktu});
  final String teks;
  final bool dariAdmin;
  final DateTime waktu;
}

class Percakapan {
  Percakapan({
    required this.nama,
    required this.peran,
    required this.subjek,
    required this.pesan,
    this.belumDibaca = 0,
  });

  final String nama;
  final String peran; // Penyewa / Mitra
  final String subjek;
  final List<Pesan> pesan;
  int belumDibaca;

  Pesan get terakhir => pesan.last;

  /// Butuh balasan bila pesan terakhir bukan dari admin.
  bool get perluDibalas => !terakhir.dariAdmin;

  static final _polaKode = RegExp(r'RPT-\d{4}');

  /// Kode booking pertama yang disebut di subjek atau pesan, bila ada.
  String? get kodeBooking {
    final m = _polaKode.firstMatch(subjek);
    if (m != null) return m.group(0);
    for (final p in pesan) {
      final k = _polaKode.firstMatch(p.teks);
      if (k != null) return k.group(0);
    }
    return null;
  }
}

const _statusDibayar = {BookingStatus.lunas, BookingStatus.selesai};

/// Booking yang uangnya sudah diterima Rapatin (lunas atau selesai).
bool dibayar(Booking b) => _statusDibayar.contains(b.status);

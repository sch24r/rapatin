import 'package:flutter/foundation.dart';

import '../data/dummy_data.dart';
import '../data/models.dart';

/// Data contoh dashboard admin. Nanti diganti query Supabase
/// (tabel booking, pembayaran, pembatalan, pencairan, dan chat).

enum StatusAntrian { menunggu, selesai, ditolak }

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

  /// Belum ada di ERD: rekening tujuan refund milik penyewa.
  final Rekening rekening;

  StatusAntrian status = StatusAntrian.menunggu;
  String? referensi;
  DateTime? diproses;

  /// Dana kembali penuh kecuali biaya layanan.
  int get nominal => booking.total - Booking.biayaLayanan;
  DateTime get tenggat => diajukan.add(const Duration(hours: 48));
}

/// Dana mitra yang harus diteruskan setelah booking final (tabel `pencairan`).
class Pencairan {
  Pencairan({
    required this.booking,
    required this.rekening,
    required this.finalSejak,
  });

  Booking booking;
  final Rekening rekening;
  final DateTime finalSejak;

  StatusAntrian status = StatusAntrian.menunggu;
  String? referensi;
  DateTime? diproses;

  int get nominal => booking.bersih;

  /// Dana diteruskan paling lama 2×24 jam setelah booking final.
  DateTime get tenggat => finalSejak.add(const Duration(hours: 48));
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
}

// ───────────────────────── Store ─────────────────────────

class AdminStore extends ChangeNotifier {
  AdminStore._();

  final DateTime sekarang = DateTime.now();

  late final List<Booking> bookings = _buatBooking(sekarang);
  late final List<Verifikasi> verifikasi = _buatVerifikasi(this);
  late final List<Refund> refund = _buatRefund(this);
  late final List<Pencairan> pencairan = _buatPencairan(this);
  late final List<Percakapan> chat = _buatChat(sekarang);

  Booking booking(String kode) => bookings.firstWhere((b) => b.kode == kode);

  List<Verifikasi> get verifikasiMenunggu =>
      verifikasi.where((v) => v.status == StatusAntrian.menunggu).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  List<Refund> get refundMenunggu =>
      refund.where((r) => r.status == StatusAntrian.menunggu).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  List<Pencairan> get pencairanMenunggu =>
      pencairan.where((p) => p.status == StatusAntrian.menunggu).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  int get chatPerluDibalas => chat.where((c) => c.perluDibalas).length;

  int get bookingHariIni =>
      bookings.where((b) => _samaHari(b.tanggal, sekarang)).length;

  static const _statusDibayar = {BookingStatus.lunas, BookingStatus.selesai};

  /// Biaya layanan + fee mitra dari booking lunas/selesai bulan ini.
  int get pendapatanBulanIni => bookings
      .where(
        (b) =>
            _statusDibayar.contains(b.status) &&
            b.tanggal.month == sekarang.month &&
            b.tanggal.year == sekarang.year,
      )
      .fold(0, (s, _) => s + Booking.biayaLayanan + Booking.feeMitra);

  /// Nilai transaksi (GMV) booking lunas/selesai bulan ini.
  int get gmvBulanIni => bookings
      .where(
        (b) =>
            _statusDibayar.contains(b.status) &&
            b.tanggal.month == sekarang.month &&
            b.tanggal.year == sekarang.year,
      )
      .fold(0, (s, b) => s + b.total);

  /// Jumlah booking dibuat per hari selama 14 hari terakhir (data contoh).
  final List<int> bookingPerHari = const [
    3, 5, 4, 6, 2, 7, 9, 5, 6, 8, 4, 7, 10, 6, //
  ];

  void _gantiStatus(String kode, BookingStatus status) {
    final i = bookings.indexWhere((b) => b.kode == kode);
    if (i < 0) return;
    final baru = bookings[i].copyWith(status: status);
    bookings[i] = baru;
    for (final v in verifikasi.where((v) => v.booking.kode == kode)) {
      v.booking = baru;
    }
    for (final r in refund.where((r) => r.booking.kode == kode)) {
      r.booking = baru;
    }
    for (final p in pencairan.where((p) => p.booking.kode == kode)) {
      p.booking = baru;
    }
  }

  void terimaPembayaran(Verifikasi v) {
    v
      ..status = StatusAntrian.selesai
      ..diproses = DateTime.now();
    _gantiStatus(v.booking.kode, BookingStatus.lunas);
    notifyListeners();
  }

  void tolakPembayaran(Verifikasi v, String alasan) {
    v
      ..status = StatusAntrian.ditolak
      ..alasanTolak = alasan
      ..diproses = DateTime.now();
    _gantiStatus(v.booking.kode, BookingStatus.menungguPembayaran);
    notifyListeners();
  }

  void selesaikanRefund(Refund r, String referensi) {
    r
      ..status = StatusAntrian.selesai
      ..referensi = referensi
      ..diproses = DateTime.now();
    _gantiStatus(r.booking.kode, BookingStatus.refundSelesai);
    notifyListeners();
  }

  void cairkan(Iterable<Pencairan> daftar, String referensi) {
    final now = DateTime.now();
    for (final p in daftar) {
      p
        ..status = StatusAntrian.selesai
        ..referensi = referensi
        ..diproses = now;
    }
    notifyListeners();
  }

  void kirimPesan(Percakapan c, String teks) {
    c.pesan.add(Pesan(teks, dariAdmin: true, waktu: DateTime.now()));
    c.belumDibaca = 0;
    notifyListeners();
  }

  void tandaiDibaca(Percakapan c) {
    if (c.belumDibaca == 0) return;
    c.belumDibaca = 0;
    notifyListeners();
  }
}

final adminStore = AdminStore._();

bool _samaHari(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ───────────────────────── Data contoh ─────────────────────────

const _organisasi = [
  'BEM Fakultas Teknik',
  'HIMA Informatika',
  'UKM Fotografi',
  'Himatika ITS',
  'HMD Sistem Informasi',
  'Panitia Dies Natalis 65',
  'UKM Paduan Suara',
  'BEM FTEIC',
  'HIMA Arsitektur',
  'Schematics 2026',
];

const _acara = [
  'Rapat Koordinasi Dies Natalis',
  'Rapat Panitia Schematics',
  'Kurasi Pameran',
  'Rapat Kerja Pengurus',
  'Evaluasi Proker Kominfo',
  'Rapat Pleno Panitia',
  'Technical Meeting Lomba',
  'Briefing Volunteer',
  'Rapat Anggaran',
  'Open Recruitment Staf',
];

/// (venueIndex, roomIndex, hariDariSekarang, jamMulai, durasi, orang, status)
const _rencana = <(int, int, int, int, int, int, BookingStatus)>[
  (0, 1, 2, 19, 2, 25, BookingStatus.menungguVerifikasi),
  (1, 0, 3, 14, 2, 12, BookingStatus.menungguVerifikasi),
  (2, 0, 1, 16, 2, 10, BookingStatus.menungguVerifikasi),
  (3, 0, 5, 13, 2, 30, BookingStatus.menungguVerifikasi),
  (0, 2, 4, 18, 2, 10, BookingStatus.menungguVerifikasi),
  (0, 0, 6, 15, 2, 14, BookingStatus.refundDiproses),
  (1, 0, 4, 10, 2, 16, BookingStatus.refundDiproses),
  (2, 0, 7, 19, 3, 12, BookingStatus.refundDiproses),
  (0, 1, 0, 19, 2, 22, BookingStatus.lunas),
  (3, 0, 0, 13, 2, 40, BookingStatus.lunas),
  (1, 0, 0, 16, 2, 18, BookingStatus.lunas),
  (2, 0, 1, 10, 2, 8, BookingStatus.lunas),
  (0, 2, -1, 18, 2, 10, BookingStatus.selesai),
  (3, 0, -2, 15, 2, 35, BookingStatus.selesai),
  (1, 0, -3, 14, 2, 20, BookingStatus.selesai),
  (0, 1, -4, 19, 2, 30, BookingStatus.selesai),
  (2, 0, 3, 13, 2, 12, BookingStatus.menungguPembayaran),
  (0, 0, 5, 16, 2, 15, BookingStatus.menungguPembayaran),
  (1, 0, 6, 10, 2, 10, BookingStatus.menungguKonfirmasi),
  (3, 0, 8, 15, 3, 45, BookingStatus.menungguKonfirmasi),
  (0, 1, 9, 19, 2, 28, BookingStatus.menungguKonfirmasi),
  (2, 0, -1, 16, 2, 9, BookingStatus.kedaluwarsa),
  (1, 0, -2, 13, 2, 14, BookingStatus.ditolak),
  (0, 2, -5, 18, 2, 8, BookingStatus.dibatalkan),
  (3, 0, -6, 14, 2, 25, BookingStatus.refundSelesai),
  (2, 0, -7, 16, 2, 11, BookingStatus.selesai),
];

List<Booking> _buatBooking(DateTime now) {
  final hari = DateTime(now.year, now.month, now.day);
  return [
    for (var i = 0; i < _rencana.length; i++)
      () {
        final (v, r, h, mulai, durasi, orang, status) = _rencana[i];
        final venue = semuaVenue[v];
        final kode = 440 + i;
        return Booking(
          kode: 'RPT-0$kode',
          venue: venue,
          room: venue.rooms[r.clamp(0, venue.rooms.length - 1)],
          organisasi: _organisasi[i % _organisasi.length],
          acara: _acara[(i * 3) % _acara.length],
          tanggal: hari.add(Duration(days: h)),
          jamMulai: mulai,
          jamSelesai: mulai + durasi,
          orang: orang,
          status: status,
          kodeUnik: 100 + (kode * 7) % 900,
          diskon: i % 5 == 0 ? 15000 : 0,
          catatan: i % 4 == 0
              ? 'Mohon siapkan proyektor dan colokan tambahan.'
              : null,
        );
      }(),
  ];
}

const _namaPenyewa = [
  'Alden Pratama',
  'Nadia Putri',
  'Rizky Maulana',
  'Salsabila Aulia',
  'Fajar Nugroho',
  'Dinda Kirana',
  'Bima Saputra',
  'Tiara Larasati',
];

List<Verifikasi> _buatVerifikasi(AdminStore s) {
  final b = s.bookings
      .where((b) => b.status == BookingStatus.menungguVerifikasi)
      .toList();
  // Jam sejak bukti diunggah, dan selisih nominal (0 = cocok).
  const umur = [26, 21, 9, 3, 1];
  const selisih = [0, 0, -1000, 0, 0];
  const bank = ['BCA', 'Mandiri', 'GoPay', 'BNI', 'DANA'];
  return [
    for (var i = 0; i < b.length; i++)
      Verifikasi(
        booking: b[i],
        namaPenyewa: _namaPenyewa[i % _namaPenyewa.length],
        diunggah: s.sekarang.subtract(Duration(hours: umur[i % umur.length])),
        nominalTransfer: b[i].total + selisih[i % selisih.length],
        bankPengirim: bank[i % bank.length],
      ),
  ];
}

List<Refund> _buatRefund(AdminStore s) {
  final b = s.bookings
      .where((b) => b.status == BookingStatus.refundDiproses)
      .toList();
  const umur = [40, 12, 2];
  const alasan = [
    'Acara diundur karena bentrok jadwal UTS.',
    'Jumlah peserta berkurang, pindah ke ruang kampus.',
    'Pembicara berhalangan hadir.',
  ];
  const rek = [
    Rekening('BCA', '0123456789', 'Rizky Maulana'),
    Rekening('BRI', '002101234567508', 'Salsabila Aulia'),
    Rekening('GoPay', '081234567788', 'Fajar Nugroho'),
  ];
  return [
    for (var i = 0; i < b.length; i++)
      Refund(
        booking: b[i],
        namaPenyewa: rek[i % rek.length].atasNama,
        diajukan: s.sekarang.subtract(Duration(hours: umur[i % umur.length])),
        alasan: alasan[i % alasan.length],
        rekening: rek[i % rek.length],
      ),
  ];
}

const _rekeningMitra = {
  'kingkong': Rekening('BCA', '7710984821', 'CV King Kong Kuliner'),
  'rotan': Rekening('Mandiri', '1420019876543', 'Kopi Rotan Keputih'),
  'kaca': Rekening('BNI', '0987651234', 'Teras Kaca Coffee'),
  'sinar': Rekening('BRI', '001201009876509', 'Warung Sinar Kampus'),
};

List<Pencairan> _buatPencairan(AdminStore s) {
  final b = s.bookings
      .where(
        (b) =>
            b.status == BookingStatus.selesai ||
            (b.status == BookingStatus.lunas && !b.tanggal.isAfter(s.sekarang)),
      )
      .toList();
  // Jam sejak booking menjadi final.
  const umur = [52, 44, 30, 20, 8, 4, 1];
  final hasil = [
    for (var i = 0; i < b.length; i++)
      Pencairan(
        booking: b[i],
        rekening: _rekeningMitra[b[i].venue.id]!,
        finalSejak: s.sekarang.subtract(Duration(hours: umur[i % umur.length])),
      ),
  ];
  // Satu pencairan lama sudah selesai, sebagai contoh riwayat.
  if (hasil.isNotEmpty) {
    hasil.last
      ..status = StatusAntrian.selesai
      ..referensi = 'TRF-2611-0042'
      ..diproses = s.sekarang.subtract(const Duration(hours: 1));
  }
  return hasil;
}

List<Percakapan> _buatChat(DateTime now) {
  DateTime lalu(int menit) => now.subtract(Duration(minutes: menit));
  return [
    Percakapan(
      nama: 'Nadia Putri',
      peran: 'Penyewa',
      subjek: 'Bukti bayar belum diverifikasi',
      belumDibaca: 2,
      pesan: [
        Pesan(
          'Halo admin, saya sudah transfer untuk RPT-0441 tadi malam.',
          dariAdmin: false,
          waktu: lalu(95),
        ),
        Pesan(
          'Statusnya masih menunggu verifikasi, acaranya lusa. Mohon dicek ya 🙏',
          dariAdmin: false,
          waktu: lalu(12),
        ),
      ],
    ),
    Percakapan(
      nama: 'King Kong Resto',
      peran: 'Mitra',
      subjek: 'Dana belum masuk',
      belumDibaca: 1,
      pesan: [
        Pesan(
          'Siang admin, dana RPT-0452 kapan cair ya? Booking-nya sudah selesai kemarin.',
          dariAdmin: false,
          waktu: lalu(48),
        ),
      ],
    ),
    Percakapan(
      nama: 'Rizky Maulana',
      peran: 'Penyewa',
      subjek: 'Cara membatalkan booking',
      pesan: [
        Pesan(
          'Kalau saya batalkan sekarang, dananya kembali berapa?',
          dariAdmin: false,
          waktu: lalu(300),
        ),
        Pesan(
          'Dana kembali penuh dikurangi biaya layanan Rp3.000, ditransfer paling lama 2×24 jam.',
          dariAdmin: true,
          waktu: lalu(280),
        ),
      ],
    ),
    Percakapan(
      nama: 'Kopi Rotan Keputih',
      peran: 'Mitra',
      subjek: 'Ubah rekening pencairan',
      pesan: [
        Pesan(
          'Kami ganti rekening ke Mandiri, apakah pencairan minggu ini ikut rekening baru?',
          dariAdmin: false,
          waktu: lalu(1500),
        ),
        Pesan(
          'Iya, pencairan berikutnya otomatis ke rekening yang aktif di Akun → Rekening pencairan.',
          dariAdmin: true,
          waktu: lalu(1440),
        ),
      ],
    ),
  ];
}

import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../admin_data.dart';
import 'admin_repository.dart';

/// [AdminRepository] berisi data contoh di memori.
///
/// Meniru perilaku database + RPC tahap 2 sedekat mungkin (termasuk job
/// pg_cron `ditahan` → `siap_dicairkan`), supaya saat diganti Supabase
/// tampilan dan alurnya tidak perlu berubah.
class DummyAdminRepository implements AdminRepository {
  DummyAdminRepository({
    DateTime? sekarang,
    this.jeda = const Duration(milliseconds: 500),
    this.jedaAksi = const Duration(milliseconds: 250),
    DateTime Function()? jam,
  }) : sekarang = sekarang ?? DateTime.now(),
       jam = jam ?? DateTime.now;

  /// Waktu acuan saat data contoh dibuat.
  final DateTime sekarang;

  /// Tiruan latensi jaringan, supaya status memuat ikut teruji.
  final Duration jeda;
  final Duration jedaAksi;

  /// Jam "server". Bisa diganti di test untuk memajukan waktu.
  final DateTime Function() jam;

  /// Bila diisi, [muat] berikutnya gagal sekali dengan pesan ini.
  String? gagalkanMuatBerikutnya;

  late final List<Booking> bookings = _buatBooking(sekarang);
  late final List<Verifikasi> verifikasi = _buatVerifikasi(this);
  late final List<Refund> refund = _buatRefund(this);
  late final List<Pencairan> pencairan = _buatPencairan(this);
  late final List<PengajuanTempat> tempat = _buatTempat(sekarang);
  late final List<Percakapan> chat = _buatChat(sekarang);

  /// Baris yang di Supabase di-insert ke tabel `notifikasi` oleh RPC.
  final List<Notifikasi> notifikasi = [];

  @override
  Future<AdminSnapshot> muat() async {
    await Future<void>.delayed(jeda);
    final gagal = gagalkanMuatBerikutnya;
    if (gagal != null) {
      gagalkanMuatBerikutnya = null;
      throw AdminRepoException(gagal);
    }
    _cron();
    return AdminSnapshot(
      waktu: jam(),
      bookings: List.unmodifiable(bookings),
      verifikasi: List.unmodifiable(verifikasi),
      refund: List.unmodifiable(refund),
      pencairan: List.unmodifiable(pencairan),
      tempat: List.unmodifiable(tempat),
      chat: List.unmodifiable(chat),
    );
  }

  /// Tiruan job pg_cron: `ditahan` → `siap_dicairkan` setelah siap_cair_at.
  void _cron() {
    final now = jam();
    for (final p in pencairan) {
      if (p.status == StatusPencairan.ditahan && !p.siapCairAt.isAfter(now)) {
        p.status = StatusPencairan.siapDicairkan;
      }
    }
  }

  Future<void> _tunggu() => Future<void>.delayed(jedaAksi);

  void _kirim(String untuk, String kategori, String judul, String isi) =>
      notifikasi.add(Notifikasi(untuk, kategori, judul, isi));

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

  @override
  Future<void> terimaPembayaran(Verifikasi v) async {
    await _tunggu();
    // RPC menolak bila sudah diproses (mis. tombol terklik dua kali).
    if (v.status != StatusAntrian.menunggu) {
      throw AdminRepoException('Bukti ${v.booking.kode} sudah diproses.');
    }
    final now = jam();
    v
      ..status = StatusAntrian.selesai
      ..diproses = now;
    _gantiStatus(v.booking.kode, BookingStatus.lunas);
    final b = bookings.firstWhere((b) => b.kode == v.booking.kode);
    pencairan.add(
      Pencairan(
        booking: b,
        rekening: _rekeningMitra[b.venue.id]!,
        siapCairAt: batasPembatalan(b, now),
      ),
    );
    _kirim(v.namaPenyewa, 'pembayaran', 'Pembayaran diterima', b.kode);
    _kirim(b.venue.nama, 'booking', 'Booking lunas', b.kode);
  }

  @override
  Future<void> tolakPembayaran(Verifikasi v, String alasan) async {
    await _tunggu();
    if (v.status != StatusAntrian.menunggu) {
      throw AdminRepoException('Bukti ${v.booking.kode} sudah diproses.');
    }
    v
      ..status = StatusAntrian.ditolak
      ..alasanTolak = alasan
      ..diproses = jam();
    _gantiStatus(v.booking.kode, BookingStatus.menungguPembayaran);
    _kirim(v.namaPenyewa, 'pembayaran', 'Bukti bayar ditolak', alasan);
  }

  @override
  Future<void> selesaikanRefund(Refund r, String referensi) async {
    await _tunggu();
    if (r.status != StatusRefund.diproses) {
      throw AdminRepoException('Refund ${r.booking.kode} sudah selesai.');
    }
    r
      ..status = StatusRefund.selesai
      ..referensi = referensi
      ..selesaiAt = jam();
    // Status booking tetap `dibatalkan`; dana mitra tidak diteruskan.
    for (final p in pencairan.where((p) => p.booking.kode == r.booking.kode)) {
      p.status = StatusPencairan.batal;
    }
    _kirim(r.namaPenyewa, 'dana', 'Refund sudah ditransfer', referensi);
  }

  @override
  Future<void> cairkan(List<Pencairan> daftar, String referensi) async {
    await _tunggu();
    final now = jam();
    final siap = daftar
        .where((p) => p.status == StatusPencairan.siapDicairkan)
        .toList();
    if (siap.isEmpty) {
      throw const AdminRepoException('Tidak ada dana yang siap dicairkan.');
    }
    for (final p in siap) {
      p
        ..status = StatusPencairan.dicairkan
        ..referensi = referensi
        ..dicairkanAt = now;
    }
    _kirim(siap.first.booking.venue.nama, 'dana', 'Dana diteruskan', referensi);
  }

  @override
  Future<void> verifikasiTempat(
    PengajuanTempat t, {
    required bool setuju,
    String? catatan,
  }) async {
    await _tunggu();
    if (t.status != StatusTempat.menunggu) {
      throw AdminRepoException('${t.nama} sudah diverifikasi.');
    }
    t
      ..status = setuju ? StatusTempat.terverifikasi : StatusTempat.ditolak
      ..catatan = setuju ? null : catatan
      ..diverifikasiAt = jam();
    _kirim(
      t.pengelola.nama,
      'booking',
      setuju ? 'Tempat terverifikasi' : 'Tempat ditolak',
      setuju ? t.nama : (catatan ?? ''),
    );
  }

  @override
  Future<void> kirimPesan(Percakapan c, String teks) async {
    await _tunggu();
    c
      ..pesan.add(Pesan(teks, dariAdmin: true, waktu: jam()))
      ..belumDibaca = 0;
  }

  @override
  Future<void> tandaiDibaca(Percakapan c) async {
    c.belumDibaca = 0;
  }
}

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
  (0, 0, 6, 15, 2, 14, BookingStatus.dibatalkan), // refund diproses
  (1, 0, 4, 10, 2, 16, BookingStatus.dibatalkan), // refund diproses
  (2, 0, 7, 19, 3, 12, BookingStatus.dibatalkan), // refund diproses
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
  (0, 2, -5, 18, 2, 8, BookingStatus.dibatalkan), // batal sebelum bayar
  (3, 0, -6, 14, 2, 25, BookingStatus.dibatalkan), // refund selesai
  (2, 0, -7, 16, 2, 11, BookingStatus.selesai),
  // Lunas, acara masih jauh: dananya masih ditahan (masa pembatalan).
  (1, 0, 3, 19, 2, 20, BookingStatus.lunas),
  (3, 0, 5, 10, 3, 30, BookingStatus.lunas),
  (0, 1, 8, 16, 2, 24, BookingStatus.lunas),
];

/// Indeks [_rencana] yang dibatalkan setelah lunas, beserta status refundnya.
const _refundRencana = {
  5: StatusRefund.diproses,
  6: StatusRefund.diproses,
  7: StatusRefund.diproses,
  24: StatusRefund.selesai,
};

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

List<Verifikasi> _buatVerifikasi(DummyAdminRepository s) {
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

List<Refund> _buatRefund(DummyAdminRepository s) {
  const umur = [40, 12, 2, 150];
  const alasan = [
    'Acara diundur karena bentrok jadwal UTS.',
    'Jumlah peserta berkurang, pindah ke ruang kampus.',
    'Pembicara berhalangan hadir.',
    'Kegiatan dibatalkan pihak fakultas.',
  ];
  const rek = [
    Rekening('BCA', '0123456789', 'Rizky Maulana'),
    Rekening('BRI', '002101234567508', 'Salsabila Aulia'),
    Rekening('GoPay', '081234567788', 'Fajar Nugroho'),
    Rekening('Mandiri', '1410012345678', 'Tiara Larasati'),
  ];
  final hasil = <Refund>[];
  var n = 0;
  for (final MapEntry(key: i, value: status) in _refundRencana.entries) {
    final r = Refund(
      booking: s.bookings[i],
      namaPenyewa: rek[n % rek.length].atasNama,
      diajukan: s.sekarang.subtract(Duration(hours: umur[n % umur.length])),
      alasan: alasan[n % alasan.length],
      rekening: rek[n % rek.length],
    );
    if (status == StatusRefund.selesai) {
      r
        ..status = StatusRefund.selesai
        ..referensi = 'TRF-RF-0917'
        ..selesaiAt = r.diajukan.add(const Duration(hours: 20));
    }
    hasil.add(r);
    n++;
  }
  return hasil;
}

const _rekeningMitra = {
  'kingkong': Rekening('BCA', '7710984821', 'CV King Kong Kuliner'),
  'rotan': Rekening('Mandiri', '1420019876543', 'Kopi Rotan Keputih'),
  'kaca': Rekening('BNI', '0987651234', 'Teras Kaca Coffee'),
  'sinar': Rekening('BRI', '001201009876509', 'Warung Sinar Kampus'),
};

List<Pencairan> _buatPencairan(DummyAdminRepository s) {
  final hariIni = DateTime(s.sekarang.year, s.sekarang.month, s.sekarang.day);
  final hasil = <Pencairan>[];
  for (var i = 0; i < s.bookings.length; i++) {
    final b = s.bookings[i];
    final dibatalkanSetelahLunas = _refundRencana.containsKey(i);
    if (!dibayar(b) && !dibatalkanSetelahLunas) continue;

    // Waktu lunas: booking yang acaranya masih jauh baru lunas beberapa jam
    // lalu; sisanya lunas 3 hari sebelum acara.
    final mulai = DateTime(
      b.tanggal.year,
      b.tanggal.month,
      b.tanggal.day,
      b.jamMulai,
    );
    final jauh = b.tanggal.difference(hariIni).inDays >= 3;
    final lunasAt = jauh && b.status == BookingStatus.lunas
        ? s.sekarang.subtract(Duration(hours: 5 + (i * 11) % 30))
        : mulai.subtract(Duration(hours: 72 + (i * 5) % 24));

    final p = Pencairan(
      booking: b,
      rekening: _rekeningMitra[b.venue.id]!,
      siapCairAt: batasPembatalan(b, lunasAt),
    );
    if (dibatalkanSetelahLunas) {
      // Dibatalkan dalam masa pembatalan: dana tidak diteruskan ke mitra.
      p.status = StatusPencairan.batal;
    } else if (b.status == BookingStatus.selesai &&
        b.tanggal.isBefore(hariIni.subtract(const Duration(days: 2)))) {
      // Booking lama sudah dicairkan, sebagai contoh riwayat.
      p
        ..status = StatusPencairan.dicairkan
        ..dicairkanAt = p.siapCairAt.add(Duration(hours: 6 + i % 12))
        ..referensi = _referensiContoh(p, i);
    }
    hasil.add(p);
  }

  // Sisakan satu saja yang lewat tenggat (yang paling baru lewat) sebagai
  // contoh peringatan; sisanya dianggap sudah dicairkan tepat waktu.
  final lewat =
      hasil
          .where(
            (p) =>
                p.status == StatusPencairan.ditahan &&
                p.tenggat.isBefore(s.sekarang),
          )
          .toList()
        ..sort((a, b) => b.tenggat.compareTo(a.tenggat));
  for (final p in lewat.skip(1)) {
    final i = s.bookings.indexOf(p.booking);
    p
      ..status = StatusPencairan.dicairkan
      ..dicairkanAt = p.siapCairAt.add(Duration(hours: 6 + i % 12))
      ..referensi = _referensiContoh(p, i);
  }
  return hasil;
}

String _referensiContoh(Pencairan p, int i) =>
    'TRF-${p.siapCairAt.day.toString().padLeft(2, '0')}'
    '${p.siapCairAt.month.toString().padLeft(2, '0')}-00${40 + i}';

const _fotoContoh = [
  Img.kafeRotan,
  Img.ruangKaca,
  Img.kantinKampus,
  Img.restoVip,
];

List<PengajuanTempat> _buatTempat(DateTime now) {
  DateTime lalu(int jam) => now.subtract(Duration(hours: jam));
  final hasil = [
    PengajuanTempat(
      nama: 'Kedai Senja Mulyosari',
      area: 'Mulyosari',
      alamat: 'Jl. Mulyosari Utara No. 41, Surabaya',
      kontakWa: '0812-3311-4502',
      jamBuka: 10,
      jamTutup: 23,
      fasilitas: const [
        Fasilitas.privat,
        Fasilitas.wifi,
        Fasilitas.colokan,
        Fasilitas.ac,
      ],
      deskripsi:
          'Kedai kopi dua lantai dekat kampus. Lantai atas bisa dipakai '
          'tertutup untuk rapat panitia, ada TV untuk presentasi.',
      foto: [_fotoContoh[0], _fotoContoh[1], _fotoContoh[2]],
      pengelola: const Pengelola(
        nama: 'Yoga Prasetyo',
        email: 'kedaisenja@contoh.id',
        hp: '0812-3311-4502',
        rekening: Rekening('BCA', '8830127745', 'Yoga Prasetyo'),
      ),
      ruang: const [
        RuangPengajuan(
          nama: 'Lantai 2 (tertutup)',
          kapasitasMin: 10,
          kapasitasMaks: 30,
          sewaPerJam: 50000,
          minOrderPerOrang: 25000,
          batasDurasiJam: 4,
        ),
        RuangPengajuan(
          nama: 'Meja panjang indoor',
          kapasitasMin: 6,
          kapasitasMaks: 12,
          sewaPerJam: 0,
          minOrderPerOrang: 30000,
          batasDurasiJam: 3,
        ),
      ],
      dibuat: lalu(27),
    ),
    PengajuanTempat(
      nama: 'Ruang Temu Coffee',
      area: 'Gubeng',
      alamat: 'Jl. Karang Menjangan No. 12, Surabaya',
      kontakWa: '0857-4410-2290',
      jamBuka: 8,
      jamTutup: 22,
      fasilitas: const [
        Fasilitas.privat,
        Fasilitas.proyektor,
        Fasilitas.whiteboard,
        Fasilitas.wifi,
        Fasilitas.ac,
      ],
      deskripsi:
          'Coffee shop dengan dua meeting room kaca, proyektor dan whiteboard '
          'disediakan tanpa biaya tambahan.',
      foto: [_fotoContoh[1], _fotoContoh[0]],
      pengelola: const Pengelola(
        nama: 'Clarissa Wijaya',
        email: 'ruangtemu.sby@contoh.id',
        hp: '0857-4410-2290',
        rekening: Rekening('Mandiri', '1410098812345', 'PT Ruang Temu Kopi'),
      ),
      ruang: const [
        RuangPengajuan(
          nama: 'Meeting Room A',
          kapasitasMin: 6,
          kapasitasMaks: 14,
          sewaPerJam: 75000,
          minOrderPerOrang: 30000,
          batasDurasiJam: 3,
        ),
        RuangPengajuan(
          nama: 'Meeting Room B',
          kapasitasMin: 10,
          kapasitasMaks: 24,
          sewaPerJam: 100000,
          minOrderPerOrang: 30000,
          batasDurasiJam: 4,
        ),
      ],
      dibuat: lalu(15),
    ),
    PengajuanTempat(
      nama: 'Warkop Pitu Keputih',
      area: 'Keputih',
      alamat: 'Jl. Keputih Tegal No. 7, Surabaya',
      kontakWa: '0896-1200-7781',
      jamBuka: 15,
      jamTutup: 2,
      fasilitas: const [Fasilitas.colokan, Fasilitas.wifi],
      deskripsi:
          'Warkop semi-outdoor dengan area belakang yang bisa dipesan untuk '
          'rapat besar. Buka sampai dini hari.',
      foto: [_fotoContoh[2]],
      pengelola: const Pengelola(
        nama: 'Ahmad Fauzi',
        email: 'warkoppitu@contoh.id',
        hp: '0896-1200-7781',
        rekening: Rekening('BRI', '001601022334509', 'Ahmad Fauzi'),
      ),
      ruang: const [
        RuangPengajuan(
          nama: 'Area belakang',
          kapasitasMin: 15,
          kapasitasMaks: 50,
          sewaPerJam: 40000,
          minOrderPerOrang: 15000,
          batasDurasiJam: 5,
        ),
      ],
      dibuat: lalu(3),
    ),
    PengajuanTempat(
      nama: 'Omah Kopi Klampis',
      area: 'Klampis',
      alamat: 'Jl. Klampis Jaya No. 88, Surabaya',
      kontakWa: '0813-5500-1123',
      jamBuka: 9,
      jamTutup: 22,
      fasilitas: const [Fasilitas.privat, Fasilitas.proyektor, Fasilitas.ac],
      deskripsi: 'Rumah lama yang diubah jadi kafe, ada ruang tamu privat.',
      foto: [_fotoContoh[3], _fotoContoh[0]],
      pengelola: const Pengelola(
        nama: 'Retno Handayani',
        email: 'omahkopi@contoh.id',
        hp: '0813-5500-1123',
        rekening: Rekening('BNI', '0712345566', 'Retno Handayani'),
      ),
      ruang: const [
        RuangPengajuan(
          nama: 'Ruang tamu',
          kapasitasMin: 8,
          kapasitasMaks: 20,
          sewaPerJam: 60000,
          minOrderPerOrang: 25000,
          batasDurasiJam: 4,
        ),
      ],
      dibuat: lalu(50),
    ),
    PengajuanTempat(
      nama: 'Kafe Lentera',
      area: 'Sukolilo',
      alamat: 'Jl. Arif Rahman Hakim No. 5, Surabaya',
      kontakWa: '0822-3300-6610',
      jamBuka: 11,
      jamTutup: 23,
      fasilitas: const [Fasilitas.wifi, Fasilitas.colokan],
      deskripsi: 'Kafe kecil dengan satu ruang semi-privat.',
      foto: [_fotoContoh[2]],
      pengelola: const Pengelola(
        nama: 'Dimas Saputro',
        email: 'kafelentera@contoh.id',
        hp: '0822-3300-6610',
        rekening: Rekening('BCA', '0281993344', 'Dimas Saputro'),
      ),
      ruang: const [
        RuangPengajuan(
          nama: 'Ruang semi-privat',
          kapasitasMin: 10,
          kapasitasMaks: 40,
          sewaPerJam: 30000,
          minOrderPerOrang: 20000,
          batasDurasiJam: 3,
        ),
      ],
      dibuat: lalu(70),
    ),
  ];
  // Dua pengajuan lama sudah diproses, sebagai contoh riwayat.
  hasil[3]
    ..status = StatusTempat.terverifikasi
    ..diverifikasiAt = lalu(40);
  hasil[4]
    ..status = StatusTempat.ditolak
    ..catatan =
        'Foto ruang tidak menunjukkan kapasitas 40 orang. Unggah foto ruang '
        'yang lebih lengkap lalu ajukan ulang.'
    ..diverifikasiAt = lalu(52);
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

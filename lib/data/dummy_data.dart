import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show AssetImage;
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../core/format.dart';
import '../core/theme/app_colors.dart';
import '../core/waktu.dart';
import 'models.dart';

/// Data contoh untuk tahap UI. Nanti diganti data dari Supabase.
abstract final class Img {
  static const restoVip = 'assets/images/Kingkong_Resto.png';
  static const kafeRotan = 'assets/images/kafe_rotan.jpg';
  static const ruangKaca = 'assets/images/ruang_kaca.jpg';
  static const kantinKampus = 'assets/images/kantin_kampus.jpg';
  static const ayamBakar = 'assets/images/menu_ayam_bakar.jpg';
  static const nasiGoreng = 'assets/images/menu_nasi_goreng.jpg';
}

const _menuUmum = [
  MenuPaket(
    'Paket Rapat A',
    'Nasi ayam bakar, sambal, es teh',
    35000,
    Img.ayamBakar,
  ),
  MenuPaket(
    'Paket Rapat B',
    'Nasi goreng, kerupuk, kopi/teh',
    30000,
    Img.nasiGoreng,
  ),
];

final kingKong = Venue(
  id: 'kingkong',
  nama: 'King Kong Resto',
  area: 'Gubeng',
  alamat: 'Jl. Raya Gubeng No. 12, Surabaya',
  foto: Img.restoVip,
  rating: 4.8,
  ulasan: 32,
  jamBuka: 'Buka setiap hari · 10.00–22.00',
  jamBukaMulai: 10,
  jamBukaTutup: 22,
  fasilitas: [
    Fasilitas.privat,
    Fasilitas.proyektor,
    Fasilitas.colokan,
    Fasilitas.wifi,
  ],
  promo: '14.00–17.00 −10%',
  rooms: [
    Room(
      nama: 'Reguler',
      kapasitasMin: 10,
      kapasitasMaks: 20,
      sewaPerJam: 0,
      minOrderPerOrang: 30000,
      foto: AssetImage(Img.kafeRotan),
      maksJam: 2,
    ),
    Room(
      nama: 'VIP',
      kapasitasMin: 10,
      kapasitasMaks: 40,
      sewaPerJam: 75000,
      minOrderPerOrang: 35000,
      foto: AssetImage(Img.restoVip),
    ),
    Room(
      nama: 'Privat',
      kapasitasMin: 6,
      kapasitasMaks: 12,
      sewaPerJam: 50000,
      minOrderPerOrang: 40000,
      foto: AssetImage(Img.ruangKaca),
    ),
  ],
  menu: _menuUmum,
);

const kopiRotan = Venue(
  id: 'rotan',
  nama: 'Kopi Rotan Keputih',
  area: 'Keputih',
  alamat: 'Jl. Keputih Tegal No. 8, Surabaya',
  foto: Img.kafeRotan,
  rating: 4.7,
  ulasan: 51,
  jamBuka: 'Buka setiap hari · 08.00–23.00',
  jamBukaMulai: 8,
  jamBukaTutup: 23,
  fasilitas: [Fasilitas.colokan, Fasilitas.wifi, Fasilitas.whiteboard],
  promo: '13.00–16.00 −15%',
  rooms: [
    Room(
      nama: 'Area Semi-privat',
      kapasitasMin: 8,
      kapasitasMaks: 24,
      sewaPerJam: 0,
      minOrderPerOrang: 25000,
      foto: AssetImage(Img.kafeRotan),
    ),
  ],
  menu: _menuUmum,
);

const terasKaca = Venue(
  id: 'kaca',
  nama: 'Teras Kaca Coffee',
  area: 'Sukolilo',
  alamat: 'Jl. Arief Rahman Hakim No. 31, Surabaya',
  foto: Img.ruangKaca,
  rating: 4.9,
  ulasan: 18,
  jamBuka: 'Sen–Sab · 09.00–21.00',
  jamBukaMulai: 9,
  jamBukaTutup: 21,
  hariLibur: {DateTime.sunday},
  fasilitas: [
    Fasilitas.privat,
    Fasilitas.proyektor,
    Fasilitas.ac,
    Fasilitas.wifi,
  ],
  rooms: [
    Room(
      nama: 'Ruang Kaca',
      kapasitasMin: 6,
      kapasitasMaks: 14,
      sewaPerJam: 60000,
      minOrderPerOrang: 30000,
      foto: AssetImage(Img.ruangKaca),
    ),
  ],
  menu: _menuUmum,
  slotKosong: '3 slot kosong besok',
);

const warungSinar = Venue(
  id: 'sinar',
  nama: 'Warung Sinar Kampus',
  area: 'Mulyosari',
  alamat: 'Jl. Mulyosari No. 140, Surabaya',
  foto: Img.kantinKampus,
  rating: 4.5,
  ulasan: 64,
  jamBuka: 'Buka setiap hari · 07.00–22.00',
  jamBukaMulai: 7,
  jamBukaTutup: 22,
  fasilitas: [Fasilitas.whiteboard, Fasilitas.colokan],
  promo: '15.00–18.00 −10%',
  rooms: [
    Room(
      nama: 'Lantai 2',
      kapasitasMin: 15,
      kapasitasMaks: 60,
      sewaPerJam: 0,
      minOrderPerOrang: 20000,
      foto: AssetImage(Img.kantinKampus),
    ),
  ],
  menu: _menuUmum,
);

final semuaVenue = [kingKong, kopiRotan, terasKaca, warungSinar];

/// Id tempat yang disimpan Penyewa sebagai favorit (tombol hati).
final tempatFavorit = ValueNotifier<Set<String>>(const {});

void ubahFavorit(Venue v) {
  final s = {...tempatFavorit.value};
  if (!s.remove(v.id)) s.add(v.id);
  tempatFavorit.value = s;
}

/// Acara utama (RPT-0427): 3 hari lagi.
final tanggalAcara = Demo.hari(3);

/// Booking utama di semua layar: RPT-0427.
final bookingUtama = Booking(
  kode: 'RPT-0427',
  venue: kingKong,
  room: kingKong.rooms[1],
  organisasi: 'BEM Fakultas Teknik',
  acara: 'Rapat Koordinasi Dies Natalis',
  tanggal: tanggalAcara,
  jamMulai: 19,
  jamSelesai: 21,
  orang: 25,
  status: BookingStatus.lunas,
  catatan:
      'Butuh proyektor dan 2 colokan tambahan. Datang 15 menit lebih awal.',
);

final bookingPenyewa = <Booking>[
  bookingUtama,
  Booking(
    kode: 'RPT-0431',
    venue: kopiRotan,
    room: kopiRotan.rooms.first,
    organisasi: 'BEM Fakultas Teknik',
    acara: 'Evaluasi Proker Kominfo',
    tanggal: Demo.hari(10),
    jamMulai: 14,
    jamSelesai: 16,
    orang: 12,
    status: BookingStatus.menungguKonfirmasi,
    kodeUnik: 431,
  ),
];

final riwayatPenyewa = <Booking>[
  Booking(
    kode: 'RPT-0388',
    venue: terasKaca,
    room: terasKaca.rooms.first,
    organisasi: 'BEM Fakultas Teknik',
    acara: 'Rapat Pleno Panitia',
    tanggal: Demo.hari(-11),
    jamMulai: 16,
    jamSelesai: 18,
    orang: 10,
    status: BookingStatus.selesai,
    kodeUnik: 388,
  ),
  Booking(
    kode: 'RPT-0352',
    venue: warungSinar,
    room: warungSinar.rooms.first,
    organisasi: 'BEM Fakultas Teknik',
    acara: 'Open Recruitment Staf',
    tanggal: Demo.hari(-25),
    jamMulai: 13,
    jamSelesai: 15,
    orang: 30,
    status: BookingStatus.refundSelesai,
    kodeUnik: 352,
  ),
];

/// Booking yang masuk ke King Kong Resto (sisi Mitra).
final bookingMitra = <Booking>[
  bookingUtama.copyWith(status: BookingStatus.menungguKonfirmasi),
  Booking(
    kode: 'RPT-0433',
    venue: kingKong,
    room: kingKong.rooms[0],
    organisasi: 'HIMA Informatika',
    acara: 'Rapat Panitia Schematics',
    tanggal: Demo.hari(4),
    jamMulai: 15,
    jamSelesai: 17,
    orang: 14,
    status: BookingStatus.menungguKonfirmasi,
    kodeUnik: 433,
    catatan: 'Mohon meja disusun bentuk U.',
  ),
  Booking(
    kode: 'RPT-0415',
    venue: kingKong,
    room: kingKong.rooms[2],
    organisasi: 'UKM Fotografi',
    acara: 'Kurasi Pameran',
    tanggal: Demo.hari(2),
    jamMulai: 18,
    jamSelesai: 20,
    orang: 10,
    status: BookingStatus.lunas,
    kodeUnik: 415,
  ),
  Booking(
    kode: 'RPT-0409',
    venue: kingKong,
    room: kingKong.rooms[1],
    organisasi: 'Himatika ITS',
    acara: 'Rapat Kerja Pengurus',
    tanggal: Demo.hari(5),
    jamMulai: 10,
    jamSelesai: 12,
    orang: 20,
    status: BookingStatus.menungguPembayaran,
    kodeUnik: 409,
  ),
  Booking(
    kode: 'RPT-0390',
    venue: kingKong,
    room: kingKong.rooms[1],
    organisasi: 'BEM Fakultas Teknik',
    acara: 'Rapat Pleno',
    tanggal: Demo.hari(-10),
    jamMulai: 19,
    jamSelesai: 21,
    orang: 22,
    status: BookingStatus.selesai,
    kodeUnik: 390,
  ),
];

final notifPenyewa = [
  Notif(
    LucideIcons300.circleCheck,
    'Pembayaran terverifikasi',
    'RPT-0427 di King Kong Resto sudah lunas. Slip reservasi siap dibagikan.',
    '5 mnt',
    baru: true,
    tone: AppColors.success,
  ),
  Notif(
    LucideIcons300.clock,
    'Masa pembatalan tinggal 6 jam',
    'Setelah itu booking RPT-0427 menjadi final dan tidak bisa dibatalkan.',
    '1 jam',
    baru: true,
    tone: AppColors.warning,
  ),
  Notif(
    LucideIcons300.ticket,
    'Booking dikonfirmasi mitra',
    'King Kong Resto menerima booking kamu. Selesaikan pembayaran dalam 24 jam.',
    'Kemarin',
  ),
  Notif(
    LucideIcons300.tag,
    'Promo jam sepi',
    'Kopi Rotan Keputih diskon 15% untuk rapat jam 13.00–16.00.',
    '2 hari',
  ),
  Notif(
    LucideIcons300.star,
    'Bagaimana rapatnya?',
    'Beri rating untuk Teras Kaca Coffee agar panitia lain terbantu.',
    tanggalSingkat(Demo.hari(-11)),
  ),
];

final notifMitra = [
  Notif(
    LucideIcons300.ticket,
    'Booking baru masuk',
    'HIMA Informatika · 14 orang · ${tanggalPendek(Demo.hari(4))} 15.00–17.00. Balas dalam 15 menit.',
    '2 mnt',
    baru: true,
    tone: AppColors.warning,
  ),
  Notif(
    LucideIcons300.circleCheck,
    'Pembayaran diverifikasi',
    'RPT-0415 UKM Fotografi sudah lunas. Siapkan Ruang Privat.',
    '3 jam',
    baru: true,
    tone: AppColors.success,
  ),
  Notif(
    LucideIcons300.wallet,
    'Dana siap dicairkan',
    'Rp1.005.000 dari RPT-0398 akan masuk ke BCA ••4821.',
    'Kemarin',
  ),
  Notif(
    LucideIcons300.star,
    'Ulasan baru ★5',
    '"Tempatnya nyaman, proyektor siap pakai." — BEM FT',
    '2 hari',
  ),
];

// ───────────────────────── Organisasi Penyewa ─────────────────────────

final daftarOrganisasiPenyewa = ValueNotifier<List<Organisasi>>([
  const Organisasi(
    nama: 'BEM Fakultas Teknik',
    jenis: 'BEM',
    jabatan: 'Sekretaris',
    kampus: 'Institut Teknologi Sepuluh Nopember',
  ),
  const Organisasi(
    nama: 'HMD Sistem Informasi',
    jenis: 'HIMA',
    jabatan: 'Koordinator Acara',
    kampus: 'Institut Teknologi Sepuluh Nopember',
  ),
  const Organisasi(
    nama: 'Panitia Dies Natalis 65',
    jenis: 'Kepanitiaan',
    jabatan: 'Sie Konsumsi & Logistik',
    kampus: 'Institut Teknologi Sepuluh Nopember',
  ),
]);

/// Profil Penyewa yang sedang masuk. Diubah lewat layar Edit profil.
final profilPenyewa = ValueNotifier<ProfilPengguna>(
  const ProfilPengguna(
    nama: 'Alden Pratama',
    email: 'alden@student.its.ac.id',
    hp: '081234564407',
    kampus: 'Institut Teknologi Sepuluh Nopember',
  ),
);

/// Profil pengelola akun Mitra yang sedang masuk. Diubah lewat Edit profil.
final profilMitra = ValueNotifier<ProfilMitra>(
  const ProfilMitra(
    nama: 'Mamed',
    email: 'mamed@kingkongresto.id',
    hp: '081331224821',
    peran: 'Pemilik',
  ),
);

final organisasiAktif = ValueNotifier<Organisasi>(
  daftarOrganisasiPenyewa.value.first,
);

void pilihOrganisasi(Organisasi org) {
  organisasiAktif.value = org;
}

void tambahOrganisasi(Organisasi org) {
  daftarOrganisasiPenyewa.value = [...daftarOrganisasiPenyewa.value, org];
  organisasiAktif.value = org;
}

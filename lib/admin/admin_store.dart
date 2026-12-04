import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import 'admin_data.dart';
import 'admin_theme.dart';
import 'data/admin_repository.dart';

enum StatusMuat { memuat, siap, gagal }

/// State dashboard admin. Disediakan lewat `ChangeNotifierProvider` di
/// `AdminApp`; baca dengan `context.watch<AdminStore>()`.
///
/// Data diambil dari [AdminRepository]. Store hanya menyimpan hasilnya dan
/// menurunkan angka untuk tampilan; aturan bisnis yang mengubah data ada di
/// repository (nanti fungsi RPC di Supabase).
class AdminStore extends ChangeNotifier {
  AdminStore(
    this._repo, {
    this.segarkanTiap = const Duration(minutes: 1),
  });

  final AdminRepository _repo;

  /// Jeda muat ulang otomatis selama admin masuk (tiruan realtime, juga
  /// supaya hasil job pg_cron terlihat tanpa me-refresh halaman).
  final Duration? segarkanTiap;

  Timer? _timer;
  bool _aktif = false;
  bool _dibuang = false;

  /// Nomor urut muat. Hasil muat lama yang selesai belakangan diabaikan.
  int _urutan = 0;

  StatusMuat status = StatusMuat.memuat;
  String? galat;

  DateTime sekarang = DateTime.now();
  List<Booking> bookings = const [];
  List<Verifikasi> verifikasi = const [];
  List<Refund> refund = const [];
  List<Pencairan> pencairan = const [];
  List<PengajuanTempat> tempat = const [];
  List<Percakapan> chat = const [];

  /// Mulai memuat dan menyegarkan berkala. Dipanggil setelah admin masuk.
  void mulai() {
    if (_aktif) return;
    _aktif = true;
    muat();
    final jeda = segarkanTiap;
    if (jeda != null) {
      _timer = Timer.periodic(jeda, (_) => muat(diam: true));
    }
  }

  /// Hentikan penyegaran dan kosongkan data. Dipanggil saat admin keluar.
  void berhenti() {
    _aktif = false;
    _timer?.cancel();
    _timer = null;
    _urutan++;
    _terapkan(
      AdminSnapshot(
        waktu: DateTime.now(),
        bookings: const [],
        verifikasi: const [],
        refund: const [],
        pencairan: const [],
        tempat: const [],
        chat: const [],
      ),
    );
    status = StatusMuat.memuat;
    galat = null;
    _beritahu();
  }

  /// Ambil data dari repository.
  ///
  /// [diam]: penyegaran latar belakang. Tidak menampilkan status memuat, dan
  /// bila gagal data lama tetap ditampilkan.
  Future<void> muat({bool diam = false}) async {
    final urutan = ++_urutan;
    if (!diam) {
      status = StatusMuat.memuat;
      galat = null;
      _beritahu();
    }
    try {
      final s = await _repo.muat();
      if (urutan != _urutan) return;
      _terapkan(s);
      status = StatusMuat.siap;
      galat = null;
    } catch (e) {
      if (urutan != _urutan) return;
      if (diam && status == StatusMuat.siap) return;
      status = StatusMuat.gagal;
      galat = pesanGalat(e);
    }
    _beritahu();
  }

  void _terapkan(AdminSnapshot s) {
    sekarang = s.waktu;
    bookings = s.bookings;
    verifikasi = s.verifikasi;
    refund = s.refund;
    pencairan = s.pencairan;
    tempat = s.tempat;
    chat = s.chat;
  }

  void _beritahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    _timer?.cancel();
    super.dispose();
  }

  // ───────── Turunan untuk tampilan ─────────

  Booking booking(String kode) => bookings.firstWhere((b) => b.kode == kode);

  Refund? refundUntuk(String kode) =>
      refund.where((r) => r.booking.kode == kode).firstOrNull;

  /// Label status booking. "Refund diproses/selesai" diturunkan dari
  /// `pembatalan.status`, karena enum `booking_status` di ERD tidak punya
  /// nilai refund.
  LabelStatus labelStatus(Booking b) {
    if (b.status == BookingStatus.dibatalkan) {
      final r = refundUntuk(b.kode);
      if (r != null) {
        return r.status == StatusRefund.selesai
            ? const LabelStatus(
                'Refund selesai',
                AdminColors.success,
                AdminColors.successSoft,
              )
            : const LabelStatus(
                'Refund diproses',
                AdminColors.warning,
                AdminColors.warningSoft,
              );
      }
    }
    return LabelStatus(b.status.label, b.status.fg, b.status.bg);
  }

  /// Pendapatan Rapatin dari satu booking:
  /// - lunas/selesai: biaya layanan + fee mitra − kode unik (kode unik
  ///   ditanggung Rapatin);
  /// - dibatalkan dan refund selesai: biaya layanan (tidak dikembalikan);
  /// - selain itu 0, belum ada uang yang menjadi milik Rapatin.
  int pendapatanRapatin(Booking b) {
    if (dibayar(b)) {
      return Booking.biayaLayanan + Booking.feeMitra - b.kodeUnik;
    }
    if (b.status == BookingStatus.dibatalkan &&
        refundUntuk(b.kode)?.status == StatusRefund.selesai) {
      return Booking.biayaLayanan;
    }
    return 0;
  }

  bool _bulanIni(Booking b) =>
      b.tanggal.month == sekarang.month && b.tanggal.year == sekarang.year;

  int get pendapatanBulanIni =>
      bookings.where(_bulanIni).fold(0, (s, b) => s + pendapatanRapatin(b));

  /// Nilai transaksi (GMV) booking lunas/selesai bulan ini.
  int get gmvBulanIni => bookings
      .where((b) => dibayar(b) && _bulanIni(b))
      .fold(0, (s, b) => s + b.total);

  List<Verifikasi> get verifikasiMenunggu =>
      verifikasi.where((v) => v.status == StatusAntrian.menunggu).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  List<Refund> get refundMenunggu =>
      refund.where((r) => r.status == StatusRefund.diproses).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  /// Hanya dana yang masa pembatalannya sudah berakhir.
  List<Pencairan> get pencairanMenunggu =>
      pencairan.where((p) => p.status == StatusPencairan.siapDicairkan).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  /// Dana yang masih dalam masa pembatalan (belum boleh dicairkan).
  List<Pencairan> get pencairanDitahan =>
      pencairan.where((p) => p.status == StatusPencairan.ditahan).toList()
        ..sort((a, b) => a.siapCairAt.compareTo(b.siapCairAt));

  List<Pencairan> get pencairanRiwayat =>
      pencairan
          .where(
            (p) =>
                p.status == StatusPencairan.dicairkan ||
                p.status == StatusPencairan.batal,
          )
          .toList()
        ..sort(
          (a, b) => (b.dicairkanAt ?? b.siapCairAt).compareTo(
            a.dicairkanAt ?? a.siapCairAt,
          ),
        );

  List<PengajuanTempat> get tempatMenunggu =>
      tempat.where((t) => t.status == StatusTempat.menunggu).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  int get chatPerluDibalas => chat.where((c) => c.perluDibalas).length;

  int get bookingHariIni =>
      bookings.where((b) => _samaHari(b.tanggal, sekarang)).length;

  /// Jumlah booking dibuat per hari selama 14 hari terakhir (data contoh).
  final List<int> bookingPerHari = const [
    3, 5, 4, 6, 2, 7, 9, 5, 6, 8, 4, 7, 10, 6, //
  ];

  // ───────── Aksi ─────────
  // Galat dari repository diteruskan ke pemanggil supaya UI bisa memberi
  // tahu admin. Setelah berhasil, data dimuat ulang.

  Future<void> _aksi(Future<void> Function() jalankan) async {
    await jalankan();
    await muat(diam: true);
  }

  Future<void> terimaPembayaran(Verifikasi v) =>
      _aksi(() => _repo.terimaPembayaran(v));

  Future<void> tolakPembayaran(Verifikasi v, String alasan) =>
      _aksi(() => _repo.tolakPembayaran(v, alasan));

  /// Status booking tetap `dibatalkan`.
  Future<void> selesaikanRefund(Refund r, String referensi) =>
      _aksi(() => _repo.selesaikanRefund(r, referensi));

  /// Hanya yang berstatus siap dicairkan yang ikut.
  Future<void> cairkan(List<Pencairan> daftar, String referensi) =>
      _aksi(() => _repo.cairkan(daftar, referensi));

  Future<void> verifikasiTempat(
    PengajuanTempat t, {
    required bool setuju,
    String? catatan,
  }) => _aksi(
    () => _repo.verifikasiTempat(t, setuju: setuju, catatan: catatan),
  );

  Future<void> kirimPesan(Percakapan c, String teks) =>
      _aksi(() => _repo.kirimPesan(c, teks));

  Future<void> tandaiDibaca(Percakapan c) async {
    if (c.belumDibaca == 0) return;
    await _aksi(() => _repo.tandaiDibaca(c));
  }
}

bool _samaHari(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

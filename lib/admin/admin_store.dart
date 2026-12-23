import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

import '../core/errors.dart';
import '../core/policy/booking_policy.dart';
import '../core/policy/booking_rules.dart';
import '../data/repositories/repositories.dart';
import '../widgets/status_style.dart';
import '../domain/account.dart';
import '../domain/bank_account.dart';
import '../domain/booking.dart';
import '../domain/enums.dart';
import '../domain/voucher.dart';
import 'admin_data.dart';

enum StatusMuat { memuat, siap, gagal }

/// Label status yang tampil di UI admin.
class LabelStatus {
  const LabelStatus(this.teks, this.fg, this.bg);
  final String teks;
  final Color fg;
  final Color bg;
}

/// State dashboard admin. Disediakan lewat `ChangeNotifierProvider` di
/// `AdminApp`; baca dengan `context.watch<AdminStore>()`.
///
/// Data diambil dari [AdminRepository] (bersama dengan penyewa & mitra).
/// Store hanya menyimpan hasilnya dan menurunkan angka untuk tampilan;
/// aturan bisnis yang mengubah data ada di repository (RPC di Supabase).
class AdminStore extends ChangeNotifier {
  AdminStore(this._repo, {this.segarkanTiap = const Duration(minutes: 1)});

  final AdminRepository _repo;

  /// Jeda muat ulang otomatis selama admin masuk (cadangan bila Realtime
  /// putus; juga memperlihatkan hasil pg_cron).
  final Duration? segarkanTiap;

  Timer? _timer;
  StreamSubscription<void>? _sub;
  bool _aktif = false;
  bool _dibuang = false;

  /// Nomor urut muat. Hasil muat lama yang selesai belakangan diabaikan.
  int _urutan = 0;

  StatusMuat status = StatusMuat.memuat;
  String? galat;

  DateTime sekarang = DateTime.fromMillisecondsSinceEpoch(0);
  List<BookingView> bookings = const [];
  List<Verifikasi> verifikasi = const [];
  List<Refund> refund = const [];
  List<Pencairan> pencairan = const [];
  List<PengajuanTempat> tempat = const [];
  List<Sengketa> sengketa = const [];
  List<SupportThread> chat = const [];
  List<AdminLog> logs = const [];
  Map<String, int> penaltyCounts = const {};
  List<RenterWarning> renterWarnings = const [];
  List<PartnerPenalty> partnerPenalties = const [];
  PaymentSettings settings = const PaymentSettings();
  List<QrisVersion> qrisVersions = const [];
  List<RecipientCorrection> koreksi = const [];
  List<Profile> pengguna = const [];
  List<Voucher> vouchers = const [];
  List<ClaimRecord> voucherClaims = const [];

  /// Mulai memuat dan menyegarkan berkala. Dipanggil setelah admin masuk.
  void mulai() {
    if (_aktif) return;
    _aktif = true;
    _sub = _repo.changes.listen((_) => muat(diam: true));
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
    _sub?.cancel();
    _sub = null;
    _urutan++;
    bookings = const [];
    verifikasi = const [];
    refund = const [];
    pencairan = const [];
    tempat = const [];
    sengketa = const [];
    chat = const [];
    pengguna = const [];
    logs = const [];
    penaltyCounts = const {};
    renterWarnings = const [];
    partnerPenalties = const [];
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
      final s = await _repo.load();
      if (urutan != _urutan) return;
      _terapkan(s);
      status = StatusMuat.siap;
      galat = null;
    } catch (e) {
      if (urutan != _urutan) return;
      if (diam && status == StatusMuat.siap) return;
      status = StatusMuat.gagal;
      galat = errorMessage(e);
    }
    _beritahu();
  }

  void _terapkan(AdminSnapshot s) {
    sekarang = s.now;
    bookings = s.bookings;
    settings = s.settings;
    logs = s.logs;
    penaltyCounts = s.penaltyCounts;
    renterWarnings = s.renterWarnings;
    vouchers = [
      for (final v in s.vouchers)
        if (v.deletedAt == null) v,
    ];
    voucherClaims = s.voucherClaims;
    partnerPenalties = s.partnerPenalties;
    chat = s.threads;
    pengguna = s.users;
    qrisVersions = s.qrisVersions;
    koreksi = s.corrections;

    verifikasi = [
      for (final b in s.bookings)
        for (final p in b.payments) Verifikasi(b, p),
    ];
    refund = [
      for (final b in s.bookings)
        if (b.cancellation != null && b.cancellation!.hasRefund)
          Refund(b, b.cancellation!),
    ];
    final byId = {for (final b in s.bookings) b.booking.id: b};
    pencairan = [
      for (final p in s.payoutsList)
        if (byId[p.bookingId] != null) Pencairan(byId[p.bookingId]!, p),
    ];
    tempat = [
      for (final v in s.venues) PengajuanTempat(v, s.partners[v.partnerId]),
    ];
    sengketa = [
      for (final b in s.bookings)
        for (final d in b.disputes) Sengketa(b, d),
    ];
  }

  void _beritahu() {
    if (!_dibuang) notifyListeners();
  }

  @override
  void dispose() {
    _dibuang = true;
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  // ───────── Turunan untuk tampilan ─────────

  /// Rekening transfer keluar yang pernah dipakai, dari pencairan dan refund
  /// yang sudah terkirim. Dikelompokkan per bank + nama pemilik; terbaru dulu.
  List<RekeningKeluar> get rekeningKeluar {
    final peta = <String, RekeningKeluar>{};
    void catat(
      String? bank,
      String? nama,
      DateTime? waktu, {
      bool refund = false,
    }) {
      if (bank == null || nama == null || waktu == null) return;
      final kunci = '${bank.trim().toLowerCase()}|${nama.trim().toLowerCase()}';
      final lama = peta[kunci];
      peta[kunci] = RekeningKeluar(
        bank: bank,
        nama: nama,
        pencairan: (lama?.pencairan ?? 0) + (refund ? 0 : 1),
        refund: (lama?.refund ?? 0) + (refund ? 1 : 0),
        terakhir: lama == null || waktu.isAfter(lama.terakhir)
            ? waktu
            : lama.terakhir,
      );
    }

    for (final p in pencairan) {
      if (p.payout.status == PayoutStatus.paid) {
        catat(
          p.payout.sentFromBank,
          p.payout.sentFromAccountName,
          p.payout.paidAt,
        );
      }
    }
    for (final r in refund) {
      catat(
        r.cancellation.sentFromBank,
        r.cancellation.sentFromAccountName,
        r.cancellation.completedAt,
        refund: true,
      );
    }
    return peta.values.toList()
      ..sort((a, b) => b.terakhir.compareTo(a.terakhir));
  }

  BookingView? booking(String kode) =>
      bookings.where((b) => b.code == kode).firstOrNull;

  BookingView? bookingById(String id) =>
      bookings.where((b) => b.booking.id == id).firstOrNull;

  Refund? refundUntuk(String kode) =>
      refund.where((r) => r.booking.code == kode).firstOrNull;

  /// Label status booking. "Refund diproses/selesai" diturunkan dari
  /// `cancellations.status`.
  LabelStatus labelStatus(BookingView b) {
    final st = StatusStyle.ofView(b);
    return LabelStatus(st.label, st.fg, st.bg);
  }

  /// Pendapatan Rapatin dari satu booking (aturan di `BookingRules`).
  int pendapatanRapatin(BookingView v) {
    final b = v.booking;
    final c = v.cancellation;
    final fullByDispute = v.disputes.any(
      (d) => d.outcome == DisputeOutcome.fullRefund,
    );
    switch (b.status) {
      case BookingStatus.cancelled:
        if (c == null) return 0;
        if (c.hasRefund && c.status != RefundStatus.done) return 0;
        final kind = !c.hasRefund
            ? RefundKind.none
            : (c.cancelledBy == CancelledBy.renter && !c.forceMajeure
                  ? RefundKind.renterStandard
                  : RefundKind.full);
        return BookingRules.rapatinRevenue(
          status: b.status,
          price: b.price,
          refund: kind,
          cancelledAfterDeadline: !c.hasRefund,
        );
      case BookingStatus.completed ||
          BookingStatus.noShow ||
          BookingStatus.paid:
        return BookingRules.rapatinRevenue(
          status: b.status,
          price: b.price,
          refund: fullByDispute ? RefundKind.full : RefundKind.none,
        );
      default:
        return 0;
    }
  }

  bool _bulanIni(BookingView b) =>
      b.startsAt.month == sekarang.month && b.startsAt.year == sekarang.year;

  int get pendapatanBulanIni =>
      bookings.where(_bulanIni).fold(0, (s, b) => s + pendapatanRapatin(b));

  /// Nilai transaksi (GMV) booking lunas/selesai bulan ini.
  int get gmvBulanIni => bookings
      .where((b) => b.isPaid && _bulanIni(b))
      .fold(0, (s, b) => s + b.total);

  List<Verifikasi> get verifikasiMenunggu =>
      verifikasi.where((v) => v.status == StatusAntrian.menunggu).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  List<Refund> get refundMenunggu =>
      refund.where((r) => r.status == RefundStatus.processing).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  /// Dana yang sudah boleh ditransfer ke mitra.
  List<Pencairan> get pencairanMenunggu =>
      pencairan.where((p) => p.status == PayoutStatus.ready).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  /// Dana yang belum boleh dicairkan (menunggu jendela sengketa).
  List<Pencairan> get pencairanDitahan =>
      pencairan.where((p) => p.status == PayoutStatus.held).toList()
        ..sort((a, b) => a.siapCairAt.compareTo(b.siapCairAt));

  List<Pencairan> get pencairanRiwayat =>
      pencairan
          .where(
            (p) =>
                p.status == PayoutStatus.paid ||
                p.status == PayoutStatus.cancelled,
          )
          .toList()
        ..sort(
          (a, b) => (b.dicairkanAt ?? b.siapCairAt).compareTo(
            a.dicairkanAt ?? a.siapCairAt,
          ),
        );

  List<PengajuanTempat> get tempatMenunggu =>
      tempat.where((t) => t.status == VerificationStatus.pending).toList()
        ..sort((a, b) => a.tenggat.compareTo(b.tenggat));

  List<Sengketa> get sengketaTerbuka =>
      sengketa.where((s) => s.terbuka).toList()..sort(
        (a, b) => a.dispute.adminDeadline.compareTo(b.dispute.adminDeadline),
      );

  /// Sengketa sudah diputuskan, bukti bayar ganti rugi menunggu verifikasi.
  List<Sengketa> get gantiRugiMenunggu =>
      sengketa.where((s) => s.menungguVerifikasiGantiRugi).toList()..sort(
        (a, b) => a.buktiGantiRugiMenunggu.first.uploadedAt.compareTo(
          b.buktiGantiRugiMenunggu.first.uploadedAt,
        ),
      );

  /// Ganti rugi lewat tenggat dan belum lunas/dibebaskan.
  List<Sengketa> get gantiRugiMenunggak =>
      sengketa.where((s) => s.gantiRugiMenunggak).toList();

  /// Gabungan tanpa duplikat: terbuka, bukti menunggu, atau menunggak.
  List<Sengketa> get sengketaPerluTindakan => [
    ...sengketaTerbuka,
    ...gantiRugiMenunggu.where((s) => !s.terbuka),
    ...gantiRugiMenunggak.where(
      (s) => !s.terbuka && !s.menungguVerifikasiGantiRugi,
    ),
  ];

  int get chatPerluDibalas => chat.where((c) => c.needsReply).length;

  int get bookingHariIni =>
      bookings.where((b) => _samaHari(b.startsAt, sekarang)).length;

  /// Jumlah booking dibuat per hari selama 14 hari terakhir (dari data).
  List<int> get bookingPerHari {
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    return [
      for (var i = 13; i >= 0; i--)
        bookings
            .where(
              (b) => _samaHari(
                b.booking.createdAt,
                hariIni.subtract(Duration(days: i)),
              ),
            )
            .length,
    ];
  }

  // ───────── Aksi ─────────
  // Galat dari repository diteruskan ke pemanggil supaya UI bisa memberi
  // tahu admin. Setelah berhasil, data dimuat ulang.

  Future<void> _aksi(Future<void> Function() jalankan) async {
    await jalankan();
    await muat(diam: true);
  }

  /// [nominal] = jumlah yang benar-benar masuk menurut admin (≤ sisa tagihan).
  Future<void> terimaPembayaran(Verifikasi v, int nominal) => _aksi(
    () => _repo.verifyPayment(v.payment.id, accept: true, amount: nominal),
  );

  Future<void> terbitkanQrisSisa(String bookingId) =>
      _aksi(() => _repo.issueTopupQris(bookingId));

  Future<void> koreksiNominal(Verifikasi v, int nominal, {String? catatan}) =>
      _aksi(
        () => _repo.correctPaymentAmount(v.payment.id, nominal, note: catatan),
      );

  Future<void> tolakPembayaran(Verifikasi v, String alasan) => _aksi(
    () =>
        _repo.verifyPayment(v.payment.id, accept: false, rejectReason: alasan),
  );

  Future<void> selesaikanRefund(Refund r, String referensi, BankAccount dari) =>
      _aksi(
        () => _repo.completeRefund(
          r.cancellation.id,
          reference: referensi,
          sentFrom: dari,
        ),
      );

  Future<void> cairkan(
    List<Pencairan> daftar,
    String referensi,
    BankAccount dari,
  ) => _aksi(
    () => _repo.markPayoutsPaid(
      [for (final p in daftar) p.payout.id],
      reference: referensi,
      sentFrom: dari,
    ),
  );

  Future<void> verifikasiTempat(
    PengajuanTempat t, {
    required bool setuju,
    String? catatan,
  }) => _aksi(
    () => _repo.verifyVenue(t.venue.id, approve: setuju, note: catatan),
  );

  Future<void> putuskanSengketa(
    Sengketa s,
    DisputeOutcome hasil, {
    int? sebagian,
    String? catatan,
    int? gantiRugi,
  }) => _aksi(
    () => _repo.resolveDispute(
      s.dispute.id,
      hasil,
      partialRefund: sebagian,
      note: catatan,
      damages: gantiRugi,
    ),
  );

  /// Jumlah kasus peringatan penyewa (satu sengketa dihitung sekali).
  int peringatanPenyewa(String renterId) =>
      renterWarnings.where((w) => w.renterId == renterId).kasus;

  /// 3 peringatan atau lebih: tandai penyewa bermasalah (tanpa blokir otomatis).
  bool penyewaBermasalah(String renterId) =>
      peringatanPenyewa(renterId) >= BookingPolicy.renterWarningLimit;

  /// 3 penalti atau lebih: tandai mitra bermasalah (tanpa blokir otomatis).
  bool mitraBermasalah(String partnerId) =>
      (penaltyCounts[partnerId] ?? 0) >= AdminPolicy.penaltyWarning;

  Future<void> terimaGantiRugi(Payment p, int nominal) =>
      _aksi(() => _repo.verifyDamages(p.id, true, amount: nominal));

  Future<void> tolakGantiRugi(Payment p, String alasan) =>
      _aksi(() => _repo.verifyDamages(p.id, false, rejectReason: alasan));

  Future<void> teruskanGantiRugi(Sengketa s, String referensi) =>
      _aksi(() => _repo.forwardDamages(s.dispute.id, referensi));

  Future<void> bebaskanGantiRugi(Sengketa s, String alasan) =>
      _aksi(() => _repo.waiveDamages(s.dispute.id, alasan));

  Future<void> suspendTempat(PengajuanTempat t, String alasan) =>
      _aksi(() => _repo.suspendVenue(t.venue.id, alasan));

  Future<void> bukaKembaliTempat(PengajuanTempat t) =>
      _aksi(() => _repo.reopenVenue(t.venue.id));

  /// Booking yang punya ulasan, terbaru dulu (halaman moderasi ulasan).
  List<BookingView> get ulasan => [
    for (final b in bookings)
      if (b.rating != null) b,
  ]..sort((a, b) => b.rating!.createdAt.compareTo(a.rating!.createdAt));

  Future<void> sembunyikanUlasan(BookingView v, String alasan) =>
      _aksi(() => _repo.hideReview(v.booking.id, hidden: true, reason: alasan));

  Future<void> tampilkanUlasan(BookingView v) =>
      _aksi(() => _repo.hideReview(v.booking.id, hidden: false));

  Future<void> suspendPengguna(Profile p, String alasan) =>
      _aksi(() => _repo.setUserSuspended(p.id, suspend: true, reason: alasan));

  Future<void> aktifkanPengguna(Profile p) =>
      _aksi(() => _repo.setUserSuspended(p.id, suspend: false));

  /// Jumlah booking milik pengguna (penyewa) atau di tempatnya (mitra).
  int jumlahBooking(Profile p) => bookings
      .where(
        (b) => p.role == UserRole.partner
            ? b.venue.partnerId == p.id
            : b.booking.renterId == p.id,
      )
      .length;

  Future<void> forceMajeure(BookingView b, String alasan) =>
      _aksi(() => _repo.forceMajeure(b.booking.id, alasan));

  Future<void> forceMajeureMassal(List<BookingView> daftar, String alasan) =>
      _aksi(
        () => _repo.forceMajeureBulk([
          for (final b in daftar) b.booking.id,
        ], alasan),
      );

  Future<void> batalkanBooking(BookingView b, String alasan) =>
      _aksi(() => _repo.cancelBooking(b.booking.id, alasan));

  /// Klaim satu voucher, terbaru dulu.
  List<ClaimRecord> klaimVoucher(Voucher v) => [
    for (final c in voucherClaims)
      if (c.voucherId == v.id) c,
  ]..sort((a, b) => b.claimedAt.compareTo(a.claimedAt));

  /// Booking yang memakai voucher: lunas (terpakai, termasuk yang kemudian
  /// batal) atau belum lunas tapi masih memegang voucher.
  List<BookingView> bookingVoucher(Voucher v) => [
    for (final b in bookings)
      if (b.booking.voucherId == v.id &&
          (b.booking.paidAt != null || b.booking.holdsVoucher))
        b,
  ];

  /// Untung (positif) atau rugi Rapatin dari booking lunas bervoucher ini.
  int hasilVoucher(Voucher v) =>
      bookingVoucher(v)
          .where((b) => b.booking.paidAt != null)
          .fold(0, (n, b) => n + pendapatanRapatin(b));

  String namaPengguna(String id) =>
      pengguna.where((p) => p.id == id).firstOrNull?.name ?? 'Akun terhapus';

  Future<void> hapusVoucher(Voucher v) =>
      _aksi(() => _repo.deleteVoucher(v.id));

  Future<void> simpanVoucher(Voucher v) => _aksi(() => _repo.saveVoucher(v));

  Future<void> aktifkanVoucher(Voucher v, bool aktif) =>
      _aksi(() => _repo.setVoucherActive(v.id, aktif));

  Future<void> setQris(String emv) => _aksi(() => _repo.setQris(emv));

  Future<void> hapusQris() => _aksi(_repo.clearQris);

  /// Versi QRIS yang sedang aktif (terbaru dengan EMV yang sama dengan setelan).
  QrisVersion? get qrisAktif {
    final id = settings.qrisVersionId;
    for (final v in qrisVersions) {
      if (v.id == id) return v;
    }
    return null;
  }

  static const _statusPindah = {
    BookingStatus.pendingConfirmation,
    BookingStatus.awaitingPayment,
    BookingStatus.partiallyPaid,
  };

  /// Booking berjalan yang masih terkunci di QRIS [versionId].
  List<BookingView> transaksiDiQris(String versionId) => [
    for (final b in bookings)
      if (b.booking.qrisVersionId == versionId &&
          {
            ..._statusPindah,
            BookingStatus.awaitingVerification,
          }.contains(b.booking.status))
        b,
  ];

  /// Bisa dipindah satu per satu ke QRIS aktif.
  bool bisaPindahQris(BookingView b) =>
      qrisAktif != null &&
      b.booking.qrisVersionId != null &&
      b.booking.qrisVersionId != qrisAktif!.id &&
      _statusPindah.contains(b.booking.status);

  Future<void> pindahkanQris(BookingView b, String alasan) =>
      _aksi(() => _repo.moveBookingQris(b.booking.id, alasan));

  Future<void> pindahkanQrisGanti(Sengketa d, String alasan) =>
      _aksi(() => _repo.moveDamagesQris(d.dispute.id, alasan));

  Future<int> pindahkanQrisMassal(String versionId, String alasan) async {
    var n = 0;
    await _aksi(() async => n = await _repo.moveQrisBulk(versionId, alasan));
    return n;
  }

  Future<({int cancelled, int skipped})> batalkanBookingQris(
    String versionId,
    String alasan,
  ) async {
    var r = (cancelled: 0, skipped: 0);
    await _aksi(
      () async => r = await _repo.cancelBookingsByQris(versionId, alasan),
    );
    return r;
  }

  /// Thread Bantuan milik [userId] yang memuat pesan pemilik sesudah [sejak].
  List<SupportThread> threadBukti(String userId, DateTime sejak) => [
    for (final t in chat)
      if (t.userId == userId &&
          t.messages.any((m) => !m.fromAdmin && m.createdAt.isAfter(sejak)))
        t,
  ];

  Future<void> koreksiRekening({
    required RecipientKind kind,
    required String itemId,
    required String threadId,
    required BankAccount rekening,
    required String alasan,
  }) => _aksi(
    () => _repo.correctRecipient(
      kind: kind,
      itemId: itemId,
      threadId: threadId,
      account: rekening,
      reason: alasan,
    ),
  );

  Future<void> setRekeningKeluar(BankAccount akun) =>
      _aksi(() => _repo.setDisbursementAccount(akun));

  Future<void> kirimPesan(SupportThread c, String teks) =>
      _aksi(() => _repo.sendSupportMessage(c.id, teks));

  Future<void> tandaiDibaca(SupportThread c) async {
    if (c.unread == 0) return;
    await _aksi(() => _repo.markThreadRead(c.id));
  }
}

bool _samaHari(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Satu rekening pengirim transfer keluar beserta pemakaiannya.
class RekeningKeluar {
  const RekeningKeluar({
    required this.bank,
    required this.nama,
    required this.pencairan,
    required this.refund,
    required this.terakhir,
  });
  final String bank;
  final String nama;
  final int pencairan;
  final int refund;
  final DateTime terakhir;
  int get total => pencairan + refund;
}

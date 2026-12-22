import '../core/policy/booking_policy.dart';
import '../domain/enums.dart';
import '../domain/venue.dart';

/// Rentang waktu rapat di sheet Filter. [selesai] eksklusif.
enum WaktuRapat {
  pagi('Pagi', 8, 11),
  siang('Siang', 11, 14),
  sore('Sore · promo', 14, 17),
  malam('Malam', 18, 21);

  const WaktuRapat(this.label, this.mulai, this.selesai);
  final String label;
  final int mulai;
  final int selesai;

  String get rentang =>
      '${mulai.toString().padLeft(2, '0')}.00–${selesai.toString().padLeft(2, '0')}.00';
}

/// Kriteria pencarian tempat rapat milik Penyewa. Semua kriteria opsional:
/// `FilterPencarian()` tanpa isi menampilkan seluruh tempat.
class FilterPencarian {
  const FilterPencarian({
    this.orang,
    this.tanggal,
    this.waktu,
    this.minOrderMin = batasBawahOrder,
    this.minOrderMaks = batasAtasOrder,
    this.fasilitas = const {},
  });

  static const batasBawahOrder = BookingPolicy.minOrderPerPerson;
  static const batasAtasOrder = 60000;

  /// Minimal 2 jam rapat harus muat di dalam jam buka tempat.
  static const minimalJam = 2;

  /// `null` berarti berapa pun jumlah orangnya.
  final int? orang;

  /// `null` berarti tanggal kapan saja.
  final DateTime? tanggal;

  /// `null` berarti semua jam.
  final WaktuRapat? waktu;
  final int minOrderMin;
  final int minOrderMaks;
  final Set<Facility> fasilitas;

  bool get budgetDibatasi =>
      minOrderMin > batasBawahOrder || minOrderMaks < batasAtasOrder;

  /// Jumlah filter yang sedang menyaring hasil, untuk badge tombol Filter.
  int get jumlahAktif =>
      (orang == null ? 0 : 1) +
      (tanggal == null ? 0 : 1) +
      (waktu == null ? 0 : 1) +
      (budgetDibatasi ? 1 : 0) +
      fasilitas.length;

  FilterPencarian copyWith({
    int? orang,
    bool hapusOrang = false,
    DateTime? tanggal,
    bool hapusTanggal = false,
    WaktuRapat? waktu,
    bool hapusWaktu = false,
    int? minOrderMin,
    int? minOrderMaks,
    Set<Facility>? fasilitas,
  }) => FilterPencarian(
    orang: hapusOrang ? null : (orang ?? this.orang),
    tanggal: hapusTanggal ? null : (tanggal ?? this.tanggal),
    waktu: hapusWaktu ? null : (waktu ?? this.waktu),
    minOrderMin: minOrderMin ?? this.minOrderMin,
    minOrderMaks: minOrderMaks ?? this.minOrderMaks,
    fasilitas: fasilitas ?? this.fasilitas,
  );

  /// Ruang yang muat untuk [orang] dan min. order-nya masuk budget.
  /// Ujung slider budget berarti tanpa batas, jadi ruang di luar rentang
  /// slider tetap tampil selama budget tidak dibatasi.
  bool _ruangCocok(Room r) {
    final n = orang;
    return r.isActive &&
        (n == null || (n >= r.capacityMin && n <= r.capacityMax)) &&
        (minOrderMin <= batasBawahOrder ||
            r.minOrderPerPerson >= minOrderMin) &&
        (minOrderMaks >= batasAtasOrder || r.minOrderPerPerson <= minOrderMaks);
  }

  bool _buka(Venue v) {
    final t = tanggal;
    if (t != null && v.closedWeekdays.contains(t.weekday)) return false;
    final w = waktu;
    if (w == null) return true;
    final bukaJam = v.openMinute / 60;
    final tutupJam = v.closeMinute / 60;
    final mulai = w.mulai > bukaJam ? w.mulai : bukaJam;
    final selesai = w.selesai < tutupJam ? w.selesai : tutupJam;
    return selesai - mulai >= minimalJam;
  }

  bool cocok(Venue v) =>
      _buka(v) &&
      fasilitas.every(v.roomFacilities.contains) &&
      v.rooms.any(_ruangCocok);

  List<Venue> saring(Iterable<Venue> venues) => venues.where(cocok).toList();
}

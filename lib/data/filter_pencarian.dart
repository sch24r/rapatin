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

/// Kriteria pencarian tempat rapat milik Penyewa.
class FilterPencarian {
  const FilterPencarian({
    required this.orang,
    required this.tanggal,
    this.waktu,
    this.minOrderMin = batasBawahOrder,
    this.minOrderMaks = batasAtasOrder,
    this.fasilitas = const {},
  });

  static const batasBawahOrder = BookingPolicy.minOrderPerPerson;
  static const batasAtasOrder = 60000;

  /// Minimal 2 jam rapat harus muat di dalam jam buka tempat.
  static const minimalJam = 2;

  final int orang;
  final DateTime tanggal;

  /// `null` berarti semua jam.
  final WaktuRapat? waktu;
  final int minOrderMin;
  final int minOrderMaks;
  final Set<Facility> fasilitas;

  /// Filter awal: 3 hari dari [now], 25 orang, malam.
  factory FilterPencarian.awal(DateTime now) => FilterPencarian(
    orang: 25,
    tanggal: DateTime(now.year, now.month, now.day + 3),
    waktu: WaktuRapat.malam,
  );

  bool get budgetDibatasi =>
      minOrderMin > batasBawahOrder || minOrderMaks < batasAtasOrder;

  /// Jumlah filter di luar orang/tanggal/jam, untuk badge tombol Filter.
  int get jumlahTambahan => fasilitas.length + (budgetDibatasi ? 1 : 0);

  FilterPencarian copyWith({
    int? orang,
    DateTime? tanggal,
    WaktuRapat? waktu,
    bool hapusWaktu = false,
    int? minOrderMin,
    int? minOrderMaks,
    Set<Facility>? fasilitas,
  }) => FilterPencarian(
    orang: orang ?? this.orang,
    tanggal: tanggal ?? this.tanggal,
    waktu: hapusWaktu ? null : (waktu ?? this.waktu),
    minOrderMin: minOrderMin ?? this.minOrderMin,
    minOrderMaks: minOrderMaks ?? this.minOrderMaks,
    fasilitas: fasilitas ?? this.fasilitas,
  );

  /// Ruang yang muat untuk [orang] dan min. order-nya masuk budget.
  bool _ruangCocok(Room r) =>
      r.isActive &&
      orang >= r.capacityMin &&
      orang <= r.capacityMax &&
      r.minOrderPerPerson >= minOrderMin &&
      r.minOrderPerPerson <= minOrderMaks;

  bool _buka(Venue v) {
    if (v.closedWeekdays.contains(tanggal.weekday)) return false;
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

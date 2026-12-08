/// Jam operasional: dipakai untuk batas respons mitra (jam buka kafe) dan
/// SLA admin (jam kerja admin). Semua [DateTime] adalah jam dinding WIB.
class BusinessHours {
  const BusinessHours({
    required this.openMinute,
    required this.closeMinute,
    this.closedWeekdays = const {},
  }) : assert(closeMinute > openMinute);

  /// Menit sejak 00.00 (mis. 10.00 = 600).
  final int openMinute;
  final int closeMinute;

  /// [DateTime.weekday]: 1 = Senin … 7 = Minggu.
  final Set<int> closedWeekdays;

  bool isOpenDay(DateTime d) => !closedWeekdays.contains(d.weekday);

  DateTime _at(DateTime day, int minute) =>
      DateTime(day.year, day.month, day.day, 0, minute);

  bool isOpenAt(DateTime t) {
    if (!isOpenDay(t)) return false;
    return !t.isBefore(_at(t, openMinute)) && t.isBefore(_at(t, closeMinute));
  }

  /// Waktu setelah [minutes] menit *jam buka* berlalu sejak [from].
  /// Jam tutup dan hari libur tidak dihitung.
  DateTime addBusinessMinutes(DateTime from, int minutes) {
    var remaining = minutes;
    var cursor = from;
    for (var i = 0; i < 400; i++) {
      final day = DateTime(cursor.year, cursor.month, cursor.day);
      if (isOpenDay(day)) {
        final open = _at(day, openMinute);
        final close = _at(day, closeMinute);
        final start = cursor.isBefore(open) ? open : cursor;
        if (start.isBefore(close)) {
          final avail = close.difference(start).inMinutes;
          if (remaining <= avail) {
            return start.add(Duration(minutes: remaining));
          }
          remaining -= avail;
        }
      }
      cursor = DateTime(day.year, day.month, day.day + 1);
    }
    throw StateError('Tidak ada jam buka dalam 400 hari.');
  }

  /// Menit jam buka antara [from] dan [to] (0 bila [to] sebelum [from]).
  int businessMinutesBetween(DateTime from, DateTime to) {
    if (!to.isAfter(from)) return 0;
    var total = 0;
    var cursor = from;
    for (var i = 0; i < 400 && cursor.isBefore(to); i++) {
      final day = DateTime(cursor.year, cursor.month, cursor.day);
      if (isOpenDay(day)) {
        final open = _at(day, openMinute);
        final close = _at(day, closeMinute);
        final s = cursor.isBefore(open) ? open : cursor;
        final e = to.isBefore(close) ? to : close;
        if (e.isAfter(s)) total += e.difference(s).inMinutes;
      }
      cursor = DateTime(day.year, day.month, day.day + 1);
    }
    return total;
  }
}

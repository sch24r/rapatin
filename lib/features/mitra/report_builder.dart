import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../domain/enums.dart';
import 'laporan_pdf.dart';
import 'partner_data.dart';

/// Susun laporan bulan [now] dari booking selesai milik mitra.
LaporanBulanan buildMonthlyReport(PartnerData d, DateTime now) {
  final venue = d.venue;
  final done = d.bookings
      .where(
        (b) =>
            b.status == BookingStatus.completed &&
            b.booking.startsAt.year == now.year &&
            b.booking.startsAt.month == now.month,
      )
      .toList();
  final lastDay = DateTime(now.year, now.month + 1, 0).day;
  final ranges = <(String, int, int)>[
    ('1–7', 1, 7),
    ('8–14', 8, 14),
    ('15–21', 15, 21),
    ('22–$lastDay', 22, lastDay),
  ];
  final perMinggu = <(String, int, int)>[
    for (final (label, from, to) in ranges)
      (
        label,
        done
            .where(
              (b) =>
                  b.booking.startsAt.day >= from &&
                  b.booking.startsAt.day <= to,
            )
            .length,
        done
            .where(
              (b) =>
                  b.booking.startsAt.day >= from &&
                  b.booking.startsAt.day <= to,
            )
            .fold<int>(0, (a, b) => a + b.booking.price.net),
      ),
  ];
  final counts = <String, int>{};
  for (final b in done) {
    counts[b.organizationName] = (counts[b.organizationName] ?? 0) + 1;
  }
  final orgs = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return LaporanBulanan(
    namaTempat: venue?.name ?? '-',
    bulan: namaBulanDari(now),
    tahun: now.year,
    rombongan: done.length,
    orangDatang: done.fold<int>(0, (a, b) => a + b.booking.guestCount),
    kotor: done.fold<int>(0, (a, b) => a + b.booking.price.gross),
    feePerBooking: BookingPolicy.partnerFee,
    rating: venue?.rating ?? 0,
    ulasan: venue?.ratingCount ?? 0,
    perMinggu: perMinggu,
    organisasi: [for (final e in orgs.take(5)) (e.key, e.value)],
  );
}

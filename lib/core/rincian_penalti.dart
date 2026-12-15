import '../domain/booking.dart';
import '../domain/enums.dart';
import 'format.dart';

/// Baris rincian satu penalti mitra (label, nilai) untuk layar admin dan mitra.
/// [booking] bisa null bila booking tak ada di daftar yang dimuat.
/// [admin] menentukan sudut pandang ("Tanggapan mitra" vs "Tanggapanmu").
List<(String, String)> rincianPenalti(
  PartnerPenalty p,
  BookingView? booking, {
  required bool admin,
}) {
  final rows = <(String, String)>[
    ('Kejadian', p.reason.label),
    ('Tanggal', tanggalJam(p.createdAt)),
  ];
  if (booking == null) return [...rows, ('Booking', 'Tidak ditemukan')];
  rows
    ..add(('Booking', '${booking.booking.eventName} (${booking.code})'))
    ..add(('Tempat', '${booking.venue.name} · ${booking.room.name}'))
    ..add(('Penyewa', booking.renterName));
  switch (p.reason) {
    case PenaltyReason.partnerCancel:
      final c = booking.cancellation;
      if (c != null) {
        if (c.reason != null) rows.add(('Alasan pembatalan', c.reason!));
        rows.add(('Refund ke penyewa', rupiah(c.refundAmount)));
      }
    case PenaltyReason.disputeUpheld:
      Dispute? d;
      for (final x in booking.disputes) {
        if (!x.isPartnerReport && x.status == DisputeStatus.resolved) d = x;
      }
      if (d != null) {
        rows.add(('Laporan penyewa', d.description));
        if (d.partnerResponse != null) {
          rows.add((
            admin ? 'Tanggapan mitra' : 'Tanggapanmu',
            d.partnerResponse!,
          ));
        }
        if (d.outcome != null) rows.add(('Keputusan admin', d.outcome!.label));
        if (d.partialRefundAmount != null) {
          rows.add(('Refund sebagian', rupiah(d.partialRefundAmount!)));
        }
        if (d.adminNote != null) rows.add(('Catatan admin', d.adminNote!));
      }
  }
  return rows;
}

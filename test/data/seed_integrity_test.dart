import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/enums.dart';

/// Setiap baris seed harus punya ikatan dan alasan: tak ada baris yatim, nama
/// yang tak cocok, kode booking yang tak ada, atau status yang tak didukung
/// baris turunannya. Seed ini sumber `supabase/seed.sql` dan demo dalam memori.
void main() {
  final now = DateTime(2026, 12, 7, 10);
  final b = InMemoryBackend(clock: () => now);
  SeedData.load(b, now: now);

  bool paidStatus(BookingStatus s) => const {
    BookingStatus.paid,
    BookingStatus.completed,
    BookingStatus.noShow,
  }.contains(s);

  String? partnerOf(String venueId) => b.venues[venueId]?.partnerId;

  group('akun', () {
    test(
      'setiap mitra punya tempat dan rekening; setiap penyewa punya organisasi',
      () {
        for (final p in b.profiles.values) {
          if (p.role == UserRole.partner) {
            expect(
              b.venues.values.any((v) => v.partnerId == p.id),
              isTrue,
              reason: 'mitra ${p.name} tanpa tempat',
            );
            expect(
              p.payoutAccount,
              isNotNull,
              reason: '${p.name} tanpa rekening',
            );
          }
          if (p.role == UserRole.renter) {
            expect(
              b.organizations.values.any((o) => o.ownerId == p.id),
              isTrue,
              reason: 'penyewa ${p.name} tanpa organisasi',
            );
          }
        }
      },
    );

    test('setiap penyewa dan mitra terlibat satu booking (kecuali tempat yang masih menunggu verifikasi)', () {
      for (final p in b.profiles.values.where(
        (x) => x.role != UserRole.admin,
      )) {
        final ada = b.bookings.values.any(
          (k) => k.renterId == p.id || partnerOf(k.venueId) == p.id,
        );
        final tempatBaru = b.venues.values.every(
          (v) =>
              v.partnerId != p.id ||
              v.verification == VerificationStatus.pending,
        );
        expect(
          ada || (p.role == UserRole.partner && tempatBaru),
          isTrue,
          reason:
              '${p.name} tak terikat booking apa pun dan bukan pendaftar baru',
        );
      }
    });

    test('email unik', () {
      final e = b.profiles.values.map((p) => p.email).toList();
      expect(e.toSet().length, e.length);
    });
  });

  group('tempat', () {
    test('setiap tempat punya pemilik mitra, kontak, dan ruang; anaknya menunjuk balik', () {
      for (final v in b.venues.values) {
        expect(b.profiles[v.partnerId]?.role, UserRole.partner, reason: v.name);
        expect(
          b.contacts.containsKey(v.id),
          isTrue,
          reason: '${v.name} tanpa kontak',
        );
        expect(v.rooms, isNotEmpty, reason: '${v.name} tanpa ruang');
        for (final r in v.rooms) {
          expect(r.venueId, v.id);
        }
        for (final m in v.menu) {
          expect(m.venueId, v.id);
        }
        for (final pr in v.promos) {
          expect(pr.venueId, v.id);
          for (final rid in pr.roomIds) {
            expect(v.rooms.any((r) => r.id == rid), isTrue);
          }
        }
      }
    });

    test('setiap organisasi dimiliki penyewa', () {
      for (final o in b.organizations.values) {
        expect(b.profiles[o.ownerId]?.role, UserRole.renter);
      }
    });
  });

  group('booking', () {
    test('kepemilikan: penyewa, organisasinya, ruang, tempat saling cocok', () {
      for (final k in b.bookings.values) {
        expect(b.profiles[k.renterId]?.role, UserRole.renter, reason: k.code);
        expect(
          b.organizations[k.organizationId]?.ownerId,
          k.renterId,
          reason: k.code,
        );
        final room = b.roomOf(k.roomId);
        expect(room.venueId, k.venueId, reason: k.code);
        expect(
          k.guestCount,
          inInclusiveRange(room.capacityMin, room.capacityMax),
          reason: '${k.code} di luar kapasitas',
        );
        expect(k.totalAmount, k.price.total, reason: '${k.code} total');
      }
    });

    test('kode booking unik', () {
      final c = b.bookings.values.map((k) => k.code).toList();
      expect(c.toSet().length, c.length);
    });

    test('urutan waktu masuk akal', () {
      for (final k in b.bookings.values) {
        if (k.acceptedAt != null) {
          expect(!k.acceptedAt!.isBefore(k.createdAt), isTrue, reason: k.code);
        }
        if (k.paidAt != null) {
          expect(
            k.acceptedAt,
            isNotNull,
            reason: '${k.code} dibayar sebelum diterima',
          );
          expect(!k.paidAt!.isBefore(k.acceptedAt!), isTrue, reason: k.code);
          expect(
            k.paidAt!.isBefore(k.startsAt),
            isTrue,
            reason: '${k.code} lunas setelah acara mulai',
          );
        }
        if (k.checkedInAt != null) {
          expect(paidStatus(k.status), isTrue, reason: k.code);
        }
      }
    });

    test(
      'booking yang sudah lunas punya pembayaran sah senilai paid_amount',
      () {
        for (final k in b.bookings.values.where((x) => x.paidAt != null)) {
          final sah = b.payments.values
              .where(
                (p) => p.bookingId == k.id && p.status == PaymentStatus.valid,
              )
              .fold<int>(0, (s, p) => s + (p.confirmedAmount ?? 0));
          expect(
            sah,
            k.paidAmount,
            reason: '${k.code} paid_amount tak cocok dengan pembayaran sah',
          );
        }
      },
    );

    test(
      'payout hanya untuk booking lunas, atas nama mitra pemilik tempat',
      () {
        for (final p in b.payouts.values) {
          final k = b.bookings[p.bookingId]!;
          expect(k.paidAt, isNotNull, reason: '${k.code} payout tanpa lunas');
          expect(p.partnerId, partnerOf(k.venueId), reason: k.code);
        }
      },
    );

    test(
      'selesai/tidak datang punya satu payout; batal setelah lunas dibatalkan',
      () {
        for (final k in b.bookings.values) {
          final po = b.payouts.values
              .where((p) => p.bookingId == k.id)
              .toList();
          if (k.status == BookingStatus.completed ||
              k.status == BookingStatus.noShow) {
            expect(po.length, 1, reason: '${k.code} tanpa payout');
          }
          if (k.status == BookingStatus.cancelled && k.paidAt != null) {
            expect(po.single.status, PayoutStatus.cancelled, reason: k.code);
          }
        }
      },
    );

    test('rekening payout = rekening mitra pemilik tempat', () {
      for (final p in b.payouts.values) {
        final acc = b.profiles[p.partnerId]!.payoutAccount!;
        expect(p.recipientBank, acc.bank);
        expect(p.recipientAccountNumber, acc.accountNumber);
        if (p.status == PayoutStatus.paid) {
          expect(p.transferReference, isNotNull);
          expect(p.paidAt, isNotNull);
        }
      }
    });
  });

  group('uang', () {
    test('nama pengirim pembayaran = nama penyewa booking itu', () {
      for (final p in b.payments.values) {
        final k = b.bookings[p.bookingId]!;
        expect(
          p.senderAccountName,
          b.profiles[k.renterId]!.name,
          reason: 'pembayaran ${k.code} atas nama orang lain',
        );
      }
    });

    test('jalur bukti mengikuti pemilik: payment-proofs/<penyewa>/...', () {
      for (final p in b.payments.values) {
        final k = b.bookings[p.bookingId]!;
        expect(p.proofPath, startsWith('payment-proofs/${k.renterId}/'));
      }
    });

    test('pembatalan: refund tak melebihi total; batal setelah lunas punya baris refund', () {
      for (final c in b.cancellations.values) {
        final k = b.bookings[c.bookingId]!;
        expect(
          c.refundAmount,
          lessThanOrEqualTo(k.totalAmount),
          reason: k.code,
        );
        if (k.status == BookingStatus.cancelled) {
          expect(c.cancelledBy, k.cancelledBy, reason: k.code);
        } else {
          // Refund dari keputusan sengketa: booking tetap selesai.
          final d = b.disputes.values.singleWhere((x) => x.bookingId == k.id);
          expect(c.cancelledBy, CancelledBy.admin, reason: k.code);
          expect(d.reporterRole, UserRole.renter, reason: k.code);
          expect(d.status, DisputeStatus.resolved, reason: k.code);
          expect(d.partialRefundAmount, c.refundAmount, reason: k.code);
          final po = b.payouts.values.singleWhere((p) => p.bookingId == k.id);
          expect(
            po.net,
            k.price.net - c.refundAmount,
            reason: '${k.code} net payout',
          );
        }
      }
      for (final k in b.bookings.values.where(
        (x) => x.status == BookingStatus.cancelled && x.paidAt != null,
      )) {
        expect(
          b.cancellations.values.any((c) => c.bookingId == k.id),
          isTrue,
          reason: '${k.code} batal setelah lunas tanpa baris refund',
        );
      }
    });

    test('ubah jadwal menunjuk booking lunas dengan jadwal lama yang sama', () {
      for (final r in b.reschedules.values) {
        final k = b.bookings[r.bookingId]!;
        expect(paidStatus(k.status), isTrue, reason: k.code);
        expect(r.oldStartsAt, k.startsAt, reason: k.code);
      }
    });
  });

  group('sengketa dan sanksi', () {
    test(
      'pelapor adalah pihak booking itu; booking lunas; bukti milik pelapor',
      () {
        for (final d in b.disputes.values) {
          final k = b.bookings[d.bookingId]!;
          expect(k.paidAt, isNotNull, reason: k.code);
          final pelapor = d.reporterRole == UserRole.renter
              ? k.renterId
              : partnerOf(k.venueId);
          expect(d.reporterId, pelapor, reason: k.code);
          expect(d.evidencePaths, isNotEmpty, reason: '${k.code} tanpa bukti');
          for (final f in d.evidencePaths) {
            expect(f, startsWith('dispute-evidence/${d.reporterId}/'));
          }
        }
      },
    );

    test('keputusan lengkap (hasil, admin, waktu); yang belum diputuskan tanpa hasil', () {
      for (final d in b.disputes.values) {
        if (d.status == DisputeStatus.resolved) {
          expect(d.outcome, isNotNull);
          expect(d.adminId, isNotNull);
          expect(d.resolvedAt, isNotNull);
        } else {
          expect(d.outcome, isNull);
        }
      }
    });

    test('laporan penyewa yang masih terbuka menahan dana', () {
      for (final d in b.disputes.values.where(
        (x) =>
            x.reporterRole == UserRole.renter && x.status == DisputeStatus.open,
      )) {
        final po = b.payouts.values.singleWhere(
          (p) => p.bookingId == d.bookingId,
        );
        expect(po.heldByDispute, isTrue);
      }
    });

    test('peringatan penyewa lahir hanya dari laporan mitra yang diputuskan, dan sebaliknya', () {
      for (final w in b.renterWarnings.values) {
        final d = b.disputes[w.disputeId]!;
        expect(d.reporterRole, UserRole.partner);
        expect(d.status, DisputeStatus.resolved);
        expect(d.bookingId, w.bookingId);
        expect(b.bookings[w.bookingId]!.renterId, w.renterId);
      }
      for (final d in b.disputes.values.where(
        (x) =>
            x.reporterRole == UserRole.partner &&
            x.status == DisputeStatus.resolved,
      )) {
        final ada = b.renterWarnings.values.any((w) => w.disputeId == d.id);
        final wajib =
            d.outcome == DisputeOutcome.warning ||
            d.outcome == DisputeOutcome.damages;
        expect(ada, wajib, reason: 'peringatan vs hasil ${d.outcome}');
      }
    });

    test('penalti mitra: batal sepihak setelah lunas, atau laporan penyewa dinyatakan benar', () {
      for (final p in b.penalties.values) {
        final k = b.bookings[p.bookingId]!;
        expect(partnerOf(k.venueId), p.partnerId);
        switch (p.reason) {
          case PenaltyReason.partnerCancel:
            expect(k.cancelledBy, CancelledBy.partner);
            expect(k.paidAt, isNotNull);
          case PenaltyReason.disputeUpheld:
            final d = b.disputes.values.singleWhere(
              (x) => x.bookingId == k.id && x.reporterRole == UserRole.renter,
            );
            expect(
              d.outcome,
              anyOf(DisputeOutcome.fullRefund, DisputeOutcome.partialRefund),
            );
        }
      }
    });
  });

  group('ulasan, notifikasi, bantuan', () {
    test('ulasan hanya untuk booking selesai', () {
      for (final r in b.ratings.values) {
        expect(b.bookings[r.bookingId]!.status, BookingStatus.completed);
      }
    });

    test('penerima notifikasi ada, dan terlibat di booking yang dirujuk', () {
      for (final n in b.notifications.values) {
        expect(b.profiles.containsKey(n.recipientId), isTrue);
        if (n.bookingId != null) {
          final k = b.bookings[n.bookingId]!;
          expect(
            n.recipientId == k.renterId ||
                n.recipientId == partnerOf(k.venueId),
            isTrue,
            reason: '"${n.title}" dikirim ke orang di luar booking ${k.code}',
          );
        }
      }
    });

    test('kode booking yang disebut di teks notifikasi dan bantuan benar-benar ada', () {
      final ada = b.bookings.values.map((k) => k.code).toSet();
      final re = RegExp(r'RPT-\d{4}');
      final teks = <String>[
        for (final n in b.notifications.values) '${n.title} ${n.body}',
        for (final t in b.supportThreads.values) ...[
          t.subject,
          for (final m in t.messages) m.body,
        ],
      ];
      for (final t in teks) {
        for (final m in re.allMatches(t)) {
          expect(
            ada.contains(m.group(0)),
            isTrue,
            reason: '"$t" menyebut ${m.group(0)} yang tak ada',
          );
        }
      }
    });

    test(
      'percakapan bantuan yang menyebut booking dimiliki pihak yang bertanya',
      () {
        for (final t in b.supportThreads.values) {
          expect(b.profiles.containsKey(t.userId), isTrue);
          for (final m in RegExp(r'RPT-\d{4}').allMatches(t.subject)) {
            final k = b.bookings.values.singleWhere(
              (x) => x.code == m.group(0),
            );
            final pihak = t.role == UserRole.renter
                ? k.renterId
                : partnerOf(k.venueId);
            expect(
              pihak,
              t.userId,
              reason: '${t.subject}: ${m.group(0)} bukan milik ${t.userName}',
            );
          }
        }
      },
    );
  });
}

import '../../core/photo_store.dart';

import 'dart:typed_data';

import '../../core/policy/booking_policy.dart';
import '../../core/qris/qris_codec.dart';
import '../../core/policy/booking_rules.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import 'ids.dart';
import '../repositories/repositories.dart' show SupportMessage, SupportThread;
import 'in_memory_backend.dart';

/// Data contoh. Satu sumber untuk backend in-memory (demo web/mobile) dan
/// `supabase/seed.sql` (dibangkitkan oleh `tool/gen_seed.dart`).
/// Semua waktu relatif terhadap [SeedData.build] `now`.
abstract final class SeedData {
  static const demoPassword = 'rapatin-demo';

  /// QRIS statis contoh (merchant fiktif, CRC valid).
  static String sampleQris() {
    final body = [
      const Tlv('00', '01'),
      const Tlv('01', '11'),
      Tlv(
        '51',
        [
          const Tlv('00', 'ID.CO.QRIS.WWW'),
          const Tlv('02', 'ID1026012345678'),
          const Tlv('03', 'UMI'),
        ].map((t) => t.encode()).join(),
      ),
      const Tlv('52', '5812'),
      const Tlv('53', '360'),
      const Tlv('58', 'ID'),
      const Tlv('59', 'RAPATIN COFFEE'),
      const Tlv('60', 'SURABAYA'),
      const Tlv('61', '60111'),
      const Tlv('62', '0703A01'),
    ].map((t) => t.encode()).join();
    final withTag = '${body}6304';
    return '$withTag${QrisCodec.crc16(withTag)}';
  }

  static const img = (
    resto: 'assets/images/Kingkong_Resto.png',
    rotan: 'assets/images/kafe_rotan.jpg',
    kaca: 'assets/images/ruang_kaca.jpg',
    kantin: 'assets/images/kantin_kampus.jpg',
    ayam: 'assets/images/menu_ayam_bakar.jpg',
    nasi: 'assets/images/menu_nasi_goreng.jpg',
  );

  // ID tetap
  static final adminId = Ids.of('profile', 1);
  static final partnerIds = [for (var i = 2; i <= 6; i++) Ids.of('profile', i)];
  static final renterIds = [
    for (var i = 10; i <= 13; i++) Ids.of('profile', i),
  ];

  /// Isi [b] dengan seed. [withQris] false = demo "QRIS belum tersedia".
  static void load(
    InMemoryBackend b, {
    required DateTime now,
    bool withQris = true,
  }) {
    DateTime at(int days, int h, [int m = 0]) =>
        DateTime(now.year, now.month, now.day + days, h, m);
    DateTime ago({int h = 0, int m = 0}) =>
        now.subtract(Duration(hours: h, minutes: m));

    // ----- Akun -----
    void profile(Profile p, String email) {
      b.profiles[p.id] = p;
      b.passwords[email] = demoPassword;
    }

    profile(
      Profile(
        id: adminId,
        role: UserRole.admin,
        name: 'Admin Rapatin',
        email: 'admin@rapatin.id',
        createdAt: at(-60, 9),
      ),
      'admin@rapatin.id',
    );
    const partnerData = [
      (
        'Mamed Santoso',
        'mitra1@rapatin.id',
        'Pemilik',
        'BCA',
        '1234004821',
        'Mamed Santoso',
      ),
      (
        'Rina Kusuma',
        'mitra2@rapatin.id',
        'Manajer',
        'Mandiri',
        '1400012345678',
        'Rina Kusuma',
      ),
      (
        'Budi Hartono',
        'mitra3@rapatin.id',
        'Pemilik',
        'BNI',
        '0456781234',
        'Budi Hartono',
      ),
      (
        'Sari Wulandari',
        'mitra4@rapatin.id',
        'Pemilik',
        'BRI',
        '002301045678900',
        'Sari Wulandari',
      ),
      (
        'Dewi Anggraini',
        'mitra5@rapatin.id',
        'Pemilik',
        'GoPay',
        '081234567890',
        'Dewi Anggraini',
      ),
    ];
    for (var i = 0; i < partnerData.length; i++) {
      final d = partnerData[i];
      profile(
        Profile(
          id: partnerIds[i],
          role: UserRole.partner,
          name: d.$1,
          email: d.$2,
          phone: '08123${(4000 + i * 111)}77',
          partnerPosition: d.$3,
          payoutAccount: BankAccount(
            bank: d.$4,
            accountNumber: d.$5,
            accountName: d.$6,
          ),
          createdAt: at(-50, 9),
        ),
        d.$2,
      );
    }
    const renterData = [
      ('Alden Pratama', 'penyewa1@rapatin.id', 'BEM Fakultas Teknik'),
      ('Nadia Putri', 'penyewa2@rapatin.id', 'HIMA Informatika'),
      ('Raka Mahendra', 'penyewa3@rapatin.id', 'UKM Fotografi'),
      ('Salsa Amelia', 'penyewa4@rapatin.id', 'Panitia Dies Natalis'),
    ];
    final orgIds = <String>[];
    for (var i = 0; i < renterData.length; i++) {
      final d = renterData[i];
      profile(
        Profile(
          id: renterIds[i],
          role: UserRole.renter,
          name: d.$1,
          email: d.$2,
          phone: '08571234${(500 + i)}',
          campus: 'Institut Teknologi Sepuluh Nopember',
          createdAt: at(-40, 9),
        ),
        d.$2,
      );
      final oid = Ids.of('organization', i + 1);
      orgIds.add(oid);
      b.organizations[oid] = Organization(
        id: oid,
        ownerId: renterIds[i],
        name: d.$3,
        type: 'Organisasi mahasiswa',
        position: 'Ketua',
        campus: 'Institut Teknologi Sepuluh Nopember',
        groupSize: 25,
      );
    }

    // ----- Tempat -----
    final menu = <String, List<MenuItem>>{};
    List<MenuItem> menuFor(String venueId, int n) => menu[venueId] ??= [
      MenuItem(
        id: Ids.of('menu', n * 2 - 1),
        venueId: venueId,
        name: 'Paket Rapat A',
        description: 'Nasi ayam bakar, sambal, es teh',
        price: 35000,
        photo: img.ayam,
      ),
      MenuItem(
        id: Ids.of('menu', n * 2),
        venueId: venueId,
        name: 'Paket Rapat B',
        description: 'Nasi goreng, kerupuk, kopi/teh',
        price: 30000,
        photo: img.nasi,
      ),
    ];

    Venue venue(
      int n,
      int partnerIdx, {
      required String name,
      required String area,
      required String address,
      required int open,
      required int close,
      required String photo,
      required List<Facility> facilities,
      required List<Room> rooms,
      Set<int> closed = const {},
      double rating = 0,
      int ratingCount = 0,
      VerificationStatus verification = VerificationStatus.verified,
      List<Promo> promos = const [],
      String? rules,
      bool tax = false,
    }) {
      final id = Ids.of('venue', n);
      final v = Venue(
        id: id,
        partnerId: partnerIds[partnerIdx],
        name: name,
        area: area,
        address: address,
        description: 'Ruang rapat nyaman untuk organisasi mahasiswa.',
        openMinute: open * 60,
        closeMinute: close * 60,
        closedWeekdays: closed.toList(),
        photos: [photo],
        facilities: facilities,
        houseRules:
            rules ??
            'Dilarang membawa makanan/minuman dari luar. Minimum order tidak dapat diuangkan. '
                'Jaga kebersihan ruangan.',
        priceIncludesTax: tax,
        verification: verification,
        verifiedAt: verification == VerificationStatus.verified
            ? at(-30, 10)
            : null,
        verifiedBy: verification == VerificationStatus.verified
            ? adminId
            : null,
        rating: rating,
        ratingCount: ratingCount,
        createdAt: at(-45, 9),
        rooms: [for (final r in rooms) r.copyWith(venueId: id)],
        menu: menuFor(id, n),
        promos: [for (final p in promos) p.copyWith(venueId: id)],
      );
      b.putVenue(v);
      b.contacts[id] = VenueContact(
        venueId: id,
        phone: '031-5990${n}00',
        whatsapp: '62812345${n}000',
      );
      return v;
    }

    Room room(
      int n,
      String name,
      int min,
      int max,
      int rate,
      int minOrder,
      String photo, {
      int maxHours = 3,
      List<Facility>? f,
    }) => Room(
      id: Ids.of('room', n),
      venueId: '',
      name: name,
      capacityMin: min,
      capacityMax: max,
      hourlyRate: rate,
      minOrderPerPerson: minOrder,
      maxDurationHours: maxHours,
      photo: photo,
      facilities:
          f ??
          const [
            Facility.privateRoom,
            Facility.projector,
            Facility.powerOutlet,
          ],
    );

    final kingKong = venue(
      1,
      0,
      name: 'King Kong Resto',
      area: 'Gubeng',
      address: 'Jl. Raya Gubeng No. 12, Surabaya',
      open: 10,
      close: 22,
      photo: img.resto,
      facilities: const [
        Facility.privateRoom,
        Facility.projector,
        Facility.powerOutlet,
        Facility.wifi,
      ],
      rooms: [
        room(1, 'Reguler', 10, 20, 20000, 30000, img.rotan, maxHours: 2),
        room(2, 'VIP', 10, 40, 75000, 35000, img.resto),
        room(3, 'Privat', 6, 12, 50000, 40000, img.kaca),
      ],
      promos: [
        Promo(
          id: Ids.of('promo', 1),
          venueId: '',
          name: 'Promo sore',
          startMinute: 14 * 60,
          endMinute: 17 * 60,
          weekdays: const [1, 2, 3, 4, 5],
          percent: 10,
        ),
      ],
      tax: true,
    );
    final rotan = venue(
      2,
      1,
      name: 'Kopi Rotan Keputih',
      area: 'Keputih',
      address: 'Jl. Keputih Tegal No. 8, Surabaya',
      open: 8,
      close: 23,
      photo: img.rotan,
      facilities: const [
        Facility.powerOutlet,
        Facility.wifi,
        Facility.whiteboard,
      ],
      rooms: [
        room(
          4,
          'Area Semi-privat',
          8,
          24,
          20000,
          25000,
          img.rotan,
          f: const [Facility.powerOutlet, Facility.wifi],
        ),
      ],
      promos: [
        Promo(
          id: Ids.of('promo', 2),
          venueId: '',
          name: 'Promo siang',
          startMinute: 13 * 60,
          endMinute: 16 * 60,
          weekdays: const [1, 2, 3, 4, 5],
          percent: 15,
        ),
      ],
    );
    final kaca = venue(
      3,
      2,
      name: 'Teras Kaca Coffee',
      area: 'Sukolilo',
      address: 'Jl. Arief Rahman Hakim No. 31, Surabaya',
      open: 9,
      close: 21,
      closed: {DateTime.sunday},
      photo: img.kaca,
      facilities: const [
        Facility.airConditioner,
        Facility.wifi,
        Facility.privateRoom,
      ],
      rooms: [room(5, 'Ruang Kaca', 6, 14, 60000, 30000, img.kaca)],
    );
    final sinar = venue(
      4,
      3,
      name: 'Warung Sinar Kampus',
      area: 'Mulyosari',
      address: 'Jl. Mulyosari No. 140, Surabaya',
      open: 7,
      close: 22,
      photo: img.kantin,
      facilities: const [Facility.whiteboard, Facility.powerOutlet],
      rooms: [
        room(
          6,
          'Lantai 2',
          15,
          60,
          20000,
          20000,
          img.kantin,
          f: const [Facility.powerOutlet],
        ),
      ],
    );
    venue(
      5,
      4,
      name: 'Kedai Senja',
      area: 'Gebang',
      address: 'Jl. Gebang Putih No. 5, Surabaya',
      open: 10,
      close: 22,
      photo: img.rotan,
      verification: VerificationStatus.pending,
      facilities: const [Facility.wifi, Facility.powerOutlet],
      rooms: [room(7, 'Ruang Senja', 6, 16, 40000, 25000, img.rotan)],
    );

    // ----- Pengaturan pembayaran -----
    b.settings = PaymentSettings(
      disbursementAccount: const BankAccount(
        bank: 'BCA',
        accountName: 'PT Rapatin Digital',
      ),
      qrisEmv: withQris ? sampleQris() : null,
      merchantName: withQris ? 'RAPATIN COFFEE' : null,
      nmid: withQris ? 'ID1026012345678' : null,
      updatedBy: withQris ? adminId : null,
      updatedAt: withQris ? at(-20, 10) : null,
    );

    // ----- Booking -----
    var n = 0;
    Booking booking(
      Venue v,
      Room r,
      int renter, {
      required DateTime starts,
      required int hours,
      required int guests,
      required BookingStatus status,
      required DateTime created,
      String event = 'Rapat koordinasi',
      int code = 0,
      DateTime? accepted,
      DateTime? paidAt,
      int unique = 0,
      DateTime? checkedIn,
      CancelledBy? cancelledBy,
      DateTime? cancelledAt,
      String? cancelReason,
      RejectReason? reject,
      DateTime? paymentDeadline,
      int rescheduleCount = 0,
      String? notes,
    }) {
      n++;
      final ends = starts.add(Duration(hours: hours));
      final fee = r.hourlyRate * hours;
      final minOrder = r.minOrderPerPerson * guests;
      final price = PriceBreakdown(
        roomFee: fee,
        minOrderTotal: minOrder,
        discount: 0,
        uniqueCode: unique,
      );
      final booking = Booking(
        id: Ids.of('booking', n),
        code: 'RPT-${(code == 0 ? 427 + n : code).toString().padLeft(4, '0')}',
        renterId: renterIds[renter],
        organizationId: orgIds[renter],
        roomId: r.id,
        venueId: v.id,
        eventName: event,
        notes: notes,
        startsAt: starts,
        endsAt: ends,
        guestCount: guests,
        roomFee: fee,
        minOrderTotal: minOrder,
        uniqueCode: unique,
        totalAmount: price.total,
        paidAmount: paidAt != null ? price.total : 0,
        createdAt: created,
        status: status,
        rejectReason: reject,
        acceptedAt: accepted,
        responseDeadline: BookingRules.responseDeadline(created, v.hours),
        paymentDeadline:
            paymentDeadline ??
            (accepted == null
                ? null
                : BookingRules.paymentDeadline(
                    acceptedAt: accepted,
                    createdAt: created,
                    startsAt: starts,
                  )),
        paidAt: paidAt,
        cancelDeadline: paidAt == null
            ? null
            : BookingRules.cancelDeadline(starts),
        checkedInAt: checkedIn,
        completedAt: status == BookingStatus.completed ? ends : null,
        rescheduleCount: rescheduleCount,
        cancelledBy: cancelledBy,
        cancelledAt: cancelledAt,
        cancelReason: cancelReason,
      );
      b.bookings[booking.id] = booking;
      return booking;
    }

    Payment payment(
      Booking bk, {
      required DateTime uploaded,
      PaymentStatus status = PaymentStatus.pending,
      String? rejectReason,
      int? amount,
      String bank = 'BCA',
      String? name,
    }) {
      final id = Ids.of('payment', b.payments.length + 1);
      final path = 'payment-proofs/${bk.renterId}/${bk.id}-$id.jpg';
      photoStore.putAt(
        path,
        Uint8List.fromList(
          List.generate(64, (i) => (i * 7 + b.payments.length) & 0xff),
        ),
      );
      final p = Payment(
        id: id,
        bookingId: bk.id,
        proofPath: path,
        proofHash: 'seed-hash-$id',
        confirmedAmount: status == PaymentStatus.valid
            ? (amount ?? bk.totalAmount)
            : null,
        senderBank: bank,
        senderAccountName: name ?? b.profiles[bk.renterId]!.name,
        status: status,
        rejectReason: rejectReason,
        adminId: status == PaymentStatus.pending ? null : adminId,
        uploadedAt: uploaded,
        verifiedAt: status == PaymentStatus.pending
            ? null
            : uploaded.add(const Duration(minutes: 12)),
      );
      b.payments[id] = p;
      return p;
    }

    Payout payout(
      Booking bk,
      PayoutStatus status, {
      bool disputeHold = false,
      DateTime? paidAt,
      int? net,
    }) {
      final partner = b.profiles[b.venueOf(bk.venueId).partnerId]!;
      final acc = partner.payoutAccount!;
      final id = Ids.of('payout', b.payouts.length + 1);
      final p = Payout(
        id: id,
        bookingId: bk.id,
        partnerId: partner.id,
        gross: bk.price.gross,
        partnerFee: bk.price.partnerFee,
        net: net ?? bk.price.net,
        readyAt: BookingRules.payoutReadyAt(bk.endsAt),
        recipientBank: acc.bank,
        recipientAccountNumber: acc.accountNumber!,
        recipientAccountName: acc.accountName,
        status: status,
        heldByDispute: disputeHold,
        sentFromBank: status == PayoutStatus.paid ? 'BCA' : null,
        sentFromAccountName: status == PayoutStatus.paid
            ? 'PT Rapatin Digital'
            : null,
        transferReference: status == PayoutStatus.paid
            ? 'TRF-SEED-${n}77'
            : null,
        adminId: status == PayoutStatus.paid ? adminId : null,
        paidAt: paidAt,
      );
      b.payouts[id] = p;
      return p;
    }

    // 1. RPT-0427 — lunas, 3 hari lagi (booking utama demo)
    final main = booking(
      kingKong,
      kingKong.rooms[1],
      0,
      code: 427,
      starts: at(3, 19),
      hours: 2,
      guests: 25,
      status: BookingStatus.paid,
      created: ago(h: 30),
      accepted: ago(h: 29),
      paidAt: ago(h: 6),
      unique: 427,
      event: 'Rapat Koordinasi Dies Natalis',
      notes:
          'Butuh proyektor dan 2 colokan tambahan. Datang 15 menit lebih awal.',
    );
    payment(main, uploaded: ago(h: 7), status: PaymentStatus.valid);
    payout(main, PayoutStatus.held);

    // 2. Menunggu konfirmasi mitra
    booking(
      rotan,
      rotan.rooms[0],
      1,
      starts: at(2, 13),
      hours: 2,
      guests: 12,
      status: BookingStatus.pendingConfirmation,
      created: ago(m: 8),
      event: 'Rapat HIMA',
    );

    // 3. Menunggu pembayaran
    booking(
      kaca,
      kaca.rooms[0],
      0,
      starts: at(4, 10),
      hours: 2,
      guests: 8,
      status: BookingStatus.awaitingPayment,
      created: ago(m: 40),
      accepted: ago(m: 20),
      unique: 318,
      event: 'Diskusi proposal',
    );

    // 4. Menunggu verifikasi admin (baru)
    final v1 = booking(
      kingKong,
      kingKong.rooms[0],
      2,
      starts: at(3, 15),
      hours: 2,
      guests: 14,
      status: BookingStatus.awaitingVerification,
      created: ago(h: 2),
      accepted: ago(h: 1, m: 40),
      unique: 205,
      event: 'Briefing UKM',
    );
    payment(v1, uploaded: ago(m: 12), bank: 'Mandiri', name: 'Raka Mahendra');

    // 5. Menunggu verifikasi (lewat target SLA, nominal kurang)
    final v2 = booking(
      sinar,
      sinar.rooms[0],
      3,
      starts: at(5, 9),
      hours: 3,
      guests: 20,
      status: BookingStatus.awaitingVerification,
      created: ago(h: 3),
      accepted: ago(h: 2, m: 30),
      unique: 611,
      event: 'Panitia Dies Natalis',
    );
    payment(v2, uploaded: ago(h: 1, m: 5), bank: 'GoPay');

    // 6. Selesai 3 hari lalu — payout siap dicairkan
    final done1 = booking(
      kingKong,
      kingKong.rooms[1],
      0,
      starts: at(-3, 13),
      hours: 2,
      guests: 20,
      status: BookingStatus.completed,
      created: ago(h: 24 * 7),
      accepted: ago(h: 24 * 7 - 1),
      paidAt: ago(h: 24 * 6),
      checkedIn: at(-3, 13),
      unique: 133,
      event: 'Rapat evaluasi',
    );
    payment(
      done1,
      uploaded: ago(h: 24 * 6 + 1),
      status: PaymentStatus.valid,
    );
    payout(done1, PayoutStatus.ready);

    // 7. Selesai 12 hari lalu — payout sudah dicairkan
    final done2 = booking(
      rotan,
      rotan.rooms[0],
      1,
      starts: at(-12, 15),
      hours: 2,
      guests: 16,
      status: BookingStatus.completed,
      created: ago(h: 24 * 18),
      accepted: ago(h: 24 * 18 - 1),
      paidAt: ago(h: 24 * 17),
      checkedIn: at(-12, 15),
      unique: 542,
      event: 'Workshop',
    );
    payment(
      done2,
      uploaded: ago(h: 24 * 17 + 1),
      status: PaymentStatus.valid,
    );
    payout(done2, PayoutStatus.paid, paidAt: ago(h: 24 * 10));
    // Ulasan contoh (nama tampil + balasan mitra) supaya daftar ulasan tak kosong.
    b.ratings[done2.id] = Rating(
      id: Ids.of('rating', 1),
      bookingId: done2.id,
      value: 5,
      labels: const ['Ruang nyaman', 'Pelayanan ramah'],
      comment: 'Tempatnya nyaman, cocok untuk workshop panitia.',
      reply: 'Terima kasih, ditunggu booking berikutnya!',
      repliedAt: ago(h: 24 * 9),
      createdAt: ago(h: 24 * 11),
    );

    // 8. Dibatalkan penyewa ≥H-1 — refund diproses
    final c1 = booking(
      kingKong,
      kingKong.rooms[2],
      0,
      starts: at(6, 11),
      hours: 2,
      guests: 8,
      status: BookingStatus.cancelled,
      created: ago(h: 40),
      accepted: ago(h: 39),
      paidAt: ago(h: 30),
      unique: 87,
      cancelledBy: CancelledBy.renter,
      cancelledAt: ago(h: 5),
      event: 'Rapat panitia',
    );
    payment(c1, uploaded: ago(h: 31), status: PaymentStatus.valid);
    payout(c1, PayoutStatus.cancelled);
    final c1id = Ids.of('cancellation', 1);
    b.cancellations[c1id] = Cancellation(
      id: c1id,
      bookingId: c1.id,
      cancelledBy: CancelledBy.renter,
      refundAmount: c1.totalAmount - BookingPolicy.serviceFee,
      requestedAt: ago(h: 5),
      reason: 'Acara dibatalkan',
      refundBank: 'BCA',
      refundAccountNumber: '8830012345',
      refundAccountName: 'Alden Pratama',
    );

    // 9. Dibatalkan — refund selesai
    final c2 = booking(
      kaca,
      kaca.rooms[0],
      1,
      starts: at(1, 16),
      hours: 2,
      guests: 6,
      status: BookingStatus.cancelled,
      created: ago(h: 24 * 5),
      accepted: ago(h: 24 * 5 - 1),
      paidAt: ago(h: 24 * 4),
      unique: 254,
      cancelledBy: CancelledBy.renter,
      cancelledAt: ago(h: 24 * 3),
    );
    payment(
      c2,
      uploaded: ago(h: 24 * 4 + 1),
      status: PaymentStatus.valid,
      name: 'Nadia Putri',
      bank: 'Jago',
    );
    payout(c2, PayoutStatus.cancelled);
    final c2id = Ids.of('cancellation', 2);
    b.cancellations[c2id] = Cancellation(
      id: c2id,
      bookingId: c2.id,
      cancelledBy: CancelledBy.renter,
      refundAmount: c2.totalAmount - BookingPolicy.serviceFee,
      requestedAt: ago(h: 24 * 3),
      refundBank: 'Jago',
      refundAccountNumber: '100200300400',
      refundAccountName: 'Nadia Putri',
      status: RefundStatus.done,
      sentFromBank: 'BCA',
      sentFromAccountName: 'PT Rapatin Digital',
      transferReference: 'TRF-RFD-0091',
      adminId: adminId,
      completedAt: ago(h: 24 * 2 + 12),
    );

    // 10. Ditolak mitra
    booking(
      kaca,
      kaca.rooms[0],
      2,
      starts: at(2, 9),
      hours: 2,
      guests: 10,
      status: BookingStatus.rejected,
      created: ago(h: 20),
      reject: RejectReason.full,
      event: 'Latihan presentasi',
    );

    // 11. Kedaluwarsa (tidak bayar)
    booking(
      kingKong,
      kingKong.rooms[0],
      3,
      starts: at(2, 10),
      hours: 2,
      guests: 12,
      status: BookingStatus.expired,
      created: ago(h: 26),
      accepted: ago(h: 25),
      unique: 301,
      event: 'Rapat angkatan',
    );

    // 12. Tidak datang (no-show) 2 hari lalu — payout siap
    final ns = booking(
      sinar,
      sinar.rooms[0],
      2,
      starts: at(-2, 14),
      hours: 2,
      guests: 25,
      status: BookingStatus.noShow,
      created: ago(h: 24 * 6),
      accepted: ago(h: 24 * 6 - 1),
      paidAt: ago(h: 24 * 5),
      unique: 77,
      event: 'Gathering',
    );
    payment(
      ns,
      uploaded: ago(h: 24 * 5 + 1),
      status: PaymentStatus.valid,
      name: 'Raka Mahendra',
    );
    payout(ns, PayoutStatus.ready);

    // 13. Selesai kemarin + laporan masalah penyewa terbuka (dana ditahan)
    final dsp = booking(
      kingKong,
      kingKong.rooms[1],
      3,
      starts: at(-1, 10),
      hours: 2,
      guests: 30,
      status: BookingStatus.completed,
      created: ago(h: 24 * 4),
      accepted: ago(h: 24 * 4 - 1),
      paidAt: ago(h: 24 * 3),
      checkedIn: at(-1, 10),
      unique: 466,
      event: 'Seminar kecil',
    );
    payment(
      dsp,
      uploaded: ago(h: 24 * 3 + 1),
      status: PaymentStatus.valid,
      name: 'Salsa Amelia',
    );
    payout(dsp, PayoutStatus.held, disputeHold: true);
    b.ratings[dsp.id] = Rating(
      id: Ids.of('rating', 2),
      bookingId: dsp.id,
      value: 4,
      labels: const ['Proyektor siap'],
      comment: 'Fasilitas lengkap, hanya agak ramai di luar.',
      anonymous: true,
      createdAt: ago(h: 12),
    );
    final did = Ids.of('dispute', 1);
    b.disputes[did] = Dispute(
      id: did,
      bookingId: dsp.id,
      reporterId: renterIds[3],
      reporterRole: UserRole.renter,
      description:
          'Proyektor mati sejak awal acara dan AC bocor di sudut ruangan.',
      evidencePaths: ['dispute-evidence/${renterIds[3]}/$did-1.jpg'],
      openedAt: at(-1, 12, 30),
    );

    // 14. Lunas, acara hari ini sebentar lagi — demo check-in
    // Sebelum pukul 18: acara hari ini 20.00. Malam hari: 45 menit lagi
    // (dibulatkan ke 30 menit) agar demo check-in selalu relevan.
    final soonBase = now.add(const Duration(minutes: 45));
    final soon = now.hour < 18
        ? at(0, 20)
        : DateTime(
            soonBase.year,
            soonBase.month,
            soonBase.day,
            soonBase.hour,
            soonBase.minute < 30 ? 0 : 30,
          );
    final today = booking(
      rotan,
      rotan.rooms[0],
      1,
      starts: soon,
      hours: 2,
      guests: 10,
      status: BookingStatus.paid,
      created: ago(h: 24 * 3),
      accepted: ago(h: 24 * 3 - 1),
      paidAt: ago(h: 24 * 2),
      unique: 912,
      event: 'Rapat hari ini',
    );
    payment(
      today,
      uploaded: ago(h: 24 * 2 + 1),
      status: PaymentStatus.valid,
      name: 'Nadia Putri',
      bank: 'Jago',
    );
    payout(today, PayoutStatus.held);

    // 15. Mitra batal sepihak — refund 100% menunggu rekening penyewa
    final pc = booking(
      sinar,
      sinar.rooms[0],
      0,
      starts: at(7, 13),
      hours: 2,
      guests: 18,
      status: BookingStatus.cancelled,
      created: ago(h: 24 * 3),
      accepted: ago(h: 24 * 3 - 1),
      paidAt: ago(h: 24 * 2),
      unique: 190,
      cancelledBy: CancelledBy.partner,
      cancelledAt: ago(h: 3),
      cancelReason: 'Renovasi mendadak',
    );
    payment(
      pc,
      uploaded: ago(h: 24 * 2 + 1),
      status: PaymentStatus.valid,
    );
    payout(pc, PayoutStatus.cancelled);
    final pcid = Ids.of('cancellation', 3);
    b.cancellations[pcid] = Cancellation(
      id: pcid,
      bookingId: pc.id,
      cancelledBy: CancelledBy.partner,
      refundAmount: pc.totalAmount,
      requestedAt: ago(h: 3),
      reason: 'Renovasi mendadak',
    );
    b.penalties[Ids.of('penalty', 1)] = PartnerPenalty(
      id: Ids.of('penalty', 1),
      partnerId: partnerIds[3],
      bookingId: pc.id,
      reason: PenaltyReason.partnerCancel,
      createdAt: ago(h: 3),
    );

    // 16. Lunas + permintaan ubah jadwal menunggu mitra
    final rs = booking(
      kaca,
      kaca.rooms[0],
      2,
      starts: at(5, 13),
      hours: 2,
      guests: 8,
      status: BookingStatus.paid,
      created: ago(h: 24 * 2),
      accepted: ago(h: 24 * 2 - 1),
      paidAt: ago(h: 20),
      unique: 355,
      event: 'Rapat kurikulum',
    );
    payment(
      rs,
      uploaded: ago(h: 21),
      status: PaymentStatus.valid,
      name: 'Raka Mahendra',
      bank: 'Mandiri',
    );
    payout(rs, PayoutStatus.held);
    final rid = Ids.of('reschedule', 1);
    b.reschedules[rid] = RescheduleRequest(
      id: rid,
      bookingId: rs.id,
      oldStartsAt: rs.startsAt,
      oldEndsAt: rs.endsAt,
      newStartsAt: at(5, 15),
      newEndsAt: at(5, 17),
      requestedAt: ago(m: 15),
      responseDeadline: BookingRules.responseDeadline(ago(m: 15), kaca.hours),
    );

    // 17. Dibayar sebagian: admin menetapkan 40% masuk; QRIS sisa belum terbit
    final ps0 = booking(
      kingKong,
      kingKong.rooms[0],
      3,
      starts: at(8, 10),
      hours: 2,
      guests: 14,
      status: BookingStatus.partiallyPaid,
      created: ago(h: 6),
      accepted: ago(h: 5),
      unique: 417,
      event: 'Workshop desain',
      paymentDeadline: ago(h: -20),
    );
    final masuk = (ps0.totalAmount * 4 ~/ 10) ~/ 1000 * 1000;
    b.bookings[ps0.id] = ps0.copyWith(paidAmount: masuk);
    payment(
      ps0,
      uploaded: ago(h: 4),
      status: PaymentStatus.valid,
      amount: masuk,
      bank: 'BNI',
    );

    // ----- Sengketa yang sudah diputuskan: contoh tiap jalur keputusan -----
    // Memakai booking selesai tersendiri supaya setiap baris punya induk: pelapor,
    // terlapor, bukti, tanggapan, keputusan, lalu baris turunan (peringatan,
    // penalti, refund) persis seperti yang dibuat RPC resolve_dispute.
    String bukti(String owner, String did, int i) {
      final path = 'dispute-evidence/$owner/$did-$i.jpg';
      photoStore.putAt(
        path,
        Uint8List.fromList(List.generate(64, (k) => (k * 5 + i) & 0xff)),
      );
      return path;
    }

    // 18. Mitra melaporkan tamu (merokok di area dilarang); penyewa menanggapi;
    //     admin memutuskan PERINGATAN tanpa ganti rugi.
    final wr = booking(
      rotan,
      rotan.rooms[0],
      1,
      starts: at(-5, 10),
      hours: 2,
      guests: 14,
      status: BookingStatus.completed,
      created: ago(h: 24 * 11),
      accepted: ago(h: 24 * 11 - 1),
      paidAt: ago(h: 24 * 10),
      checkedIn: at(-5, 10),
      unique: 281,
      event: 'Rapat pengurus',
    );
    payment(
      wr,
      uploaded: ago(h: 24 * 10 + 1),
      status: PaymentStatus.valid,
    );
    payout(wr, PayoutStatus.ready);
    final wid = Ids.of('dispute', 2);
    b.disputes[wid] = Dispute(
      id: wid,
      bookingId: wr.id,
      reporterId: partnerIds[1],
      reporterRole: UserRole.partner,
      description: 'Beberapa tamu merokok di dalam ruangan padahal area ini bebas rokok.',
      evidencePaths: [bukti(partnerIds[1], wid, 1)],
      status: DisputeStatus.resolved,
      renterResponse:
          'Sudah kami tegur saat itu dan rokoknya langsung dimatikan.',
      renterEvidencePaths: [bukti(renterIds[1], wid, 2)],
      renterRespondedAt: at(-5, 15),
      outcome: DisputeOutcome.warning,
      adminNote: 'Pelanggaran aturan tempat terbukti; peringatan pertama.',
      adminId: adminId,
      openedAt: at(-5, 13),
      resolvedAt: at(-4, 9),
    );
    b.renterWarnings[Ids.of('warning', 1)] = RenterWarning(
      id: Ids.of('warning', 1),
      renterId: renterIds[1],
      bookingId: wr.id,
      disputeId: wid,
      reason: RenterWarningReason.reportWarning,
      createdAt: at(-4, 9),
    );

    // 19. Mitra melaporkan kerusakan; penyewa tidak menanggapi dalam 24 jam;
    //     admin memutuskan GANTI RUGI yang masih menunggu dibayar penyewa.
    final gr = booking(
      kaca,
      kaca.rooms[0],
      2,
      starts: at(-4, 13),
      hours: 2,
      guests: 12,
      status: BookingStatus.completed,
      created: ago(h: 24 * 9),
      accepted: ago(h: 24 * 9 - 1),
      paidAt: ago(h: 24 * 8),
      checkedIn: at(-4, 13),
      unique: 354,
      event: 'Latihan teater',
    );
    payment(
      gr,
      uploaded: ago(h: 24 * 8 + 1),
      status: PaymentStatus.valid,
    );
    payout(gr, PayoutStatus.ready);
    final gid = Ids.of('dispute', 3);
    b.disputes[gid] = Dispute(
      id: gid,
      bookingId: gr.id,
      reporterId: partnerIds[2],
      reporterRole: UserRole.partner,
      description: 'Lima gelas dan dua piring pecah, satu kursi rotan patah.',
      evidencePaths: [bukti(partnerIds[2], gid, 1)],
      status: DisputeStatus.resolved,
      damagesRequested: 250000,
      damagesAmount: 150000,
      damagesDueAt: ago(h: -40),
      outcome: DisputeOutcome.damages,
      adminNote:
          'Kerusakan terbukti dari foto; nilai disesuaikan harga barang.',
      adminId: adminId,
      openedAt: at(-4, 16),
      resolvedAt: ago(h: 8),
    );
    b.renterWarnings[Ids.of('warning', 2)] = RenterWarning(
      id: Ids.of('warning', 2),
      renterId: renterIds[2],
      bookingId: gr.id,
      disputeId: gid,
      reason: RenterWarningReason.damagesOrdered,
      createdAt: ago(h: 8),
    );

    // 20. Penyewa melaporkan ruangan tak sesuai; mitra menanggapi; laporan
    //     dinyatakan BENAR sebagian: refund sebagian, penalti untuk mitra.
    final up = booking(
      sinar,
      sinar.rooms[0],
      0,
      starts: at(-5, 15),
      hours: 2,
      guests: 20,
      status: BookingStatus.completed,
      created: ago(h: 24 * 12),
      accepted: ago(h: 24 * 12 - 1),
      paidAt: ago(h: 24 * 11),
      checkedIn: at(-5, 15),
      unique: 612,
      event: 'Diskusi publik',
    );
    payment(
      up,
      uploaded: ago(h: 24 * 11 + 1),
      status: PaymentStatus.valid,
    );
    const refundSebagian = 50000;
    payout(up, PayoutStatus.ready, net: up.price.net - refundSebagian);
    final uid = Ids.of('dispute', 4);
    b.disputes[uid] = Dispute(
      id: uid,
      bookingId: up.id,
      reporterId: renterIds[0],
      reporterRole: UserRole.renter,
      description: 'Ruangan yang dipakai lebih kecil dari yang ada di foto dan AC tidak dingin.',
      evidencePaths: [bukti(renterIds[0], uid, 1)],
      status: DisputeStatus.resolved,
      partnerResponse: 'Ruangan sama, AC sedang dalam perbaikan saat itu.',
      partnerEvidencePaths: [bukti(partnerIds[3], uid, 2)],
      partnerRespondedAt: at(-4, 9),
      outcome: DisputeOutcome.partialRefund,
      partialRefundAmount: refundSebagian,
      adminNote: 'AC rusak terbukti; refund sebagian dari bagian mitra.',
      adminId: adminId,
      openedAt: at(-5, 18),
      resolvedAt: at(-4, 14),
    );
    final upc = Ids.of('cancellation', 4);
    b.cancellations[upc] = Cancellation(
      id: upc,
      bookingId: up.id,
      cancelledBy: CancelledBy.admin,
      refundAmount: refundSebagian,
      requestedAt: at(-4, 14),
      reason: 'Keputusan sengketa',
    );
    b.penalties[Ids.of('penalty', 2)] = PartnerPenalty(
      id: Ids.of('penalty', 2),
      partnerId: partnerIds[3],
      bookingId: up.id,
      reason: PenaltyReason.disputeUpheld,
      createdAt: at(-4, 14),
    );

    // Bantuan (tidak ada di seed.sql: chat bantuan menyusul di fase Supabase)
    void thread(
      int n,
      UserRole role,
      String name,
      String subject,
      bool needsReply,
      List<(bool, String, int)> msgs,
    ) {
      final id = Ids.of('thread', n);
      b.supportThreads[id] = SupportThread(
        id: id,
        userId: b.profiles.values.firstWhere((p) => p.name == name).id,
        userName: name,
        role: role,
        subject: subject,
        needsReply: needsReply,
        messages: [
          for (var i = 0; i < msgs.length; i++)
            SupportMessage(
              id: Ids.of('message', n * 10 + i),
              fromAdmin: msgs[i].$1,
              body: msgs[i].$2,
              createdAt: now.subtract(Duration(minutes: msgs[i].$3)),
              read: msgs[i].$1,
            ),
        ],
      );
    }

    thread(
      1,
      UserRole.renter,
      'Raka Mahendra',
      'Bukti bayar RPT-0431 belum diverifikasi',
      true,
      [
        (
          false,
          'Halo admin, bukti bayar RPT-0431 sudah saya kirim tadi, kapan diverifikasi?',
          25,
        ),
      ],
    );
    thread(
      2,
      UserRole.partner,
      'Mamed Santoso',
      'Dana RPT-0433 belum masuk',
      true,
      [
        (false, 'Dana booking RPT-0433 belum masuk ke rekening saya.', 90),
        (true, 'Baik, kami cek dulu ya. Mohon tunggu.', 80),
        (false, 'Terima kasih, saya tunggu kabarnya.', 70),
      ],
    );
    thread(3, UserRole.renter, 'Nadia Putri', 'Cara mengubah jadwal', false, [
      (false, 'Bagaimana cara ubah jadwal booking?', 600),
      (
        true,
        'Buka detail booking lalu pilih Ubah jadwal (maks 1x sebelum H-1).',
        590,
      ),
    ]);

    // Notifikasi awal (selebihnya dibuat oleh aksi & cron)
    void note(
      String to,
      NotificationType t,
      String title,
      String body,
      Booking? bk,
      Duration since,
    ) {
      final id = Ids.of('notification', b.notifications.length + 1);
      b.notifications[id] = AppNotification(
        id: id,
        recipientId: to,
        type: t,
        title: title,
        body: body,
        bookingId: bk?.id,
        createdAt: now.subtract(since),
      );
    }

    note(
      renterIds[0],
      NotificationType.bookingPaid,
      'Booking RPT-0427 lunas',
      'Tunjukkan kode booking ke kasir. Kontak kafe kini terbuka.',
      main,
      const Duration(hours: 6),
    );
    note(
      partnerIds[0],
      NotificationType.bookingPaid,
      'Booking RPT-0427 lunas',
      'Rapat Koordinasi Dies Natalis · siapkan ruangan.',
      main,
      const Duration(hours: 6),
    );
    note(
      partnerIds[0],
      NotificationType.disputeOpened,
      'Laporan masalah ${dsp.code}',
      'Tanggapi dalam 24 jam. Dana ditahan sampai admin memutuskan.',
      dsp,
      const Duration(hours: 10),
    );
    note(
      partnerIds[1],
      NotificationType.bookingRequested,
      'Booking baru',
      'Rapat HIMA · 12 orang.',
      null,
      const Duration(minutes: 8),
    );
    note(
      partnerIds[2],
      NotificationType.rescheduleRequested,
      'Permintaan ubah jadwal ${rs.code}',
      'Setujui atau tolak sebelum batas respons.',
      rs,
      const Duration(minutes: 15),
    );
    note(
      partnerIds[3],
      NotificationType.partnerPenalty,
      'Penalti tercatat',
      'Kamu membatalkan booking yang sudah lunas.',
      pc,
      const Duration(hours: 3),
    );
    note(
      renterIds[0],
      NotificationType.bookingCancelledByPartner,
      'Booking ${pc.code} dibatalkan',
      'Kamu menerima refund 100%. Isi rekening tujuan refund di detail booking.',
      pc,
      const Duration(hours: 3),
    );
    note(
      renterIds[1],
      NotificationType.renterWarning,
      'Peringatan untuk akunmu',
      'Laporan mitra untuk ${wr.code} dinyatakan benar oleh admin.',
      wr,
      const Duration(days: 4, hours: 1),
    );
    note(
      renterIds[2],
      NotificationType.damageClaim,
      'Ganti rugi ${gr.code}',
      'Bayar Rp150.000 lewat QRIS di detail booking dalam 3 hari.',
      gr,
      const Duration(hours: 8),
    );
    note(
      partnerIds[3],
      NotificationType.partnerPenalty,
      'Penalti tercatat',
      'Laporan penyewa dinyatakan benar oleh admin.',
      up,
      const Duration(days: 3, hours: 20),
    );
    note(
      renterIds[0],
      NotificationType.refundAccountNeeded,
      'Isi rekening refund ${up.code}',
      'Refund Rp50.000 disetujui. Isi rekening tujuan di detail booking agar admin bisa mentransfer.',
      up,
      const Duration(days: 3, hours: 20),
    );
    // Rating tempat dihitung dari ulasan di atas, bukan angka bawaan.
    b.recomputeAllRatings();
    b.backfillQrisVersions();
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/validators.dart';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/bagikan.dart';
import '../../core/di/service_locator.dart';
import '../../core/evidence_picker.dart';
import '../../widgets/kartu_laporan.dart';
import '../../data/repositories/repositories.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/policy/booking_rules.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../widgets/cards.dart';
import '../shared/ulasan.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import '../../widgets/slip.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/toast.dart';
import '../../widgets/status_style.dart';
import '../penyewa/payment_screens.dart';
import 'partner_data.dart';

/// Terima booking + snackbar konfirmasi.
Future<bool> terimaBooking(BuildContext context, BookingView v) => runAction(
  context,
  () => deps.bookings.respond(v.booking.id, accept: true),
  done: '${v.organizationName} diterima. Menunggu pembayaran.',
);

/// M06 · Sheet alasan tolak (3 alasan baku), lalu kirim.
Future<bool> tolakBooking(BuildContext context, BookingView v) async {
  final alasan = await showModalBottomSheet<RejectReason>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _TolakSheet(),
  );
  if (alasan == null || !context.mounted) return false;
  return runAction(
    context,
    () => deps.bookings.respond(v.booking.id, accept: false, reason: alasan),
    done: 'Booking ${v.code} ditolak · ${alasan.label}',
  );
}

class _TolakSheet extends StatefulWidget {
  const _TolakSheet();

  @override
  State<_TolakSheet> createState() => _TolakSheetState();
}

class _TolakSheetState extends State<_TolakSheet> {
  static const _opsi = {
    RejectReason.full: 'Jadwal sudah penuh / terpakai tamu langsung',
    RejectReason.closed: 'Tempat tutup di jam itu',
    RejectReason.event: 'Ada acara lain di tempat',
  };
  RejectReason? _pilih;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.x20,
        0,
        Gap.x20,
        Gap.x20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tolak booking?', style: AppText.h2),
              CircleIconButton(
                icon: LucideIcons300.x,
                size: 38,
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Alasan dikirim ke panitia agar mereka bisa cari jam atau tempat lain.',
            style: AppText.body.muted,
          ),
          const SizedBox(height: Gap.x12),
          RadioGroup<RejectReason>(
            groupValue: _pilih,
            onChanged: (v) => setState(() => _pilih = v),
            child: Column(
              children: [
                for (final e in _opsi.entries)
                  RadioListTile<RejectReason>(
                    value: e.key,
                    contentPadding: EdgeInsets.zero,
                    title: Text(e.value, style: AppText.body),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: Gap.x8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  onPressed: _pilih == null
                      ? null
                      : () => Navigator.pop(context, _pilih),
                  child: const Text('Tolak booking'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// M04 · Booking masuk (tab).
class BookingMasukTab extends StatefulWidget {
  const BookingMasukTab({super.key});

  @override
  State<BookingMasukTab> createState() => _BookingMasukTabState();
}

class _BookingMasukTabState extends State<BookingMasukTab> {
  int _filter = 0;
  static const _filters = <(String, Set<BookingStatus>)>[
    ('Perlu konfirmasi', {BookingStatus.pendingConfirmation}),
    (
      'Menunggu bayar',
      {
        BookingStatus.awaitingPayment,
        BookingStatus.awaitingVerification,
        BookingStatus.partiallyPaid,
      },
    ),
    ('Lunas', {BookingStatus.paid}),
    (
      'Selesai',
      {
        BookingStatus.completed,
        BookingStatus.noShow,
        BookingStatus.rejected,
        BookingStatus.cancelled,
        BookingStatus.expired,
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: partnerData,
        builder: (context, _) {
          final all = partnerData.bookings;
          final list = all
              .where((b) => _filters[_filter].$2.contains(b.status))
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(0, Gap.x16, 0, Gap.x24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
                child: Text('Booking masuk', style: AppText.h1),
              ),
              const SizedBox(height: Gap.x16),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    Gap.x16,
                    0,
                    Gap.x16,
                    Gap.x8,
                  ),
                  children: [
                    for (var i = 0; i < _filters.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: Gap.x8),
                        child: PillChip(
                          label:
                              '${_filters[i].$1} · ${all.where((b) => _filters[i].$2.contains(b.status)).length}',
                          selected: _filter == i,
                          onTap: () => setState(() => _filter = i),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Gap.x12),
              if (list.isEmpty)
                const EmptyState(
                  icon: LucideIcons300.inbox,
                  title: 'Tidak ada booking di sini',
                  message: 'Booking baru dari panitia akan muncul dan kamu dapat notifikasi.',
                ),
              for (final b in list)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.x16,
                    0,
                    Gap.x16,
                    Gap.x12,
                  ),
                  child: BookingMasukCard(
                    booking: b,
                    onTap: () => navPush(
                      context,
                      Routes.mitraDetailBooking,
                      arguments: b.booking.id,
                    ),
                    onTolak: b.status == BookingStatus.pendingConfirmation
                        ? () => tolakBooking(context, b)
                        : null,
                    onTerima: b.status == BookingStatus.pendingConfirmation
                        ? () => terimaBooking(context, b)
                        : null,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// M05 & M07 · Detail booking untuk mitra.
class MitraDetailBookingScreen extends StatelessWidget {
  const MitraDetailBookingScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  Widget build(BuildContext context) {
    return Live<BookingView>(
      load: () => deps.bookings.byId(bookingId),
      changes: [deps.bookings.changes],
      builder: (context, v, reload) => _MitraDetail(view: v, reload: reload),
    );
  }
}

class _MitraDetail extends StatelessWidget {
  const _MitraDetail({required this.view, required this.reload});
  final BookingView view;
  final Future<void> Function() reload;

  Booking get b => view.booking;

  Dispute? get _renterDispute {
    for (final d in view.disputes) {
      if (d.reporterRole == UserRole.renter) return d;
    }
    return null;
  }

  Dispute? get _myDispute {
    for (final d in view.disputes) {
      if (d.reporterRole == UserRole.partner) return d;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final now = appNow();
    final perlu = view.status == BookingStatus.pendingConfirmation;
    final lunas = view.status == BookingStatus.paid;
    final price = b.price;
    final showDev = deps.config.demoMode && deps.backend != null;
    final reschedule = view.reschedule;
    final disputeOpen = BookingRules.isDisputeWindowOpen(
      now,
      b.startsAt,
      b.endsAt,
    );
    return Scaffold(
      appBar: const TopBar(title: 'Detail booking'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          KodeHeader(kode: view.code, status: StatusStyle.ofPartner(view)),
          const SizedBox(height: Gap.x16),
          if (perlu) ...[
            InfoBanner(
              tone: BannerTone.warning,
              title: 'Balas sebelum ${tanggalJam(b.responseDeadline)}',
              message:
                  'Batas ${BookingPolicy.partnerResponseBusinessMinutes} menit jam buka. Kalau diam, booking kedaluwarsa dan panitia mencari tempat lain.',
              trailing: Countdown(
                start: sisaWaktu(b.responseDeadline),
                style: AppText.monoCode.copyWith(fontSize: 15),
              ),
            ),
            const SizedBox(height: Gap.x16),
          ],
          if (lunas) ...[
            SlipReservasi(booking: view, cap: SlipCap.lunas, compact: true),
            const SizedBox(height: Gap.x16),
          ] else
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(view.organizationName, style: AppText.h2),
                  Text(
                    b.eventName,
                    style: AppText.caption.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: Gap.x12),
                  const Divider(),
                  const SizedBox(height: Gap.x8),
                  _Baris(
                    LucideIcons300.armchair,
                    'Ruang',
                    '${view.room.name} · ${view.room.capacityLabel}',
                  ),
                  _Baris(
                    LucideIcons300.users,
                    'Jumlah',
                    '${b.guestCount} orang',
                  ),
                  _Baris(
                    LucideIcons300.calendar,
                    'Tanggal',
                    tanggalPendek(b.startsAt),
                  ),
                  _Baris(
                    LucideIcons300.clock,
                    'Jam',
                    '${jamRentang(b.startsAt, b.endsAt)} (${_durasi(b)})',
                  ),
                  _Baris(LucideIcons300.user, 'PIC', view.renterName),
                ],
              ),
            ),
          if (b.notes != null && b.notes!.isNotEmpty) ...[
            const SizedBox(height: Gap.x12),
            AppCard(
              color: AppColors.surfaceMuted,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons300.messageCircle,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: Gap.x12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan panitia',
                          style: AppText.label.tint(AppColors.textMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(b.notes!, style: AppText.body),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: Gap.x16),
          Container(
            padding: const EdgeInsets.all(Gap.x16),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: Radii.lgAll,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('PENERIMAAN MITRA', style: AppText.monoLabel),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.x8),
                PriceRow(
                  'Sewa ruang · ${_durasi(b)}',
                  b.roomFee == 0 ? 'Gratis' : rupiah(b.roomFee),
                ),
                PriceRow(
                  'Min. order · ${b.guestCount} orang',
                  rupiah(b.minOrderTotal),
                ),
                if (b.discount > 0)
                  PriceRow(
                    'Diskon jam sepi',
                    '−${rupiah(b.discount)}',
                    discount: true,
                  ),
                PriceRow('Pendapatan kotor', rupiah(price.gross)),
                PriceRow(
                  'Fee Rapatin (flat)',
                  '−${rupiah(price.partnerFee)}',
                  deduction: true,
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Divider(color: AppColors.paperLine),
                ),
                PriceRow('Kamu terima', rupiah(price.net), total: true),
              ],
            ),
          ),
          if (lunas) ...[
            const SizedBox(height: Gap.x16),
            InfoBanner(
              tone: BannerTone.success,
              icon: LucideIcons300.wallet,
              title: 'Dana cair setelah acara',
              message: BookingPolicy.copy.payoutPolicy,
            ),
            const SizedBox(height: Gap.x12),
            _lunasAksi(context, now, disputeOpen),
          ],
          // Hanya sebelum penyewa mengirim bukti: setelah itu uangnya mungkin
          // sudah ditransfer dan harus diputuskan admin.
          if (view.status == BookingStatus.awaitingPayment) ...[
            const SizedBox(height: Gap.x16),
            OutlinedButton.icon(
              onPressed: () => _cancel(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
              ),
              icon: const Icon(LucideIcons300.calendarX, size: 18),
              label: const Text('Batalkan booking'),
            ),
          ],
          if (view.status == BookingStatus.completed ||
              view.status == BookingStatus.noShow) ...[
            const SizedBox(height: Gap.x16),
            if (disputeOpen && _myDispute == null) _reportGuestButton(context),
            if (view.rating case final r?) ...[
              const SizedBox(height: Gap.x16),
              Text('Ulasan penyewa', style: AppText.h3),
              const SizedBox(height: Gap.x8),
              if (r.hiddenAt != null)
                const InfoBanner(
                  tone: BannerTone.warning,
                  message:
                      'Ulasan ini disembunyikan admin dari halaman tempat.',
                ),
              KartuUlasan(
                ulasan: VenueReview(
                  bookingId: b.id,
                  value: r.value,
                  labels: r.labels,
                  comment: r.comment,
                  reviewerName: r.anonymous
                      ? maskNama(view.renterName)
                      : view.renterName,
                  anonymous: r.anonymous,
                  reply: r.reply,
                  repliedAt: r.repliedAt,
                  createdAt: r.createdAt,
                ),
                onBalas: r.hiddenAt != null
                    ? null
                    : () async {
                        final u = VenueReview(
                          bookingId: b.id,
                          value: r.value,
                          comment: r.comment,
                          reviewerName: r.anonymous
                              ? maskNama(view.renterName)
                              : view.renterName,
                          reply: r.reply,
                          createdAt: r.createdAt,
                        );
                        final teks = await showBalasUlasan(context, u);
                        if (teks == null || !context.mounted) return;
                        final ok = await runAction(
                          context,
                          () => deps.venues.replyReview(b.id, teks),
                          done: teks.isEmpty
                              ? 'Balasan dihapus.'
                              : 'Balasan terkirim.',
                        );
                        if (ok) await reload();
                      },
              ),
            ],
          ],
          if (reschedule != null &&
              reschedule.status == RescheduleStatus.pending) ...[
            const SizedBox(height: Gap.x16),
            InfoBanner(
              tone: BannerTone.warning,
              icon: LucideIcons300.calendarClock,
              title: 'Penyewa minta ubah jadwal',
              message:
                  '${tanggalJam(reschedule.oldStartsAt)} → ${tanggalJam(reschedule.newStartsAt)}. '
                  'Jawab sebelum ${tanggalJam(reschedule.responseDeadline)}; kalau diam, jadwal lama tetap.',
            ),
            const SizedBox(height: Gap.x8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => runAction(
                      context,
                      () => deps.bookings.respondReschedule(
                        reschedule.id,
                        approve: false,
                      ),
                      done: 'Permintaan ditolak. Jadwal lama tetap.',
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: Gap.x8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => runAction(
                      context,
                      () => deps.bookings.respondReschedule(
                        reschedule.id,
                        approve: true,
                      ),
                      done: 'Jadwal diubah.',
                    ),
                    child: const Text('Setujui'),
                  ),
                ),
              ],
            ),
          ],
          if (_renterDispute != null) ...[
            const SizedBox(height: Gap.x16),
            _DisputeSection(dispute: _renterDispute!, bookingCode: view.code),
          ],
          if (_myDispute != null) ...[
            const SizedBox(height: Gap.x16),
            InfoBanner(
              icon: LucideIcons300.triangleAlert,
              tone: _myDispute!.status == DisputeStatus.resolved
                  ? BannerTone.success
                  : BannerTone.warning,
              title: 'Laporanmu',
              message: _laporanMitra(_myDispute!),
            ),
            const SizedBox(height: Gap.x8),
            KartuLaporan(dispute: _myDispute!, viewer: UserRole.partner),
          ],
          if (showDev) ...[
            const SizedBox(height: Gap.x24),
            _MitraDev(booking: b, onChanged: reload),
          ],
        ],
      ),
      bottomNavigationBar: perlu
          ? BottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () async {
                        if (await tolakBooking(context, view) &&
                            context.mounted) {
                          navBack(
                            context,
                            fallback: Routes.mitra,
                            arguments: 1,
                          );
                        }
                      },
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: Gap.x12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () async {
                        if (await terimaBooking(context, view) &&
                            context.mounted) {
                          navBack(
                            context,
                            fallback: Routes.mitra,
                            arguments: 1,
                          );
                        }
                      },
                      child: const Text('Terima booking'),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  static String _durasi(Booking b) {
    final m = b.durationMinutes;
    final j = m ~/ 60;
    final r = m % 60;
    return r == 0 ? '$j jam' : '$j jam $r menit';
  }

  Widget _lunasAksi(BuildContext context, DateTime now, bool disputeOpen) {
    final opens = BookingRules.checkInOpensAt(b.startsAt);
    final canCheckIn = !now.isBefore(opens) && b.checkedInAt == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (b.checkedInAt != null)
          InfoBanner(
            tone: BannerTone.success,
            title: 'Sudah check-in',
            message: 'Tamu datang pukul ${jamMenit(b.checkedInAt!)}.',
          )
        else
          FilledButton.icon(
            onPressed: canCheckIn
                ? () => runAction(
                    context,
                    () => deps.bookings.checkIn(view.code),
                    done: 'Check-in ${view.code} dicatat.',
                  )
                : null,
            icon: const Icon(LucideIcons300.logIn, size: 18),
            label: Text(
              canCheckIn
                  ? 'Check-in tamu'
                  : 'Check-in dibuka ${tanggalJam(opens)}',
            ),
          ),
        const SizedBox(height: Gap.x8),
        OutlinedButton.icon(
          onPressed: () => bagikanTeks(
            context,
            teksBooking(view),
            subjek: 'Slip reservasi ${view.code}',
          ),
          icon: const Icon(LucideIcons300.share2, size: 18),
          label: const Text('Bagikan slip'),
        ),
        const SizedBox(height: Gap.x8),
        OutlinedButton.icon(
          onPressed: () => _cancel(context),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
          icon: const Icon(LucideIcons300.calendarX, size: 18),
          label: const Text('Batalkan sepihak'),
        ),
        if (disputeOpen && _myDispute == null) ...[
          const SizedBox(height: Gap.x8),
          _reportGuestButton(context),
        ],
      ],
    );
  }

  Widget _reportGuestButton(BuildContext context) => OutlinedButton.icon(
    onPressed: () async {
      final r = await showDialog<({String text, List<EvidenceFile> files})>(
        context: context,
        builder: (_) => const _EvidenceDialog(
          title: 'Laporkan masalah penyewa',
          hint: 'Mis. kerusakan, tamu melebihi kapasitas (min. 10 karakter)',
          action: 'Kirim laporan',
          note: 'Penyewa diberi tahu dan boleh menanggapi satu kali dalam 24 jam. Admin memutuskan: dicatat, peringatan, atau ganti rugi. Tidak ada dana booking yang ditahan.',
          minPhotos: BookingPolicy.disputeMinPhotos,
        ),
      );
      if (r == null || !context.mounted) return;
      // null = dialog ditutup (batal kirim); 0 = kirim tanpa ganti rugi.
      final minta = await showDialog<int>(
        context: context,
        builder: (_) => const GantiRugiDialog(),
      );
      if (minta == null || !context.mounted) return;
      await runAction(
        context,
        () => deps.bookings.openDispute(
          b.id,
          r.text,
          r.files,
          damages: minta == 0 ? null : minta,
        ),
        done: 'Laporan terkirim. Penyewa diberi tahu dan boleh menanggapi.',
      );
    },
    icon: const Icon(LucideIcons300.triangleAlert, size: 18),
    label: const Text('Laporkan masalah penyewa'),
  );

  Future<void> _cancel(BuildContext context) async {
    final sudahLunas = view.status == BookingStatus.paid;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: 'Batalkan booking ${view.code}?',
        hint: 'Alasan pembatalan (wajib)',
        action: 'Ya, batalkan',
        danger: true,
        note: sudahLunas
            ? 'Penyewa menerima refund 100% (${rupiah(b.totalAmount)}). Kamu mendapat penalti dan dana booking ini tidak dicairkan. ${BookingPolicy.copy.partnerCancelPolicy}'
            : 'Booking ini belum lunas, jadi tidak ada refund dan tidak ada penalti. Slot dibuka kembali dan penyewa diberi tahu.',
      ),
    );
    if (reason == null || !context.mounted) return;
    await runAction(
      context,
      () => deps.bookings.cancelAsPartner(b.id, reason),
      done: sudahLunas
          ? 'Booking dibatalkan. Penalti tercatat.'
          : 'Booking dibatalkan.',
    );
  }
}

String _laporanMitra(Dispute d) {
  if (d.status != DisputeStatus.resolved) {
    return 'Laporan terkirim. Penyewa menanggapi sebelum ${tanggalJam(d.partnerDeadline)}; '
        'admin memutuskan setelahnya (final).';
  }
  final ganti = !d.hasDamages
      ? ''
      : d.damagesWaivedAt != null
      ? ' Ganti rugi dibebaskan admin.'
      : d.damagesForwardedAt != null
      ? ' Ganti rugi ${rupiah(d.damagesAmount!)} sudah ditransfer ke rekeningmu.'
      : d.damagesRemaining <= 0
      ? ' Ganti rugi lunas; admin segera meneruskan.'
      : ' Penyewa membayar ganti rugi ${rupiah(d.damagesAmount!)} sebelum ${tanggalJam(d.damagesDueAt!)}.';
  return 'Diputuskan admin (final): ${d.outcome?.label ?? '-'}.$ganti';
}

/// Dialog opsional: nominal ganti rugi yang diminta mitra (kosong = tanpa).
class GantiRugiDialog extends StatefulWidget {
  const GantiRugiDialog({super.key});

  @override
  State<GantiRugiDialog> createState() => GantiRugiDialogState();
}

class GantiRugiDialogState extends State<GantiRugiDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  int? get _nilai => angkaDariTeks(_c.text);
  bool get _sah =>
      _c.text.trim().isEmpty ||
      (_nilai != null && _nilai! > 0 && _nilai! <= BookingPolicy.maxDamages);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Minta ganti rugi?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Opsional, untuk kerusakan. Admin menetapkan nominal akhir (maks. sesuai permintaanmu). '
          'Penyewa membayar lewat Rapatin dan dana diteruskan tanpa fee.',
          style: AppText.body.muted,
        ),
        const SizedBox(height: Gap.x12),
        TextField(
          controller: _c,
          keyboardType: TextInputType.number,
          inputFormatters: const [RupiahInputFormatter()],
          decoration: InputDecoration(
            prefixText: 'Rp',
            labelText: 'Nominal (maks. ${rupiah(BookingPolicy.maxDamages)})',
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, 0),
        child: const Text('Tanpa ganti rugi'),
      ),
      FilledButton(
        onPressed: _sah && _c.text.trim().isNotEmpty
            ? () => Navigator.pop(context, _nilai)
            : null,
        child: const Text('Minta'),
      ),
    ],
  );
}

class _DisputeSection extends StatelessWidget {
  const _DisputeSection({required this.dispute, required this.bookingCode});
  final Dispute dispute;
  final String bookingCode;

  @override
  Widget build(BuildContext context) {
    final resolved = dispute.status == DisputeStatus.resolved;
    final responded = dispute.partnerResponse != null;
    final lewat = appNow().isAfter(dispute.partnerDeadline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(
          tone: resolved ? BannerTone.success : BannerTone.danger,
          icon: LucideIcons300.triangleAlert,
          title: resolved
              ? 'Sengketa diputuskan'
              : 'Penyewa melaporkan masalah',
          message: resolved
              ? '${dispute.outcome?.label ?? '-'}${dispute.adminNote != null ? '\n${dispute.adminNote}' : ''}'
              : 'Dana ditahan. ${responded ? 'Tanggapanmu sudah dikirim; admin memutuskan sebelum ${tanggalJam(dispute.adminDeadline)}.' : 'Tanggapi sebelum ${tanggalJam(dispute.partnerDeadline)}.'}',
        ),
        const SizedBox(height: Gap.x8),
        KartuLaporan(dispute: dispute, viewer: UserRole.partner),
        if (!resolved && !responded && !lewat) ...[
          const SizedBox(height: Gap.x8),
          FilledButton(
            onPressed: () async {
              final r =
                  await showDialog<({String text, List<EvidenceFile> files})>(
                    context: context,
                    builder: (_) => const _EvidenceDialog(
                      title: 'Tanggapi laporan',
                      hint: 'Jelaskan versimu (min. 10 karakter)',
                      action: 'Kirim tanggapan',
                      note: 'Tanggapan dan bukti dibaca admin sebelum memutuskan.',
                    ),
                  );
              if (r == null || !context.mounted) return;
              await runAction(
                context,
                () => deps.bookings.respondDispute(dispute.id, r.text, r.files),
                done: 'Tanggapan terkirim.',
              );
            },
            child: const Text('Tanggapi laporan'),
          ),
        ],
      ],
    );
  }
}

/// Dialog satu kolom teks (min. 10 karakter) dengan catatan.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.hint,
    required this.action,
    this.note,
    this.danger = false,
  });
  final String title;
  final String hint;
  final String action;
  final String? note;
  final bool danger;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(widget.title, style: AppText.h2),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.note != null) ...[
            Text(widget.note!, style: AppText.body.muted),
            const SizedBox(height: Gap.x12),
          ],
          TextField(
            controller: _c,
            maxLines: 3,
            decoration: InputDecoration(hintText: widget.hint),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: Validators.reasonOk(_c.text)
              ? () => Navigator.pop(context, _c.text.trim())
              : null,
          style: widget.danger
              ? TextButton.styleFrom(foregroundColor: AppColors.danger)
              : null,
          child: Text(widget.action),
        ),
      ],
    );
  }
}

/// Dialog teks (min. 10 karakter) + foto bukti opsional/wajib.
class _EvidenceDialog extends StatefulWidget {
  const _EvidenceDialog({
    required this.title,
    required this.hint,
    required this.action,
    this.note,
    this.minPhotos = 0,
  });
  final String title;
  final String hint;
  final String action;
  final String? note;
  final int minPhotos;

  @override
  State<_EvidenceDialog> createState() => _EvidenceDialogState();
}

class _EvidenceDialogState extends State<_EvidenceDialog> {
  final _c = TextEditingController();
  final _files = <EvidenceFile>[];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _tambah() async {
    if (_files.length >= BookingPolicy.disputeMaxPhotos) return;
    final f = await pickEvidence(context);
    if (f != null && mounted) setState(() => _files.add(f));
  }

  bool get _siap =>
      Validators.reasonOk(_c.text) && _files.length >= widget.minPhotos;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      title: Text(widget.title, style: AppText.h2),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.note != null) ...[
              Text(widget.note!, style: AppText.body.muted),
              const SizedBox(height: Gap.x12),
            ],
            TextField(
              controller: _c,
              maxLines: 3,
              decoration: InputDecoration(hintText: widget.hint),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x12),
            Text(
              'Foto bukti (${_files.length}/${BookingPolicy.disputeMaxPhotos})'
              '${widget.minPhotos > 0 ? ' · minimal ${widget.minPhotos}' : ''}',
              style: AppText.bodyMedium,
            ),
            const SizedBox(height: Gap.x8),
            Wrap(
              spacing: Gap.x8,
              runSpacing: Gap.x8,
              children: [
                for (final (i, f) in _files.indexed)
                  Chip(
                    label: Text(f.name, overflow: TextOverflow.ellipsis),
                    onDeleted: () => setState(() => _files.removeAt(i)),
                  ),
                if (_files.length < BookingPolicy.disputeMaxPhotos)
                  ActionChip(
                    avatar: const Icon(LucideIcons300.imagePlus, size: 16),
                    label: const Text('Tambah foto'),
                    onPressed: _tambah,
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _siap
              ? () => Navigator.pop(context, (
                  text: _c.text.trim(),
                  files: List.of(_files),
                ))
              : null,
          child: Text(widget.action),
        ),
      ],
    );
  }
}

class _MitraDev extends StatelessWidget {
  const _MitraDev({required this.booking, required this.onChanged});
  final Booking booking;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, Duration Function() by) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        textStyle: AppText.label,
      ),
      onPressed: () async {
        deps.backend!.advance(by());
        await onChanged();
      },
      child: Text(label),
    );
    return Container(
      padding: const EdgeInsets.all(Gap.x12),
      decoration: BoxDecoration(
        borderRadius: Radii.mdAll,
        border: Border.all(color: AppColors.border),
        color: AppColors.surfaceMuted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('DEV · JAM ${tanggalJam(appNow())}', style: AppText.monoLabel),
          const SizedBox(height: Gap.x8),
          Wrap(
            spacing: Gap.x8,
            runSpacing: Gap.x8,
            children: [
              btn('+30 menit', () => const Duration(minutes: 30)),
              btn('+1 jam', () => const Duration(hours: 1)),
              btn('+1 hari', () => const Duration(days: 1)),
              btn(
                'Ke 10 mnt sebelum mulai',
                () => booking.startsAt
                    .subtract(const Duration(minutes: 10))
                    .difference(appNow()),
              ),
              btn(
                'Ke akhir acara +1 mnt',
                () => booking.endsAt
                    .add(const Duration(minutes: 1))
                    .difference(appNow()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: Gap.x12),
          Text(label, style: AppText.body.muted),
          const SizedBox(width: Gap.x12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppText.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// M08 · Jadwal per ruang (grid 30 menit) + M09 blokir slot.
class JadwalTab extends StatefulWidget {
  const JadwalTab({super.key});

  @override
  State<JadwalTab> createState() => _JadwalTabState();
}

class _JadwalTabState extends State<JadwalTab> {
  late DateTime _hari = DateUtils.dateOnly(appNow());

  /// Isi slot [t, t+30) untuk ruang: nama booking, 'Diblokir', atau null.
  ({String label, bool rapatin})? _isi(Room r, DateTime t) {
    final end = t.add(const Duration(minutes: BookingPolicy.slotMinutes));
    for (final v in partnerData.bookings) {
      final b = v.booking;
      if (v.room.id == r.id &&
          b.status.holdsSlot &&
          b.startsAt.isBefore(end) &&
          t.isBefore(b.endsAt)) {
        return (label: v.organizationName, rapatin: true);
      }
    }
    for (final bl in partnerData.blocks) {
      if (bl.roomId != r.id) continue;
      if (bl.weeklyRepeat) {
        final s = bl.startsAt;
        if (s.weekday == t.weekday) {
          final from = t.year * 10000 + t.month * 100 + t.day;
          final sm = s.hour * 60 + s.minute;
          final em = bl.endsAt.hour * 60 + bl.endsAt.minute;
          final tm = t.hour * 60 + t.minute;
          if (from >= s.year * 10000 + s.month * 100 + s.day &&
              tm >= sm &&
              tm < em) {
            return (label: bl.reason ?? 'Diblokir', rapatin: false);
          }
        }
      } else if (bl.startsAt.isBefore(end) && t.isBefore(bl.endsAt)) {
        return (label: bl.reason ?? 'Diblokir', rapatin: false);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: partnerData,
    builder: (context, _) => DataGate(
      loading: partnerData.loading,
      error: partnerData.error,
      hasData: partnerData.hasData,
      onRetry: partnerData.refresh,
      builder: _content,
    ),
  );

  Widget _content(BuildContext context) {
    final venue = partnerData.venue;
    if (venue == null) {
      return const SafeArea(
        child: EmptyState(
          icon: LucideIcons300.store,
          title: 'Belum ada tempat',
          message: 'Daftarkan tempatmu dulu untuk melihat jadwal.',
        ),
      );
    }
    final rooms = venue.rooms.where((r) => r.isActive).toList();
    final today = DateUtils.dateOnly(appNow());
    final hari = List.generate(30, (i) => today.add(Duration(days: i)));
    final slots = <DateTime>[
      for (
        var m = venue.openMinute;
        m + BookingPolicy.slotMinutes <= venue.closeMinute;
        m += BookingPolicy.slotMinutes
      )
        _hari.add(Duration(minutes: m)),
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, Gap.x16, 0, Gap.x24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
            child: Row(
              children: [
                Expanded(child: Text('Jadwal', style: AppText.h1)),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: rooms.isEmpty
                      ? null
                      : () => _blokirSheet(context, rooms),
                  icon: const Icon(LucideIcons300.ban, size: 18),
                  label: const Text('Blokir slot'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x8),
              itemCount: hari.length,
              separatorBuilder: (_, _) => const SizedBox(width: Gap.x8),
              itemBuilder: (_, i) {
                final d = hari[i];
                final sel = DateUtils.isSameDay(d, _hari);
                return Material(
                  color: sel ? AppColors.primary : AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: Radii.mdAll,
                    side: BorderSide(
                      color: sel ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: Radii.mdAll,
                    onTap: () => setState(() => _hari = d),
                    child: SizedBox(
                      width: 56,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            namaHari[d.weekday - 1],
                            style: AppText.caption.tint(
                              sel ? AppColors.primarySoft : AppColors.textMuted,
                            ),
                          ),
                          Text(
                            '${d.day}',
                            style: AppText.h3.tint(
                              sel ? Colors.white : AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: Gap.x16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  _dot(AppColors.card, AppColors.border, 'Kosong'),
                  const SizedBox(width: 14),
                  _dot(
                    AppColors.primarySoft,
                    AppColors.primary,
                    'Booking Rapatin',
                  ),
                  const SizedBox(width: 14),
                  _dot(
                    AppColors.neutralSoft,
                    AppColors.neutralSoft,
                    'Diblokir / tamu langsung',
                  ),
                ],
              ),
            ),
          ),
          if (venue.closedWeekdays.contains(_hari.weekday))
            const Padding(
              padding: EdgeInsets.all(Gap.x16),
              child: InfoBanner(
                tone: BannerTone.warning,
                message: 'Tempat tutup di hari ini.',
              ),
            )
          else
            for (final r in rooms) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.x16,
                  Gap.x20,
                  Gap.x16,
                  Gap.x8,
                ),
                child: Text(
                  'Ruang ${r.name} · ${r.capacityLabel}',
                  style: AppText.h3,
                ),
              ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
                itemCount: slots.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisExtent: 56,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (_, i) {
                  final t = slots[i];
                  final isi = _isi(r, t);
                  final rapatin = isi?.rapatin ?? false;
                  final bg = rapatin
                      ? AppColors.primarySoft
                      : (isi != null ? AppColors.neutralSoft : AppColors.card);
                  final border = rapatin
                      ? AppColors.primary
                      : (isi != null
                            ? AppColors.neutralSoft
                            : AppColors.border);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(jamMenit(t), style: AppText.label),
                        if (isi != null)
                          Text(
                            isi.label,
                            style: AppText.caption.copyWith(
                              fontSize: 11,
                              color: rapatin
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          if (partnerData.blocks.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.x16,
                Gap.x24,
                Gap.x16,
                Gap.x8,
              ),
              child: Text('Slot diblokir', style: AppText.h3),
            ),
            for (final bl in partnerData.blocks)
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x8),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      IconBox(
                        LucideIcons300.ban,
                        size: 40,
                        fg: AppColors.danger,
                        bg: AppColors.danger.withValues(alpha: 0.12),
                      ),
                      const SizedBox(width: Gap.x12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${bl.reason ?? 'Diblokir'} · ${bl.weeklyRepeat ? 'tiap ${namaHari[bl.startsAt.weekday - 1]}' : tanggalPendek(bl.startsAt)}',
                              style: AppText.bodyMedium.semi,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${jamRentang(bl.startsAt, bl.endsAt)} · ${venue.rooms.where((r) => r.id == bl.roomId).firstOrNull?.name ?? ''}',
                              style: AppText.caption.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Buka blokir',
                        icon: const Icon(LucideIcons300.trash2, size: 18),
                        onPressed: () async {
                          final yakin = await confirmDialog(
                            context,
                            title: 'Buka blokir?',
                            message: 'Slot ini bisa dipesan panitia lagi.',
                            confirmLabel: 'Buka blokir',
                          );
                          if (!yakin || !context.mounted) return;
                          await runAction(
                            context,
                            () => deps.venues.removeBlock(bl.id),
                            done: 'Blokir dibuka.',
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _dot(Color bg, Color border, String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 20,
        height: 12,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: border),
        ),
      ),
      const SizedBox(width: 6),
      Text(t, style: AppText.caption.copyWith(fontSize: 12)),
    ],
  );

  Future<void> _blokirSheet(BuildContext context, List<Room> rooms) async {
    var ruang = rooms.first;
    final buka = partnerData.venue!.openMinute;
    final tutup = partnerData.venue!.closeMinute;
    // Bawaan 14.00–16.00, tetap di dalam jam buka tempat.
    var mulai = (14 * 60).clamp(buka, tutup - 30);
    var sampai = (mulai + 120).clamp(mulai + 30, tutup);
    var tiapPekan = false;
    final ket = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(
            Gap.x20,
            0,
            Gap.x20,
            Gap.x24 + MediaQuery.viewInsetsOf(c).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Blokir slot', style: AppText.h2),
                  CircleIconButton(
                    icon: LucideIcons300.x,
                    size: 38,
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(c, false),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Untuk tamu langsung atau acara internal. Panitia tidak bisa memilih slot ini.',
                style: AppText.body.muted,
              ),
              const SizedBox(height: Gap.x16),
              Text('Ruang', style: AppText.bodyMedium),
              const SizedBox(height: Gap.x8),
              Wrap(
                spacing: 8,
                children: [
                  for (final r in rooms)
                    PillChip(
                      label: r.name,
                      selected: ruang.id == r.id,
                      onTap: () => set(() => ruang = r),
                    ),
                ],
              ),
              const SizedBox(height: Gap.x16),
              Text(
                '${tanggalPendek(_hari)} · ${_hm(mulai)}–${_hm(sampai)}',
                style: AppText.h3,
              ),
              RangeSlider(
                values: RangeValues(mulai.toDouble(), sampai.toDouble()),
                min: (partnerData.venue!.openMinute).toDouble(),
                max: (partnerData.venue!.closeMinute).toDouble(),
                divisions:
                    (partnerData.venue!.closeMinute -
                        partnerData.venue!.openMinute) ~/
                    30,
                activeColor: AppColors.primary,
                inactiveColor: AppColors.primarySoft,
                onChanged: (v) => set(() {
                  mulai = (v.start / 30).round() * 30;
                  sampai = (v.end / 30).round() * 30;
                  // Minimal 30 menit, tanpa melewati jam tutup.
                  if (sampai - mulai < 30) {
                    if (mulai + 30 <= tutup) {
                      sampai = mulai + 30;
                    } else {
                      mulai = sampai - 30;
                    }
                  }
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Ulangi tiap ${namaHari[_hari.weekday - 1]}',
                  style: AppText.body,
                ),
                value: tiapPekan,
                onChanged: (v) => set(() => tiapPekan = v),
              ),
              LabeledField(
                label: 'Keterangan (opsional)',
                hint: 'Contoh: arisan keluarga',
                controller: ket,
              ),
              const SizedBox(height: Gap.x20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: Gap.x8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Blokir slot'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final alasan = ket.text.trim();
    // Dispose setelah animasi tutup sheet selesai (field masih dibangun).
    WidgetsBinding.instance.addPostFrameCallback((_) => ket.dispose());
    if (ok == true &&
        context.mounted &&
        _hari.add(Duration(minutes: mulai)).isBefore(appNow())) {
      showToast(context, 'Jam itu sudah lewat. Pilih jam yang akan datang.');
      return;
    }
    if (ok == true && context.mounted) {
      await runAction(
        context,
        () => deps.venues.addBlock(
          SlotBlock(
            id: '',
            roomId: ruang.id,
            startsAt: _hari.add(Duration(minutes: mulai)),
            endsAt: _hari.add(Duration(minutes: sampai)),
            reason: alasan.isEmpty ? null : alasan,
            weeklyRepeat: tiapPekan,
          ),
        ),
        done: 'Ruang ${ruang.name} ${_hm(mulai)}–${_hm(sampai)} diblokir',
      );
    }
  }

  static String _hm(int m) => jamDariMenit(m);
}

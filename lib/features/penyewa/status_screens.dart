import 'package:material_ui/material_ui.dart';

import '../../widgets/pickers.dart';

import '../../widgets/toast.dart';

import '../../core/validators.dart';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../widgets/bank_dropdown.dart';
import '../../core/di/service_locator.dart';
import '../../core/evidence_picker.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/policy/booking_rules.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/repositories/repositories.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/kartu_laporan.dart';
import '../../widgets/live.dart';
import '../../widgets/slip.dart';
import '../../widgets/status_style.dart';
import 'partner_report_section.dart';
import 'payment_screens.dart';

/// 15 & 16 · Status booking, slip reservasi, pembatalan, ubah jadwal, laporan.
class DetailBookingScreen extends StatelessWidget {
  const DetailBookingScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  Widget build(BuildContext context) {
    return Live<BookingView>(
      load: () => deps.bookings.byId(bookingId),
      changes: [deps.bookings.changes],
      builder: (context, v, reload) => _DetailBody(view: v, reload: reload),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.view, required this.reload});
  final BookingView view;
  final Future<void> Function() reload;

  Booking get b => view.booking;

  SlipCap? get _cap => switch (view.status) {
    BookingStatus.paid || BookingStatus.completed => SlipCap.lunas,
    BookingStatus.pendingConfirmation ||
    BookingStatus.awaitingPayment ||
    BookingStatus.partiallyPaid ||
    BookingStatus.awaitingVerification => SlipCap.menunggu,
    _ => null,
  };

  bool get _paidAtSomePoint =>
      b.paidAt != null && view.status != BookingStatus.cancelled;

  Dispute? get _myDispute {
    for (final d in view.disputes) {
      if (d.reporterRole == UserRole.renter) return d;
    }
    return null;
  }

  Dispute? get _partnerReport {
    for (final d in view.disputes) {
      if (d.reporterRole == UserRole.partner) return d;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final now = appNow();
    final showDev = deps.config.demoMode && deps.backend != null;
    return Scaffold(
      appBar: const TopBar(title: 'Detail booking'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x32),
        children: [
          KodeHeader(kode: view.code, status: StatusStyle.ofView(view)),
          const SizedBox(height: Gap.x16),
          SlipReservasi(booking: view, cap: _cap),
          const SizedBox(height: Gap.x16),
          if (_paidAtSomePoint) ...[
            OutlinedButton.icon(
              onPressed: () =>
                  navPush(context, Routes.kuitansi, arguments: view.booking.id),
              icon: const Icon(LucideIcons300.receiptText, size: 18),
              label: const Text('Kuitansi'),
            ),
            const SizedBox(height: Gap.x16),
          ],
          ..._statusPanel(context, now),
          if (view.contact != null && _paidAtSomePoint) ...[
            const SizedBox(height: Gap.x16),
            _ContactCard(contact: view.contact!, venueName: view.venue.name),
          ],
          if (_myDispute != null) ...[
            const SizedBox(height: Gap.x16),
            _DisputeCard(dispute: _myDispute!),
            const SizedBox(height: Gap.x8),
            KartuLaporan(dispute: _myDispute!, viewer: UserRole.renter),
          ],
          if (_partnerReport != null) ...[
            const SizedBox(height: Gap.x16),
            PartnerReportSection(view: view, dispute: _partnerReport!),
          ],
          if (b.status != BookingStatus.cancelled &&
              (view.cancellation?.hasRefund ?? false)) ...[
            const SizedBox(height: Gap.x16),
            ..._cancelledPanel(context),
          ],
          if (view.reschedule != null) ...[
            const SizedBox(height: Gap.x16),
            _RescheduleCard(request: view.reschedule!),
          ],
          const SizedBox(height: Gap.x24),
          Text('Status booking', style: AppText.h2),
          const SizedBox(height: Gap.x16),
          ..._timeline(),
          if (showDev) ...[
            const SizedBox(height: Gap.x24),
            _DevPanel(booking: b, onChanged: reload),
          ],
        ],
      ),
    );
  }

  // ---------- panel status + aksi ----------

  List<Widget> _statusPanel(BuildContext context, DateTime now) {
    final cancelDeadline = b.cancelDeadline;
    switch (view.status) {
      case BookingStatus.pendingConfirmation:
        return [
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Menunggu konfirmasi mitra',
            message:
                'Mitra membalas sebelum ${tanggalJam(b.responseDeadline)} (${BookingPolicy.partnerResponseBusinessMinutes} menit jam buka). '
                'Kamu dapat notifikasi saat diterima.',
          ),
          const SizedBox(height: Gap.x12),
          _cancelButton(context, 'Batalkan permintaan'),
        ];
      case BookingStatus.awaitingPayment:
        final ditolak = view.latestPayment?.status == PaymentStatus.rejected;
        final batas =
            (ditolak ? b.reuploadDeadline : null) ?? b.paymentDeadline;
        return [
          InfoBanner(
            tone: ditolak ? BannerTone.danger : BannerTone.warning,
            title: ditolak ? 'Bukti ditolak' : 'Mitra menerima booking',
            message: ditolak
                ? '${view.latestPayment?.rejectReason ?? 'Bukti tidak sesuai.'} '
                      'Unggah ulang sebelum ${batas == null ? '-' : tanggalJam(batas)}.'
                : 'Bayar lewat QRIS sebelum ${batas == null ? '-' : tanggalJam(batas)} agar slot tidak dilepas.',
            trailing: batas == null
                ? null
                : Countdown(
                    start: sisaWaktu(batas),
                    style: AppText.monoCode.copyWith(fontSize: 15),
                  ),
          ),
          const SizedBox(height: Gap.x12),
          FilledButton(
            onPressed: () =>
                navPush(context, Routes.pembayaran, arguments: b.id),
            child: Text(ditolak ? 'Unggah ulang bukti' : 'Bayar sekarang'),
          ),
          const SizedBox(height: Gap.x8),
          _cancelButton(context, 'Batalkan booking'),
        ];
      case BookingStatus.awaitingVerification:
        final up = view.latestPayment?.uploadedAt ?? now;
        return [
          InfoBanner(
            title: 'Bukti sedang diverifikasi',
            message:
                'Admin memeriksa bukti dan menetapkan nominal yang masuk. Target selesai ${tanggalJam(BookingRules.adminVerifyTarget(up))} '
                '(jam kerja admin ${BookingPolicy.adminHoursLabel}).',
          ),
          const SizedBox(height: Gap.x12),
          _cancelButton(
            context,
            b.paidAmount > 0 ? 'Batalkan & minta refund' : 'Batalkan booking',
          ),
        ];
      case BookingStatus.partiallyPaid:
        final batas = b.paymentDeadline;
        final sisa = b.remainingAmount;
        final ditolak = view.latestPayment?.status == PaymentStatus.rejected;
        return [
          InfoBanner(
            tone: BannerTone.warning,
            title: 'Pembayaran baru sebagian',
            message:
                'Masuk ${rupiah(b.paidAmount)} dari ${rupiah(b.totalAmount)}, sisa ${rupiah(sisa)}. '
                '${ditolak ? '${view.latestPayment?.rejectReason ?? 'Bukti ditolak.'} ' : ''}'
                '${b.topupAmount == null ? 'Admin akan menerbitkan QRIS untuk sisanya.' : 'Bayar sisa lewat QRIS sebelum ${batas == null ? '-' : tanggalJam(batas)}.'}',
            trailing: batas == null
                ? null
                : Countdown(
                    start: sisaWaktu(batas),
                    style: AppText.monoCode.copyWith(fontSize: 15),
                  ),
          ),
          const SizedBox(height: Gap.x12),
          if (b.topupAmount != null) ...[
            FilledButton(
              onPressed: () =>
                  navPush(context, Routes.pembayaran, arguments: b.id),
              child: Text(
                ditolak
                    ? 'Unggah ulang bukti'
                    : 'Bayar sisa ${rupiah(b.topupAmount!)}',
              ),
            ),
            const SizedBox(height: Gap.x8),
          ],
          OutlinedButton.icon(
            onPressed: () => _laporPembayaran(context),
            icon: const Icon(LucideIcons300.messageSquareWarning, size: 18),
            label: const Text('Laporkan masalah pembayaran'),
          ),
          const SizedBox(height: Gap.x8),
          _cancelButton(context, 'Batalkan & minta refund'),
        ];
      case BookingStatus.paid:
        final canRefund =
            cancelDeadline != null && !now.isAfter(cancelDeadline);
        final reschedulable =
            canRefund &&
            b.rescheduleCount < BookingPolicy.maxReschedules &&
            (view.reschedule == null ||
                view.reschedule!.status != RescheduleStatus.pending);
        final disputeOpen = BookingRules.isDisputeWindowOpen(
          now,
          b.startsAt,
          b.endsAt,
        );
        return [
          _CodeCard(
            code: view.code,
            checkInOpensAt: BookingRules.checkInOpensAt(b.startsAt),
          ),
          const SizedBox(height: Gap.x12),
          InfoBanner(
            tone: canRefund ? BannerTone.warning : BannerTone.success,
            icon: canRefund ? null : LucideIcons300.shieldCheck,
            title: canRefund ? 'Masa pembatalan' : 'Booking final',
            message: canRefund
                ? 'Batal dengan refund sampai ${tanggalJam(cancelDeadline)} (H-1). Setelah itu dana tidak dikembalikan.'
                : 'Lewat H-1. Tunjukkan kode booking ke kasir saat datang (check-in mulai ${BookingPolicy.checkInOpensBeforeMinutes} menit sebelum acara).',
            trailing: canRefund
                ? Countdown(
                    start: sisaWaktu(cancelDeadline),
                    style: AppText.monoCode.copyWith(fontSize: 15),
                  )
                : null,
          ),
          const SizedBox(height: Gap.x12),
          if (reschedulable) ...[
            OutlinedButton.icon(
              onPressed: () => _reschedule(context),
              icon: const Icon(LucideIcons300.calendarClock, size: 18),
              label: const Text('Ubah jadwal'),
            ),
            const SizedBox(height: Gap.x8),
          ],
          OutlinedButton.icon(
            onPressed: () => _cancel(context),
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            icon: const Icon(LucideIcons300.calendarX, size: 18),
            label: Text(
              canRefund ? 'Ajukan pembatalan' : 'Batalkan (tanpa refund)',
            ),
          ),
          if (disputeOpen && _myDispute == null) ...[
            const SizedBox(height: Gap.x8),
            _disputeButton(context),
          ],
        ];
      case BookingStatus.completed:
        final disputeOpen = BookingRules.isDisputeWindowOpen(
          now,
          b.startsAt,
          b.endsAt,
        );
        return [
          if (view.rating case final r?) ...[
            InfoBanner(
              tone: r.hiddenAt == null
                  ? BannerTone.success
                  : BannerTone.warning,
              icon: LucideIcons300.star,
              title: 'Kamu memberi ${r.value} bintang',
              message:
                  '${r.comment ?? 'Terima kasih atas ulasanmu.'}\n'
                  '${r.hiddenAt != null ? 'Disembunyikan admin dari halaman tempat: ${r.hiddenReason ?? '-'}' : (r.anonymous ? 'Tampil sebagai ${maskNama(deps.auth.currentUser?.name ?? '')}.' : 'Tampil dengan namamu.')}'
                  '${r.reply == null ? '' : '\nBalasan pemilik tempat: ${r.reply}'}',
            ),
            if (r.hiddenAt == null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: r.anonymous,
                title: Text('Samarkan namaku', style: AppText.bodyMedium),
                onChanged: (x) async {
                  final ok = await runAction(
                    context,
                    () => deps.bookings.setRatingAnonymous(b.id, x),
                    done: x
                        ? 'Namamu disamarkan di ulasan.'
                        : 'Namamu tampil di ulasan.',
                  );
                  if (ok) await reload();
                },
              ),
          ] else
            FilledButton.icon(
              onPressed: () => navPush(context, Routes.rating, arguments: b.id),
              icon: const Icon(LucideIcons300.star, size: 18),
              label: const Text('Beri rating'),
            ),
          if (disputeOpen && _myDispute == null) ...[
            const SizedBox(height: Gap.x8),
            _disputeButton(context),
          ],
        ];
      case BookingStatus.noShow:
        return [
          InfoBanner(
            tone: BannerTone.danger,
            title: 'Tidak datang',
            message: BookingPolicy.copy.noShowPolicy,
          ),
        ];
      case BookingStatus.rejected:
        return [
          InfoBanner(
            tone: BannerTone.danger,
            title: 'Ditolak mitra',
            message:
                'Alasan: ${b.rejectReason?.label ?? '-'}. Coba jam lain atau tempat serupa.',
          ),
        ];
      case BookingStatus.expired:
        return [
          InfoBanner(
            tone: BannerTone.danger,
            title: 'Kedaluwarsa',
            message: b.acceptedAt == null
                ? 'Mitra tidak membalas tepat waktu. Slot tidak dipesan.'
                : 'Pembayaran tidak diterima tepat waktu, slot dilepas.',
          ),
        ];
      case BookingStatus.cancelled:
        return _cancelledPanel(context);
    }
  }

  List<Widget> _cancelledPanel(BuildContext context) {
    final c = view.cancellation;
    final byWho = b.status != BookingStatus.cancelled
        ? 'Refund dari keputusan sengketa (final).'
        : switch (b.cancelledBy) {
            CancelledBy.partner => 'Mitra membatalkan booking ini.',
            CancelledBy.admin => 'Booking dibatalkan Rapatin.',
            _ => 'Kamu membatalkan booking ini.',
          };
    if (c == null || !c.hasRefund) {
      return [
        InfoBanner(
          tone: BannerTone.danger,
          title: 'Dibatalkan',
          message: c != null
              ? '$byWho ${BookingPolicy.copy.lateCancelPolicy}'
              : '$byWho Tidak ada pembayaran yang diproses.',
        ),
      ];
    }
    final needsAccount = (c.refundAccountNumber ?? '').isEmpty;
    return [
      InfoBanner(
        tone: c.status == RefundStatus.done
            ? BannerTone.success
            : BannerTone.warning,
        title: c.status == RefundStatus.done
            ? 'Refund selesai'
            : 'Refund diproses',
        message: c.status == RefundStatus.done
            ? '${rupiah(c.refundAmount)} sudah ditransfer ke ${c.refundBank} a.n. ${c.refundAccountName}. Cek mutasi rekeningmu.'
            : needsAccount
            ? '$byWho Isi rekening tujuan agar ${rupiah(c.refundAmount)} bisa ditransfer.'
            : '${rupiah(c.refundAmount)} ditransfer admin ke ${c.refundBank} a.n. ${c.refundAccountName} '
                  'paling lambat ${tanggalJam(c.refundDeadline)}.',
      ),
      if (needsAccount && c.status == RefundStatus.processing) ...[
        const SizedBox(height: Gap.x12),
        FilledButton(
          onPressed: () => _refundAccount(context),
          child: const Text('Isi rekening refund'),
        ),
      ],
    ];
  }

  Widget _cancelButton(BuildContext context, String label) =>
      OutlinedButton.icon(
        onPressed: () => _cancel(context),
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
        icon: const Icon(LucideIcons300.calendarX, size: 18),
        label: Text(label),
      );

  Widget _disputeButton(BuildContext context) => OutlinedButton.icon(
    onPressed: () => _dispute(context),
    icon: const Icon(LucideIcons300.triangleAlert, size: 18),
    label: const Text('Laporkan masalah'),
  );

  // ---------- aksi ----------

  Future<void> _cancel(BuildContext context) async {
    final now = appNow();
    if (view.status == BookingStatus.paid || b.paidAmount > 0) {
      final decision = BookingRules.renterCancel(
        paidAmount: b.paidAmount,
        status: b.status,
        price: b.price,
        now: now,
        startsAt: b.startsAt,
      );
      if (decision.refunds) {
        final result =
            await showModalBottomSheet<({BankAccount account, String? reason})>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (_) =>
                  FormPembatalan(view: view, refundAmount: decision.amount),
            );
        if (result == null || !context.mounted) return;
        await runAction(
          context,
          () => deps.bookings.cancel(
            b.id,
            reason: result.reason,
            refundAccount: result.account,
          ),
          done: 'Pembatalan diajukan. Refund diproses admin.',
        );
        return;
      }
    }
    final paid = view.status == BookingStatus.paid;
    final ok = await confirmDialog(
      context,
      title: paid ? 'Batalkan tanpa refund?' : 'Batalkan booking?',
      message: paid
          ? BookingPolicy.copy.lateCancelPolicy
          : 'Belum ada dana yang terpotong. Slot akan dilepas.',
      confirmLabel: 'Ya, batalkan',
      destructive: true,
    );
    if (ok && context.mounted) {
      await runAction(
        context,
        () => deps.bookings.cancel(b.id),
        done: 'Booking dibatalkan.',
      );
    }
  }

  /// Penyewa merasa hasil verifikasi pembayaran salah (nominal, bukti ditolak,
  /// dst.): laporan masuk ke chat Bantuan sebagai percakapan baru untuk admin.
  Future<void> _laporPembayaran(BuildContext context) async {
    final c = TextEditingController();
    final teks = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Laporkan masalah pembayaran'),
        content: TextField(
          controller: c,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Contoh: saya transfer Rp100.000 tapi nominal yang tercatat Rp60.000.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Kirim ke admin'),
          ),
        ],
      ),
    );
    c.dispose();
    if (teks == null || teks.length < 10 || !context.mounted) {
      if (teks != null && context.mounted) {
        showToast(context, 'Jelaskan masalahnya minimal 10 karakter.');
      }
      return;
    }
    final ok = await runAction(
      context,
      () => deps.support.open(
        subject: 'Pembayaran ${view.code}',
        body:
            'Masalah pembayaran ${view.code} '
            '(masuk ${rupiah(b.paidAmount)} dari ${rupiah(b.totalAmount)}): $teks',
      ),
      done: 'Laporan terkirim. Admin membalas lewat Bantuan.',
    );
    if (ok && context.mounted) {
      navPush(context, Routes.chatAdmin, arguments: Peran.penyewa);
    }
  }

  Future<void> _refundAccount(BuildContext context) async {
    final result =
        await showModalBottomSheet<({BankAccount account, String? reason})>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => FormPembatalan(
            view: view,
            refundAmount: view.cancellation!.refundAmount,
            accountOnly: true,
          ),
        );
    if (result == null || !context.mounted) return;
    await runAction(
      context,
      () => deps.bookings.submitRefundAccount(b.id, result.account),
      done: 'Rekening refund disimpan.',
    );
  }

  Future<void> _reschedule(BuildContext context) async {
    final venue = view.venue;
    final date = await pickDate(
      context,
      initial: b.startsAt.add(const Duration(days: 1)),
      help: 'Tanggal baru',
      // Hari tutup tempat tidak bisa dipilih.
      selectable: (d) => !venue.closedWeekdays.contains(d.weekday),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(b.startsAt),
      helpText: 'Jam mulai baru · ${venue.openLabel} · kelipatan 30 menit',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (time == null || !context.mounted) return;
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    final mulai = time.hour * 60 + time.minute;
    final durasi = b.endsAt.difference(b.startsAt).inMinutes;
    final galat = time.minute % BookingPolicy.slotMinutes != 0
        ? 'Pilih jam kelipatan 30 menit, mis. 14.00 atau 14.30.'
        : !start.isAfter(appNow())
        ? 'Jam itu sudah lewat. Pilih jadwal yang akan datang.'
        : mulai < venue.openMinute || mulai + durasi > venue.closeMinute
        ? 'Di luar jam buka (${venue.openLabel}). Acara ${durasi ~/ 60} jam'
              '${durasi % 60 == 0 ? '' : ' ${durasi % 60} menit'} harus selesai sebelum tutup.'
        : null;
    if (galat != null) {
      showToast(context, galat, error: true);
      return;
    }
    await runAction(
      context,
      () => deps.bookings.requestReschedule(b.id, start),
      done: 'Permintaan ubah jadwal dikirim. Menunggu persetujuan mitra.',
    );
  }

  Future<void> _dispute(BuildContext context) async {
    final result =
        await showModalBottomSheet<({String text, List<EvidenceFile> files})>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => _DisputeSheet(bookingCode: view.code),
        );
    if (result == null || !context.mounted) return;
    await runAction(
      context,
      () => deps.bookings.openDispute(b.id, result.text, result.files),
      done:
          'Laporan terkirim. Mitra menanggapi dalam ${BookingPolicy.disputePartnerRespondHours} jam.',
    );
  }

  // ---------- timeline ----------

  List<Widget> _timeline() {
    final pay = view.latestPayment;
    final steps = <(String, String, DateTime?, bool)>[
      ('Booking dibuat', 'Menunggu konfirmasi mitra', b.createdAt, true),
      if (view.status == BookingStatus.rejected)
        ('Ditolak mitra', b.rejectReason?.label ?? '', b.createdAt, true)
      else
        (
          'Dikonfirmasi mitra',
          '${view.venue.name} menerima',
          b.acceptedAt,
          b.acceptedAt != null,
        ),
      (
        'Bukti bayar dikirim',
        'QRIS · ${view.code}',
        pay?.uploadedAt,
        pay != null,
      ),
      ('Lunas', 'Diverifikasi admin Rapatin', b.paidAt, b.paidAt != null),
      (
        'Acara',
        view.status == BookingStatus.completed
            ? 'Selesai'
            : view.status == BookingStatus.noShow
            ? 'Tidak datang'
            : 'Mulai ${tanggalJam(b.startsAt)}',
        b.checkedInAt,
        view.status == BookingStatus.completed ||
            view.status == BookingStatus.noShow,
      ),
    ];
    if (view.status == BookingStatus.expired) {
      steps.add(('Kedaluwarsa', 'Slot dilepas', null, true));
    } else if (view.status == BookingStatus.cancelled) {
      steps.add((
        'Dibatalkan',
        view.cancellation?.hasRefund == true
            ? 'Refund ${view.cancellation!.status == RefundStatus.done ? 'selesai' : 'diproses'}'
            : '',
        b.cancelledAt,
        true,
      ));
    }
    var firstPending = steps.indexWhere((s) => !s.$4);
    if (view.status.isTerminal) firstPending = -1;
    return [
      for (var i = 0; i < steps.length; i++)
        TimelineStep(
          title: steps[i].$1,
          subtitle: steps[i].$2,
          time: steps[i].$4 && steps[i].$3 != null
              ? tanggalJam(steps[i].$3!)
              : null,
          done: steps[i].$4,
          current: i == firstPending,
          last: i == steps.length - 1,
        ),
    ];
  }
}

/// Kode booking besar untuk ditunjukkan ke kasir (check-in).
class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.code, required this.checkInOpensAt});
  final String code;
  final DateTime checkInOpensAt;

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.primary,
    borderColor: AppColors.primary,
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kode booking',
                style: AppText.caption.tint(AppColors.primarySoft),
              ),
              Text(
                code,
                style: AppText.monoCode
                    .tint(Colors.white)
                    .copyWith(fontSize: 26),
              ),
              Text(
                'Tunjukkan ke kasir. Check-in dibuka ${tanggalJam(checkInOpensAt)}.',
                style: AppText.caption.tint(AppColors.primarySoft),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Salin kode',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            showToast(context, 'Kode booking disalin');
          },
          icon: const Icon(LucideIcons300.copy, color: Colors.white),
        ),
      ],
    ),
  );
}

/// Kontak kafe: hanya tampil setelah lunas.
class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.contact, required this.venueName});
  final VenueContact contact;
  final String venueName;

  @override
  Widget build(BuildContext context) {
    final wa = (contact.whatsapp ?? contact.phone).replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final waNumber = wa.startsWith('0') ? '62${wa.substring(1)}' : wa;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hubungi $venueName', style: AppText.h3),
          const SizedBox(height: 4),
          Text(contact.phone, style: AppText.monoLabel),
          const SizedBox(height: Gap.x12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      launchUrl(Uri(scheme: 'tel', path: contact.phone)),
                  icon: const Icon(LucideIcons300.phone, size: 18),
                  label: const Text('Telepon'),
                ),
              ),
              const SizedBox(width: Gap.x8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.https('wa.me', '/$waNumber')),
                  icon: const Icon(LucideIcons300.messageCircle, size: 18),
                  label: const Text('WhatsApp'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DisputeCard extends StatelessWidget {
  const _DisputeCard({required this.dispute});
  final Dispute dispute;

  @override
  Widget build(BuildContext context) {
    final resolved = dispute.status == DisputeStatus.resolved;
    return InfoBanner(
      tone: resolved ? BannerTone.success : BannerTone.warning,
      icon: LucideIcons300.triangleAlert,
      title: resolved ? 'Laporan diputuskan' : 'Laporan diproses',
      message: resolved
          ? '${dispute.outcome?.label ?? '-'}'
                '${dispute.partialRefundAmount != null ? ' · ${rupiah(dispute.partialRefundAmount!)}' : ''}'
                '${dispute.adminNote != null ? '\n${dispute.adminNote}' : ''}'
          : '${dispute.partnerRespondedAt != null ? 'Mitra sudah menanggapi' : 'Mitra menanggapi sebelum ${tanggalJam(dispute.partnerDeadline)}'}; '
                'admin memutuskan sebelum ${tanggalJam(dispute.adminDeadline)}.',
    );
  }
}

class _RescheduleCard extends StatelessWidget {
  const _RescheduleCard({required this.request});
  final RescheduleRequest request;

  @override
  Widget build(BuildContext context) {
    final (tone, title) = switch (request.status) {
      RescheduleStatus.pending => (
        BannerTone.warning,
        'Ubah jadwal menunggu mitra',
      ),
      RescheduleStatus.approved => (BannerTone.success, 'Jadwal diubah'),
      RescheduleStatus.rejected => (BannerTone.danger, 'Ubah jadwal ditolak'),
      RescheduleStatus.lapsed => (
        BannerTone.danger,
        'Ubah jadwal tidak dijawab',
      ),
    };
    final tail = switch (request.status) {
      RescheduleStatus.pending =>
        'Mitra menjawab sebelum ${tanggalJam(request.responseDeadline)}.',
      RescheduleStatus.approved => 'Jadwal baru berlaku.',
      _ => 'Jadwal lama tetap berlaku.',
    };
    return InfoBanner(
      tone: tone,
      icon: LucideIcons300.calendarClock,
      title: title,
      message:
          '${tanggalJam(request.oldStartsAt)} → ${tanggalJam(request.newStartsAt)}. $tail',
    );
  }
}

/// Lembar laporan masalah: deskripsi + 1–5 foto bukti.
class _DisputeSheet extends StatefulWidget {
  const _DisputeSheet({required this.bookingCode});
  final String bookingCode;

  @override
  State<_DisputeSheet> createState() => _DisputeSheetState();
}

class _DisputeSheetState extends State<_DisputeSheet> {
  final _text = TextEditingController();
  final _files = <EvidenceFile>[];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _tambah() async {
    if (_files.length >= BookingPolicy.disputeMaxPhotos) return;
    final f = await pickEvidence(context);
    if (f != null && mounted) setState(() => _files.add(f));
  }

  bool get _siap =>
      Validators.reasonOk(_text.text) &&
      _files.length >= BookingPolicy.disputeMinPhotos;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Laporkan masalah · ${widget.bookingCode}', style: AppText.h2),
            const SizedBox(height: Gap.x8),
            Text(
              'Dana mitra ditahan sampai admin memutuskan. ${BookingPolicy.copy.disputePolicy}',
              style: AppText.body.muted,
            ),
            const SizedBox(height: Gap.x16),
            LabeledField(
              label: 'Apa yang terjadi?',
              hint: 'Jelaskan masalahnya (min. 10 karakter)',
              controller: _text,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Gap.x16),
            Text(
              'Foto bukti (${_files.length}/${BookingPolicy.disputeMaxPhotos})',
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
                ActionChip(
                  avatar: const Icon(LucideIcons300.imagePlus, size: 16),
                  label: const Text('Tambah foto'),
                  onPressed: _tambah,
                ),
              ],
            ),
            const SizedBox(height: Gap.x24),
            FilledButton(
              onPressed: _siap
                  ? () => Navigator.pop(context, (
                      text: _text.text.trim(),
                      files: List.of(_files),
                    ))
                  : null,
              child: const Text('Kirim laporan'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel dev (`DEMO_MODE`): hanya memajukan jam & menjalankan cron.
/// Tidak melompati status; aksi mitra/admin dilakukan lewat akunnya.
class _DevPanel extends StatelessWidget {
  const _DevPanel({required this.booking, required this.onChanged});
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
              btn('+2 jam', () => const Duration(hours: 2)),
              btn('+1 hari', () => const Duration(days: 1)),
              btn(
                'Ke mulai acara',
                () => booking.startsAt
                    .add(const Duration(minutes: 1))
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

/// 18 · Rating setelah acara.
class RatingScreen extends StatefulWidget {
  const RatingScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _bintang = 0;
  final _tag = <String>{};
  final _ulasan = TextEditingController();
  bool _kirim = false;
  bool _anonim = false;
  static const _label = [
    '',
    'Kurang',
    'Cukup',
    'Baik',
    'Bagus',
    'Sangat bagus',
  ];

  @override
  void dispose() {
    _ulasan.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _kirim = true);
    final ok = await runAction(
      context,
      () => deps.bookings.rate(
        widget.bookingId,
        _bintang,
        _tag.toList(),
        _ulasan.text.trim().isEmpty ? null : _ulasan.text.trim(),
        anonymous: _anonim,
      ),
      done: 'Terima kasih! Ulasanmu membantu panitia lain.',
    );
    if (!mounted) return;
    setState(() => _kirim = false);
    if (ok) {
      navBack(
        context,
        fallback: Routes.detailBooking,
        arguments: widget.bookingId,
      );
    }
  }

  /// Booking ini sudah dinilai (mis. notifikasi "Beri rating" diketuk lagi).
  Widget _sudahDinilai(BuildContext context, BookingView v) => Scaffold(
    appBar: const TopBar(title: 'Beri rating'),
    body: ListView(
      padding: const EdgeInsets.all(Gap.x16),
      children: [
        InfoBanner(
          tone: BannerTone.success,
          title: 'Kamu sudah memberi rating',
          message:
              '${v.rating!.value}/5 bintang untuk ${v.venue.name}. Terima kasih!',
        ),
        const SizedBox(height: Gap.x12),
        OutlinedButton(
          onPressed: () => navReplace(
            context,
            Routes.detailBooking,
            arguments: v.booking.id,
          ),
          child: const Text('Lihat detail booking'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Live<BookingView>(
      load: () => deps.bookings.byId(widget.bookingId),
      changes: [deps.bookings.changes],
      builder: (context, v, _) => v.rating != null
          ? _sudahDinilai(context, v)
          : v.status != BookingStatus.completed
          ? Scaffold(
              appBar: const TopBar(title: 'Beri rating'),
              body: const Padding(
                padding: EdgeInsets.all(Gap.x16),
                child: InfoBanner(
                  tone: BannerTone.warning,
                  message: 'Rating bisa diberikan setelah acara selesai.',
                ),
              ),
            )
          : Scaffold(
              appBar: const TopBar(title: 'Beri rating'),
              body: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Gap.x16,
                  0,
                  Gap.x16,
                  Gap.x24,
                ),
                children: [
                  AppCard(
                    child: Row(
                      children: [
                        Photo(
                          v.venue.coverPhoto,
                          width: 56,
                          height: 56,
                          radius: 12,
                        ),
                        const SizedBox(width: Gap.x12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(v.venue.name, style: AppText.h3),
                              Text(
                                v.booking.eventName,
                                style: AppText.caption.copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.x24),
                  Text(
                    'Bagaimana tempatnya untuk rapat?',
                    style: AppText.h2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Gap.x12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: '$i bintang',
                          iconSize: 36,
                          onPressed: () => setState(() => _bintang = i),
                          icon: Icon(
                            i <= _bintang
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: i <= _bintang
                                ? AppColors.accent
                                : AppColors.neutral,
                          ),
                        ),
                    ],
                  ),
                  Text(
                    _label[_bintang],
                    textAlign: TextAlign.center,
                    style: AppText.bodyMedium.tint(AppColors.primary),
                  ),
                  const SizedBox(height: Gap.x20),
                  Text('Yang paling terasa', style: AppText.h3),
                  const SizedBox(height: Gap.x8),
                  Wrap(
                    spacing: Gap.x8,
                    runSpacing: Gap.x8,
                    children: [
                      for (final t in const [
                        'Ruang nyaman',
                        'Proyektor siap',
                        'Makanan enak',
                        'Pelayanan ramah',
                        'Tepat waktu',
                        'Wi-Fi kencang',
                      ])
                        PillChip(
                          label: t,
                          selected: _tag.contains(t),
                          onTap: () => setState(
                            () =>
                                _tag.contains(t) ? _tag.remove(t) : _tag.add(t),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Gap.x20),
                  LabeledField(
                    label: 'Ulasan (opsional)',
                    hint: 'Ceritakan pengalaman panitiamu',
                    controller: _ulasan,
                    maxLines: 4,
                  ),
                  const SizedBox(height: Gap.x12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _anonim,
                    onChanged: (x) => setState(() => _anonim = x),
                    title: Text('Samarkan namaku', style: AppText.bodyMedium),
                    subtitle: Text(
                      'Ulasan tampil publik sebagai ${_anonim ? maskNama(deps.auth.currentUser?.name ?? '') : (deps.auth.currentUser?.name ?? 'namamu')}.',
                      style: AppText.caption,
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: BottomActionBar(
                child: FilledButton(
                  onPressed: _bintang == 0 || _kirim ? null : _submit,
                  child: const Text('Kirim rating'),
                ),
              ),
            ),
    );
  }
}

/// Lembar pembatalan: rincian dana kembali + rekening tujuan refund.
/// Dengan [accountOnly], hanya meminta rekening (refund karena mitra/admin batal).
class FormPembatalan extends StatefulWidget {
  const FormPembatalan({
    super.key,
    required this.view,
    required this.refundAmount,
    this.accountOnly = false,
  });
  final BookingView view;
  final int refundAmount;
  final bool accountOnly;

  @override
  State<FormPembatalan> createState() => _FormPembatalanState();
}

class _FormPembatalanState extends State<FormPembatalan> {
  static const _alasanUmum = [
    'Acara diundur',
    'Peserta berkurang',
    'Pindah tempat',
    'Lainnya',
  ];

  final _form = GlobalKey<FormState>();
  final _nomor = TextEditingController();
  final _nama = TextEditingController();
  String? _bank;
  String? _alasan;
  bool _cobaKirim = false;

  @override
  void dispose() {
    _nomor.dispose();
    _nama.dispose();
    super.dispose();
  }

  bool get _ewallet => Validators.isEwallet(_bank);

  Future<void> _kirim() async {
    setState(() => _cobaKirim = true);
    final valid = _form.currentState!.validate();
    if (!valid || _bank == null) return;
    final account = BankAccount(
      bank: _bank!,
      accountName: _nama.text.trim(),
      accountNumber: _nomor.text.trim(),
    );
    // Rekening refund hanya bisa diisi sekali: minta konfirmasi sebelum tersimpan.
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('konfirmasi-rekening-refund'),
        title: const Text('Simpan rekening refund?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${account.bank}\n${account.accountNumber}\na.n. ${account.accountName}',
              style: AppText.bodyMedium,
            ),
            const SizedBox(height: Gap.x12),
            Text(
              'Rekening ini tidak bisa diubah setelah disimpan. Periksa lagi '
              'nomor dan namanya. Bila ternyata salah, hubungi Bantuan; admin '
              'akan memeriksa dan mengoreksinya.',
              style: AppText.body.muted,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, simpan'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    Navigator.pop(context, (account: account, reason: _alasan));
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.view.booking;
    // Yang benar-benar masuk (bisa sebagian), bukan total tagihan.
    final dibayar = b.paidAmount > 0 ? b.paidAmount : b.totalAmount;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x24),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.accountOnly
                    ? 'Rekening refund ${widget.view.code}'
                    : 'Batalkan booking ${widget.view.code}?',
                style: AppText.h2,
              ),
              const SizedBox(height: Gap.x8),
              Text(
                widget.accountOnly
                    ? BookingPolicy.copy.refundPolicy
                    : 'Slot di ${widget.view.venue.name} akan dilepas. ${BookingPolicy.copy.refundPolicy}',
                style: AppText.body.muted,
              ),
              const SizedBox(height: Gap.x16),
              Container(
                padding: const EdgeInsets.all(Gap.x16),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: Radii.mdAll,
                ),
                child: Column(
                  children: [
                    PriceRow('Dibayar', rupiah(dibayar)),
                    if (widget.refundAmount < dibayar)
                      PriceRow(
                        'Biaya layanan (tidak kembali)',
                        '−${rupiah(dibayar - widget.refundAmount)}',
                      ),
                    PriceRow(
                      'Dana kembali',
                      rupiah(widget.refundAmount),
                      total: true,
                    ),
                  ],
                ),
              ),
              if (!widget.accountOnly) ...[
                const SizedBox(height: Gap.x20),
                Text('Alasan (opsional)', style: AppText.bodyMedium),
                const SizedBox(height: Gap.x8),
                Wrap(
                  spacing: Gap.x8,
                  runSpacing: Gap.x8,
                  children: [
                    for (final a in _alasanUmum)
                      PillChip(
                        label: a,
                        selected: _alasan == a,
                        onTap: () =>
                            setState(() => _alasan = _alasan == a ? null : a),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: Gap.x20),
              BankDropdown(
                label: 'Refund ke',
                value: _bank,
                errorText: _cobaKirim && _bank == null
                    ? 'Pilih bank atau e-wallet tujuan refund.'
                    : null,
                onChanged: (b) => setState(() => _bank = b),
              ),
              const SizedBox(height: Gap.x16),
              _FieldValidasi(
                label: _ewallet ? 'Nomor HP e-wallet' : 'Nomor rekening',
                hint: _ewallet ? '08xxxxxxxxxx' : 'Hanya angka',
                icon: LucideIcons300.creditCard,
                controller: _nomor,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(20),
                ],
                validator: Validators.accountNumber,
              ),
              const SizedBox(height: Gap.x16),
              _FieldValidasi(
                label: 'Nama pemilik rekening',
                hint: 'Sesuai buku tabungan atau akun e-wallet',
                icon: LucideIcons300.user,
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                validator: Validators.accountName,
              ),
              const SizedBox(height: Gap.x24),
              FilledButton(
                style: widget.accountOnly
                    ? null
                    : FilledButton.styleFrom(backgroundColor: AppColors.danger),
                onPressed: _kirim,
                child: Text(
                  widget.accountOnly
                      ? 'Simpan rekening'
                      : 'Ya, batalkan booking',
                ),
              ),
              const SizedBox(height: Gap.x8),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(widget.accountOnly ? 'Nanti' : 'Tetap booking'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Field berlabel dengan validator (untuk form pembatalan).
class _FieldValidasi extends StatelessWidget {
  const _FieldValidasi({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.bodyMedium),
      const SizedBox(height: Gap.x8),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        style: AppText.body.copyWith(fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 20),
        ),
      ),
    ],
  );
}

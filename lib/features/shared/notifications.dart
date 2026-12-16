import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/account.dart';
import '../../domain/enums.dart';
import '../../widgets/common.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/live.dart';
import '../../widgets/toast.dart';

/// Ikon dan warna notifikasi per jenis (matriks: docs/notifications.md).
({IconData icon, Color tone}) notificationStyle(NotificationType t) =>
    switch (t) {
      NotificationType.bookingRequested || NotificationType.responseReminder =>
        (icon: LucideIcons300.inbox, tone: AppColors.primary),
      NotificationType.bookingAccepted ||
      NotificationType.bookingPaid ||
      NotificationType.disputeResponded ||
      NotificationType.refundDone ||
      NotificationType.venueApproved ||
      NotificationType.rescheduleApproved ||
      NotificationType.payoutPaid => (
        icon: LucideIcons300.circleCheck,
        tone: AppColors.success,
      ),
      NotificationType.bookingRejected ||
      NotificationType.proofRejected ||
      NotificationType.rescheduleRejected ||
      NotificationType.venueRejected ||
      NotificationType.noShow => (
        icon: LucideIcons300.circleX,
        tone: AppColors.danger,
      ),
      NotificationType.bookingExpiredNoResponse ||
      NotificationType.paymentExpired ||
      NotificationType.rescheduleLapsed => (
        icon: LucideIcons300.clock,
        tone: AppColors.textMuted,
      ),
      NotificationType.paymentReminder ||
      NotificationType.eventReminderRenter ||
      NotificationType.eventReminderPartner ||
      NotificationType.eventStarted => (
        icon: LucideIcons300.bell,
        tone: AppColors.warning,
      ),
      NotificationType.paymentPartial || NotificationType.topupIssued => (
        icon: LucideIcons300.coins,
        tone: AppColors.warning,
      ),
      NotificationType.disputeOverdue ||
      NotificationType.renterWarning ||
      NotificationType.damageClaim => (
        icon: LucideIcons300.shieldAlert,
        tone: AppColors.danger,
      ),
      NotificationType.refundAccountNeeded => (
        icon: LucideIcons300.undo2,
        tone: AppColors.warning,
      ),
      NotificationType.recipientCorrected || NotificationType.qrisChanged => (
        icon: LucideIcons300.wallet,
        tone: AppColors.warning,
      ),
      NotificationType.proofReceived => (
        icon: LucideIcons300.receiptText,
        tone: AppColors.primary,
      ),
      NotificationType.rescheduleRequested => (
        icon: LucideIcons300.calendarClock,
        tone: AppColors.primary,
      ),
      NotificationType.bookingCancelledByRenter ||
      NotificationType.bookingCancelledByPartner ||
      NotificationType.bookingCancelledForceMajeure => (
        icon: LucideIcons300.calendarX,
        tone: AppColors.danger,
      ),
      NotificationType.refundProcessing => (
        icon: LucideIcons300.undo2,
        tone: AppColors.warning,
      ),
      NotificationType.disputeOpened || NotificationType.disputeResolved => (
        icon: LucideIcons300.triangleAlert,
        tone: AppColors.warning,
      ),
      NotificationType.payoutReady => (
        icon: LucideIcons300.wallet,
        tone: AppColors.success,
      ),
      NotificationType.partnerPenalty => (
        icon: LucideIcons300.shieldAlert,
        tone: AppColors.danger,
      ),
      NotificationType.ratingRequest => (
        icon: LucideIcons300.star,
        tone: AppColors.accent,
      ),
      NotificationType.reviewReplied => (
        icon: LucideIcons300.reply,
        tone: AppColors.primary,
      ),
    };

/// "2 mnt lalu", "3 jam lalu", "Kemarin", "12 Nov".
String waktuRelatif(DateTime t, DateTime now) {
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays < 2) return 'Kemarin';
  return t.year == now.year
      ? tanggalSingkat(t)
      : '${tanggalSingkat(t)} ${t.year}';
}

/// Rute tujuan saat notifikasi diketuk, atau null bila tidak ada.
({String route, Object? args})? notificationTarget(
  AppNotification n,
  UserRole role,
) {
  final id = n.bookingId;
  if (role == UserRole.renter) {
    if (id == null) return null;
    return switch (n.type) {
      NotificationType.bookingAccepted ||
      NotificationType.paymentReminder ||
      NotificationType.proofRejected => (route: Routes.pembayaran, args: id),
      NotificationType.ratingRequest => (route: Routes.rating, args: id),
      _ => (route: Routes.detailBooking, args: id),
    };
  }
  return switch (n.type) {
    NotificationType.payoutReady ||
    NotificationType.payoutPaid => (route: Routes.mitraPendapatan, args: null),
    _ when id != null => (route: Routes.mitraDetailBooking, args: id),
    _ => null,
  };
}

/// Daftar notifikasi nyata dari repository (penyewa & mitra).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.role});
  final UserRole role;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  UserRole get role => widget.role;

  /// Id yang baru digeser hapus; disembunyikan dulu sebelum daftar dimuat ulang.
  final _hidden = <String>{};

  /// Naik tiap kali hapus gagal, supaya kartu yang kembali memakai key baru
  /// (Dismissible yang sudah tergeser tidak boleh dipasang ulang).
  final _versi = <String, int>{};

  Future<void> _hapusSemua(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus semua notifikasi?',
      message: 'Notifikasi disembunyikan dari daftar. Booking dan pembayaranmu tidak berubah.',
      confirmLabel: 'Hapus semua',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await runAction(context, deps.notifications.dismissAll);
  }

  @override
  Widget build(BuildContext context) {
    return Live<List<AppNotification>>(
      load: deps.notifications.mine,
      changes: [deps.notifications.changes],
      builder: (context, all, reload) {
        final items = [
          for (final n in all)
            if (!_hidden.contains(n.id)) n,
        ];
        return Scaffold(
          appBar: TopBar(
            title: 'Notifikasi',
            actions: [
              if (items.any((n) => n.isUnread))
                TextButton(
                  onPressed: () async {
                    try {
                      await deps.notifications.markAllRead();
                      await reload();
                    } catch (e) {
                      if (context.mounted) {
                        showToast(context, errorMessage(e), error: true);
                      }
                    }
                  },
                  child: const Text('Tandai dibaca'),
                ),
              if (items.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus semua',
                  icon: const Icon(LucideIcons300.trash2),
                  onPressed: () => _hapusSemua(context),
                ),
            ],
          ),
          body: items.isEmpty
              ? const EmptyState(
                  icon: LucideIcons300.bell,
                  title: 'Belum ada notifikasi',
                  message: 'Kabar soal booking dan pembayaran muncul di sini.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.x16,
                    0,
                    Gap.x16,
                    Gap.x24,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Gap.x8),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    final style = notificationStyle(n.type);
                    return Dismissible(
                      key: ValueKey('${n.id}#${_versi[n.id] ?? 0}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: Gap.x20),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          LucideIcons300.trash2,
                          color: Colors.white,
                        ),
                      ),
                      onDismissed: (_) async {
                        setState(() => _hidden.add(n.id));
                        try {
                          await deps.notifications.dismiss(n.id);
                        } catch (e) {
                          if (!context.mounted) return;
                          setState(() {
                            _hidden.remove(n.id);
                            _versi[n.id] = (_versi[n.id] ?? 0) + 1;
                          });
                          showToast(context, errorMessage(e), error: true);
                        }
                      },
                      child: AppCard(
                        onTap: () async {
                          final target = notificationTarget(n, role);
                          try {
                            await deps.notifications.markRead(n.id);
                          } catch (_) {
                            // Gagal menandai dibaca tidak boleh menghalangi navigasi.
                          }
                          if (target != null && context.mounted) {
                            navPush(
                              context,
                              target.route,
                              arguments: target.args,
                            );
                          }
                        },
                        color: n.isUnread ? AppColors.card : AppColors.bg,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconBox(
                              style.icon,
                              size: 40,
                              fg: style.tone,
                              bg: style.tone.withValues(alpha: 0.12),
                            ),
                            const SizedBox(width: Gap.x12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          style: AppText.bodyMedium.semi,
                                        ),
                                      ),
                                      Text(
                                        waktuRelatif(n.createdAt, appNow()),
                                        style: AppText.caption,
                                      ),
                                      if (n.isUnread) ...[
                                        const SizedBox(width: 6),
                                        const CircleAvatar(
                                          radius: 4,
                                          backgroundColor: AppColors.danger,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    n.body,
                                    style: AppText.caption.copyWith(
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Tombol lonceng dengan titik merah bila ada notifikasi belum dibaca.
class BellButton extends StatefulWidget {
  const BellButton({super.key, required this.route});
  final String route;

  @override
  State<BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends State<BellButton> {
  bool _unread = false;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = deps.notifications.changes.listen((_) => _load());
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final l = await deps.notifications.mine();
      if (mounted) setState(() => _unread = l.any((n) => n.isUnread));
    } catch (_) {
      // Tanpa sesi: tidak ada titik.
    }
  }

  @override
  Widget build(BuildContext context) => CircleIconButton(
    icon: LucideIcons300.bell,
    tooltip: 'Notifikasi',
    badge: _unread,
    onPressed: () => navPush(context, widget.route),
  );
}

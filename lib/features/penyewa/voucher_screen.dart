import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/voucher.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';

/// Klaim kode voucher dan daftar voucher yang dimiliki.
class VoucherScreen extends StatefulWidget {
  const VoucherScreen({super.key});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  final _code = TextEditingController();

  /// Muat ulang daftar sesudah klaim (Realtime tidak memantau klaim).
  int _versi = 0;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    final ok = await runAction(
      context,
      () => deps.vouchers.claim(_code.text),
      done: 'Voucher ditambahkan.',
    );
    if (!ok || !mounted) return;
    setState(() {
      _code.clear();
      _versi++;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TopBar(title: 'Kode voucher'),
    body: ListView(
      padding: const EdgeInsets.all(Gap.x20),
      children: [
        LabeledField(
          label: 'Tukar kode',
          hint: 'Masukkan kode voucher',
          controller: _code,
          icon: LucideIcons300.ticket,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Gap.x12),
        FilledButton(
          onPressed: _code.text.trim().length < 3 ? null : _claim,
          child: const Text('Klaim'),
        ),
        const SizedBox(height: Gap.x24),
        Text('Voucher saya', style: AppText.h2),
        const SizedBox(height: Gap.x12),
        Live<List<VoucherClaim>>(
          key: ValueKey(_versi),
          load: deps.vouchers.mine,
          changes: [deps.vouchers.changes],
          builder: (context, list, _) => list.isEmpty
              ? Text('Belum ada voucher.', style: AppText.caption)
              : Column(
                  children: [
                    for (final c in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Gap.x8),
                        child: VoucherCard(claim: c),
                      ),
                  ],
                ),
        ),
      ],
    ),
  );
}

/// Satu voucher milik penyewa: potongan, status, dan masa berlakunya.
class VoucherCard extends StatelessWidget {
  const VoucherCard({super.key, required this.claim, this.onTap});
  final VoucherClaim claim;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final v = claim.voucher;
    final state = claim.state(appNow());
    final end = claim.expiresAt;
    final status = switch (state) {
      VoucherState.ready => 'Bisa dipakai',
      VoucherState.used => 'Dipakai di ${claim.bookingCode}',
      VoucherState.inactive => 'Sedang tidak aktif',
      VoucherState.notStarted => 'Belum mulai',
      VoucherState.expired => 'Kedaluwarsa',
    };
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(v.name, style: AppText.h3)),
              Text(
                status,
                style: AppText.label.tint(
                  state == VoucherState.ready
                      ? AppColors.success
                      : AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('${v.code} · ${v.benefit}', style: AppText.bodyMedium),
          if (v.minSpend != null)
            Text(
              'Minimum belanja ${rupiah(v.minSpend!)}',
              style: AppText.caption,
            ),
          if (v.newUsersOnly)
            Text('Khusus pengguna baru', style: AppText.caption),
          const SizedBox(height: 4),
          Text(
            v.startsAt == null
                ? 'Masa voucher: tanpa batas'
                : 'Masa voucher: ${tanggalJam(v.startsAt!)} – ${tanggalJam(v.endsAt!)}',
            style: AppText.caption,
          ),
          Text(
            end == null
                ? 'Bisa dipakai kapan saja'
                : 'Pakai sebelum ${tanggalJam(end)}',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}

/// Pilih voucher di checkout. Null = batal; [VoucherChoice.claim] null = lepas.
typedef VoucherChoice = ({VoucherClaim? claim});

Future<VoucherChoice?> pickVoucher(BuildContext context) =>
    showModalBottomSheet<VoucherChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x20),
          child: Live<List<VoucherClaim>>(
            load: deps.vouchers.mine,
            builder: (context, list, _) {
              final ready = [
                for (final c in list)
                  if (c.state(appNow()) == VoucherState.ready) c,
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Pilih voucher', style: AppText.h3),
                  const SizedBox(height: Gap.x12),
                  if (ready.isEmpty)
                    Text(
                      'Tidak ada voucher yang bisa dipakai. Klaim kode di Akun › Kode voucher.',
                      style: AppText.caption,
                    ),
                  for (final c in ready)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.x8),
                      child: VoucherCard(
                        claim: c,
                        onTap: () => Navigator.pop(context, (claim: c)),
                      ),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, (claim: null)),
                    child: const Text('Tanpa voucher'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

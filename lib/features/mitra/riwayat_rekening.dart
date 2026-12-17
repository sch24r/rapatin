import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../widgets/common.dart';
import 'partner_data.dart';

/// Satu kejadian di linimasa rekening pencairan mitra.
class KejadianRekening {
  const KejadianRekening(
    this.waktu,
    this.ikon,
    this.warna,
    this.judul,
    this.rinci,
  );
  final DateTime waktu;
  final IconData ikon;
  final Color warna;
  final String judul;
  final String rinci;
}

BankAccount _akun(String? bank, String? nomor, String? nama) => BankAccount(
  bank: bank ?? '—',
  accountNumber: nomor,
  accountName: nama ?? '—',
);

String _jenis(RecipientKind k) => switch (k) {
  RecipientKind.payout => 'pencairan',
  RecipientKind.refund => 'refund',
  RecipientKind.damages => 'ganti rugi',
};

/// Gabungkan tiga sumber jadi satu linimasa, terbaru dulu: penggantian oleh
/// mitra, koreksi oleh admin, dan rekening yang dipakai tiap pencairan.
List<KejadianRekening> susunRiwayatRekening({
  required List<PayoutAccountChange> ganti,
  required List<RecipientCorrection> koreksi,
  required List<Payout> payouts,
  required String? Function(String bookingId) kodeBooking,
}) {
  final out = <KejadianRekening>[
    for (final g in ganti)
      KejadianRekening(
        g.changedAt,
        LucideIcons300.repeat,
        AppColors.primary,
        g.lama == null ? 'Rekening pertama diisi' : 'Kamu mengganti rekening',
        g.lama == null
            ? g.baru.masked
            : '${g.lama!.masked}\n→ ${g.baru.masked}',
      ),
    for (final k in koreksi)
      KejadianRekening(
        k.createdAt,
        LucideIcons300.shieldCheck,
        AppColors.warning,
        'Admin mengoreksi rekening ${_jenis(k.kind)} ${kodeBooking(k.bookingId) ?? ''}'
            .trim(),
        '${_akun(k.oldBank, k.oldAccountNumber, k.oldAccountName).masked}\n'
        '→ ${_akun(k.newBank, k.newAccountNumber, k.newAccountName).masked}\n'
        'Alasan: ${k.reason}',
      ),
    for (final p in payouts)
      if (p.status != PayoutStatus.cancelled)
        KejadianRekening(
          p.paidAt ?? p.readyAt,
          LucideIcons300.wallet,
          p.status == PayoutStatus.paid
              ? AppColors.success
              : AppColors.textMuted,
          'Pencairan ${kodeBooking(p.bookingId) ?? ''}'.trim(),
          '${_akun(p.recipientBank, p.recipientAccountNumber, p.recipientAccountName).masked}'
          ' · ${p.status.label}',
        ),
  ];
  out.sort((a, b) => b.waktu.compareTo(a.waktu));
  return out;
}

/// Linimasa rekening pencairan di layar Rekening mitra.
class RiwayatRekeningMitra extends StatefulWidget {
  const RiwayatRekeningMitra({super.key});

  @override
  State<RiwayatRekeningMitra> createState() => _RiwayatRekeningMitraState();
}

class _RiwayatRekeningMitraState extends State<RiwayatRekeningMitra> {
  late Future<List<KejadianRekening>> _muat = _ambil();
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    // Pencairan, penggantian rekening, atau koreksi admin berubah: muat ulang.
    _sub = deps.payouts.changes.listen((_) {
      if (mounted) {
        setState(() {
          _muat = _ambil();
        });
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<List<KejadianRekening>> _ambil() async {
    final ganti = await deps.payouts.accountChanges();
    final koreksi = await deps.payouts.myCorrections();
    return susunRiwayatRekening(
      ganti: ganti,
      koreksi: koreksi,
      payouts: partnerData.payouts,
      kodeBooking: (id) => partnerData.byId(id)?.code,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<KejadianRekening>>(
      future: _muat,
      builder: (context, snap) {
        Widget isi;
        if (snap.hasError) {
          isi = AppCard(
            onTap: () => setState(() {
              _muat = _ambil();
            }),
            child: Text(
              '${errorMessage(snap.error!)} Ketuk untuk coba lagi.',
              style: AppText.caption.tint(AppColors.danger),
            ),
          );
        } else if (!snap.hasData) {
          isi = const Padding(
            padding: EdgeInsets.all(Gap.x16),
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (snap.data!.isEmpty) {
          isi = Text(
            'Belum ada riwayat. Penggantian rekening, koreksi admin, dan rekening tiap pencairan muncul di sini.',
            style: AppText.caption.muted,
          );
        } else {
          isi = Column(
            children: [
              for (final e in snap.data!)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.x8),
                  child: AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconBox(
                          e.ikon,
                          size: 40,
                          fg: e.warna,
                          bg: e.warna.withValues(alpha: 0.12),
                        ),
                        const SizedBox(width: Gap.x12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.judul, style: AppText.bodyMedium.semi),
                              const SizedBox(height: 2),
                              Text(tanggalJam(e.waktu), style: AppText.caption),
                              const SizedBox(height: 4),
                              Text(
                                e.rinci,
                                style: AppText.caption.copyWith(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: Gap.x24),
            Text('Riwayat rekening', style: AppText.h2),
            const SizedBox(height: Gap.x8),
            isi,
          ],
        );
      },
    );
  }
}

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/service_locator.dart';
import '../../core/evidence_picker.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/validators.dart';
import '../../data/repositories/repositories.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../widgets/bank_dropdown.dart';
import '../../widgets/common.dart';
import '../../widgets/kartu_laporan.dart';
import '../../widgets/live.dart';
import '../../widgets/payment_qr.dart';

/// Laporan mitra terhadap penyewa: penyewa menanggapi satu kali (24 jam), lalu
/// melihat keputusan admin. Bila diputuskan ganti rugi, penyewa membayarnya di sini.
class PartnerReportSection extends StatelessWidget {
  const PartnerReportSection({
    super.key,
    required this.view,
    required this.dispute,
  });
  final BookingView view;
  final Dispute dispute;

  @override
  Widget build(BuildContext context) {
    final d = dispute;
    final resolved = d.status == DisputeStatus.resolved;
    final responded = d.renterRespondedAt != null;
    final canRespond =
        !resolved && !responded && !appNow().isAfter(d.partnerDeadline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(
          tone: resolved ? BannerTone.warning : BannerTone.danger,
          icon: LucideIcons300.triangleAlert,
          title: resolved
              ? 'Laporan mitra diputuskan'
              : 'Mitra melaporkan masalah',
          message: resolved
              ? '${d.outcome?.label ?? '-'}${d.adminNote != null ? '\n${d.adminNote}' : ''}\nKeputusan bersifat final.'
              : 'Baca laporan dan buktinya di bawah.'
                    '${d.damagesRequested != null ? '\nMitra meminta ganti rugi ${rupiah(d.damagesRequested!)}.' : ''}\n'
                    '${responded
                        ? 'Tanggapanmu sudah dikirim; admin memutuskan setelahnya.'
                        : canRespond
                        ? 'Tanggapi satu kali sebelum ${tanggalJam(d.partnerDeadline)}.'
                        : 'Batas menanggapi sudah lewat; admin memutuskan dari bukti mitra.'}',
        ),
        const SizedBox(height: Gap.x8),
        KartuLaporan(dispute: d, viewer: UserRole.renter),
        if (canRespond) ...[
          const SizedBox(height: Gap.x8),
          FilledButton(
            onPressed: () => _tanggapi(context),
            child: const Text('Tanggapi laporan'),
          ),
        ],
        if (d.hasDamages) ...[
          const SizedBox(height: Gap.x12),
          _GantiRugi(view: view, dispute: d),
        ],
      ],
    );
  }

  Future<void> _tanggapi(BuildContext context) async {
    final r =
        await showModalBottomSheet<({String text, List<EvidenceFile> files})>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => const _TanggapanSheet(),
        );
    if (r == null || !context.mounted) return;
    await runAction(
      context,
      () => deps.bookings.respondDispute(dispute.id, r.text, r.files),
      done: 'Tanggapan terkirim. Admin memutuskan setelah ini.',
    );
  }
}

class _GantiRugi extends StatelessWidget {
  const _GantiRugi({required this.view, required this.dispute});
  final BookingView view;
  final Dispute dispute;

  @override
  Widget build(BuildContext context) {
    final d = dispute;
    final menunggu = view.damagesPayments.any(
      (p) => p.disputeId == d.id && p.status == PaymentStatus.pending,
    );
    final (tone, judul, pesan) = d.damagesWaivedAt != null
        ? (
            BannerTone.success,
            'Ganti rugi dibebaskan',
            'Admin membebaskan ganti rugi ini.',
          )
        : d.damagesRemaining <= 0
        ? (
            BannerTone.success,
            'Ganti rugi lunas',
            'Dana diteruskan admin ke mitra.',
          )
        : d.damagesOverdueAt != null
        ? (
            BannerTone.danger,
            'Ganti rugi menunggak',
            'Sisa ${rupiah(d.damagesRemaining)}. Kamu tak bisa booking baru sampai ini dibayar.',
          )
        : (
            BannerTone.warning,
            'Bayar ganti rugi ${rupiah(d.damagesRemaining)}',
            'Batas ${tanggalJam(d.damagesDueAt!)}. Lewat batas: 1 peringatan tambahan dan booking baru diblokir.',
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBanner(
          tone: tone,
          icon: LucideIcons300.banknote,
          title: judul,
          message: pesan,
        ),
        if (!d.damagesSettled) ...[
          const SizedBox(height: Gap.x8),
          if (menunggu)
            Text(
              'Bukti bayarmu sedang diperiksa admin.',
              style: AppText.caption,
              textAlign: TextAlign.center,
            )
          else
            FilledButton(
              onPressed: () => _bayar(context),
              child: const Text('Bayar ganti rugi'),
            ),
        ],
      ],
    );
  }

  Future<void> _bayar(BuildContext context) async {
    final r = await showModalBottomSheet<PaymentProofInput>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _BayarSheet(amount: dispute.damagesRemaining, disputeId: dispute.id),
    );
    if (r == null || !context.mounted) return;
    await runAction(
      context,
      () => deps.bookings.submitDamagesProof(dispute.id, r),
      done: 'Bukti terkirim. Admin menetapkan nominal yang masuk.',
    );
  }
}

class _TanggapanSheet extends StatefulWidget {
  const _TanggapanSheet();

  @override
  State<_TanggapanSheet> createState() => _TanggapanSheetState();
}

class _TanggapanSheetState extends State<_TanggapanSheet> {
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

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Tanggapi laporan mitra', style: AppText.h2),
          const SizedBox(height: Gap.x8),
          Text(
            'Kamu hanya bisa menanggapi satu kali. Tanggapan dan foto dibaca admin sebelum memutuskan.',
            style: AppText.body.muted,
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Versimu',
            hint: 'Jelaskan kejadiannya (min. 5 karakter)',
            controller: _text,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Gap.x16),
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
                label: const Text('Tambah foto (opsional)'),
                onPressed: _tambah,
              ),
            ],
          ),
          const SizedBox(height: Gap.x24),
          FilledButton(
            onPressed: _text.text.trim().length >= 5
                ? () => Navigator.pop(context, (
                    text: _text.text.trim(),
                    files: List.of(_files),
                  ))
                : null,
            child: const Text('Kirim tanggapan'),
          ),
        ],
      ),
    ),
  );
}

class _BayarSheet extends StatefulWidget {
  const _BayarSheet({required this.amount, required this.disputeId});
  final int amount;
  final String disputeId;

  @override
  State<_BayarSheet> createState() => _BayarSheetState();
}

class _BayarSheetState extends State<_BayarSheet> {
  final _nama = TextEditingController();
  String? _bank;
  EvidenceFile? _bukti;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _pilih() async {
    final f = await pickEvidence(context);
    if (f != null && mounted) setState(() => _bukti = f);
  }

  bool get _siap =>
      _bukti != null && _bank != null && Validators.accountNameOk(_nama.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bayar ganti rugi ${rupiah(widget.amount)}', style: AppText.h2),
          const SizedBox(height: Gap.x12),
          Center(
            child: PaymentQr(
              amount: widget.amount,
              disputeId: widget.disputeId,
            ),
          ),
          const SizedBox(height: Gap.x16),
          OutlinedButton.icon(
            onPressed: _pilih,
            icon: const Icon(LucideIcons300.imagePlus, size: 18),
            label: Text(
              _bukti == null ? 'Unggah bukti transfer' : _bukti!.name,
            ),
          ),
          const SizedBox(height: Gap.x16),
          BankDropdown(
            label: 'Dibayar dari',
            value: _bank,
            onChanged: (b) => setState(() => _bank = b),
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Nama pemilik rekening',
            hint: 'Sesuai nama di m-banking / e-wallet',
            controller: _nama,
            icon: LucideIcons300.user,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Gap.x24),
          FilledButton(
            onPressed: _siap
                ? () => Navigator.pop(
                    context,
                    PaymentProofInput(
                      bytes: _bukti!.bytes,
                      senderBank: _bank!,
                      senderAccountName: _nama.text.trim(),
                    ),
                  )
                : null,
            child: const Text('Kirim bukti bayar'),
          ),
        ],
      ),
    ),
  );
}

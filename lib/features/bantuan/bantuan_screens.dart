import '../../core/di/service_locator.dart';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../data/repositories/repositories.dart';
import '../../widgets/live.dart';
import '../../widgets/toast.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/policy/booking_policy.dart';
import '../../widgets/common.dart';

// ───────────────────────── Data bantuan ─────────────────────────

typedef _Faq = (String tanya, String jawab);

final _faqPenyewa = <_Faq>[
  (
    'Bagaimana cara membayar booking?',
    '${BookingPolicy.copy.paymentWindowPolicy} Bayar lewat QRIS dengan nominal tepat sampai 3 digit terakhir, lalu unggah bukti transfer beserta nama pemilik rekening pengirim di layar Pembayaran.',
  ),
  (
    'Kenapa nominalnya ada 3 digit unik?',
    'Kode unik membantu admin mencocokkan transfermu dengan booking. Kode ini mengurangi total, jadi kamu tidak membayar lebih.',
  ),
  (
    'Berapa lama verifikasi bukti bayar?',
    'Target ${BookingPolicy.adminVerifyTargetMinutes} menit pada jam kerja admin (${BookingPolicy.adminHoursLabel}). Status berubah jadi Lunas setelah terverifikasi dan kontak kafe terbuka.',
  ),
  (
    'Bukti bayar saya ditolak, harus apa?',
    'Unggah ulang bukti yang benar dalam ${BookingPolicy.reuploadWindowMinutes} menit (maksimal ${BookingPolicy.maxReuploads} kali). Bila tidak, booking kedaluwarsa dan slot dibuka kembali.',
  ),
  (
    'Bisakah saya membatalkan booking?',
    '${BookingPolicy.copy.cancelPolicy} ${BookingPolicy.copy.lateCancelPolicy} ${BookingPolicy.copy.refundPolicy}',
  ),
  (
    'Bagaimana jika mitra membatalkan atau terjadi force majeure?',
    BookingPolicy.copy.partnerCancelPolicy,
  ),
  ('Bisakah mengubah jadwal?', BookingPolicy.copy.reschedulePolicy),
  (
    'Ada masalah saat acara berlangsung, apa yang harus saya lakukan?',
    BookingPolicy.copy.disputePolicy,
  ),
  (
    'Bagaimana mengganti organisasi?',
    'Buka Akun → Organisasi, lalu pilih atau tambah organisasi. Organisasi aktif dipakai untuk booking berikutnya.',
  ),
];

final _faqMitra = <_Faq>[
  (
    'Berapa lama saya harus membalas booking masuk?',
    'Balas dalam ${BookingPolicy.partnerResponseBusinessMinutes} menit jam buka kafe (pengingat di menit ke-${BookingPolicy.partnerResponseReminderMinutes}). Bila diam, booking kedaluwarsa. Penyewa baru bisa membayar setelah kamu menerima booking.',
  ),
  ('Kapan dana booking dicairkan?', BookingPolicy.copy.payoutPolicy),
  (
    'Berapa potongan dari Rapatin?',
    'Fee flat Rp${BookingPolicy.partnerFee ~/ 1000}.000 per booking, dipotong dari pendapatan kotor (sewa ruang + minimum order).',
  ),
  (
    'Bagaimana menutup jam yang tidak tersedia?',
    'Buka tab Jadwal, lalu pakai Blokir slot agar jam itu tidak bisa dipesan penyewa.',
  ),
  (
    'Bagaimana mengubah rekening pencairan?',
    'Buka Akun → Rekening pencairan, lalu perbarui data bank atau e-wallet.',
  ),
];

const _saranPenyewa = [
  'Bukti bayar belum diverifikasi',
  'Cara membatalkan booking',
  'Mitra belum membalas',
];

const _saranMitra = [
  'Dana belum masuk',
  'Ubah rekening pencairan',
  'Penyewa tidak datang',
];

// ───────────────────────── Pusat bantuan ─────────────────────────

class BantuanScreen extends StatelessWidget {
  const BantuanScreen({super.key, required this.peran});
  final Peran peran;

  @override
  Widget build(BuildContext context) {
    final faq = peran == Peran.mitra ? _faqMitra : _faqPenyewa;
    return Scaffold(
      appBar: const TopBar(title: 'Bantuan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          AppCard(
            color: AppColors.primary,
            borderColor: AppColors.primary,
            padding: const EdgeInsets.all(Gap.x20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBox(
                  LucideIcons300.messageCircle,
                  bg: AppColors.accent,
                  fg: AppColors.text,
                ),
                const SizedBox(height: Gap.x12),
                Text(
                  'Chat admin Rapatin',
                  style: AppText.h2.tint(Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  peran == Peran.mitra
                      ? 'Tanya soal booking masuk, pencairan dana, atau data tempat.'
                      : 'Tanya soal pembayaran, verifikasi, refund, atau booking.',
                  style: AppText.body.tint(AppColors.primarySoft),
                ),
                const SizedBox(height: Gap.x16),
                FilledButton.icon(
                  onPressed: () =>
                      navPush(context, Routes.chatAdmin, arguments: peran),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.card,
                    foregroundColor: AppColors.primary,
                  ),
                  icon: const Icon(LucideIcons300.send, size: 18),
                  label: const Text('Mulai chat'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x24),
          Text('Pertanyaan umum', style: AppText.h2),
          const SizedBox(height: Gap.x12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < faq.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.border),
                  _FaqTile(tanya: faq[i].$1, jawab: faq[i].$2),
                ],
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          Text(
            'Jawabanmu belum ada di sini? Chat admin, kami bantu langsung.',
            style: AppText.caption.copyWith(fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.tanya, required this.jawab});
  final String tanya;
  final String jawab;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: Gap.x16),
        childrenPadding: const EdgeInsets.fromLTRB(
          Gap.x16,
          0,
          Gap.x16,
          Gap.x16,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.textMuted,
        title: Text(tanya, style: AppText.bodyMedium.semi),
        children: [Text(jawab, style: AppText.body.muted)],
      ),
    );
  }
}

// ───────────────────────── Chat admin ─────────────────────────

class ChatAdminScreen extends StatefulWidget {
  const ChatAdminScreen({super.key, required this.peran});
  final Peran peran;

  @override
  State<ChatAdminScreen> createState() => _ChatAdminScreenState();
}

class _ChatAdminScreenState extends State<ChatAdminScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _mengirim = false;
  String? _terbaca;
  int _jumlahTampil = 0;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _gulirKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _kirim(SupportThread? thread, [String? teks]) async {
    final t = (teks ?? _input.text).trim();
    if (t.isEmpty || _mengirim) return;
    setState(() => _mengirim = true);
    try {
      if (thread == null) {
        await deps.support.open(
          subject: teks ?? (t.length > 60 ? t.substring(0, 60) : t),
          body: t,
        );
      } else {
        await deps.support.send(thread.id, t);
      }
      // Chip saran tidak menghapus draf yang sedang diketik.
      if (teks == null) _input.clear();
      _gulirKeBawah();
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  /// Tandai balasan admin terbaca sekali per perubahan jumlah pesan.
  void _tandaiTerbaca(SupportThread t) {
    if (t.unreadForUser == 0) return;
    final kunci = '${t.id}:${t.messages.length}';
    if (_terbaca == kunci) return;
    _terbaca = kunci;
    deps.support.markRead(t.id).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final saran = widget.peran == Peran.mitra ? _saranMitra : _saranPenyewa;
    return Live<List<SupportThread>>(
      load: deps.support.mine,
      changes: [deps.support.changes],
      builder: (context, threads, _) {
        final thread = threads.isEmpty ? null : threads.first;
        if (thread != null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _tandaiTerbaca(thread),
          );
          if (thread.messages.length != _jumlahTampil) {
            _jumlahTampil = thread.messages.length;
            _gulirKeBawah();
          }
        }
        return Scaffold(
          appBar: const TopBar(title: 'Chat admin'),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    Gap.x16,
                    Gap.x8,
                    Gap.x16,
                    Gap.x16,
                  ),
                  children: [
                    _Gelembung(
                      teks: 'Halo, ada yang bisa kami bantu? Ceritakan kendalamu, sertakan kode booking bila ada.',
                      dariSaya: false,
                      waktu: null,
                    ),
                    if (thread != null)
                      for (final m in thread.messages)
                        _Gelembung(
                          teks: m.body,
                          dariSaya: !m.fromAdmin,
                          waktu: m.createdAt,
                        ),
                  ],
                ),
              ),
              // Scrollbar memakai padding sistem (gesture bar) dari MediaQuery,
              // jadi tanpa removePadding ia naik dan menimpa chip.
              MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(
                    Gap.x16,
                    0,
                    Gap.x16,
                    Gap.x12,
                  ),
                  child: Row(
                    children: [
                      for (final s in saran)
                        Padding(
                          padding: const EdgeInsets.only(right: Gap.x8),
                          child: ActionChip(
                            onPressed: () => _kirim(thread, s),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: Text(s, style: AppText.label),
                            backgroundColor: AppColors.surfaceMuted,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.card,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.x16,
                      Gap.x8,
                      Gap.x8,
                      Gap.x8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _kirim(thread),
                            decoration: InputDecoration(
                              hintText: 'Tulis pesan…',
                              fillColor: AppColors.surfaceMuted,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: Radii.mdAll,
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: Gap.x8),
                        IconButton.filled(
                          tooltip: 'Kirim',
                          onPressed: _mengirim ? null : () => _kirim(thread),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(LucideIcons300.send, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Gelembung extends StatelessWidget {
  const _Gelembung({
    required this.teks,
    required this.dariSaya,
    required this.waktu,
  });
  final String teks;
  final bool dariSaya;
  final DateTime? waktu;

  @override
  Widget build(BuildContext context) {
    final saya = dariSaya;
    final w = waktu;
    return Align(
      alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: Gap.x8),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: saya ? AppColors.primary : AppColors.card,
            border: saya ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(Radii.md),
              topRight: const Radius.circular(Radii.md),
              bottomLeft: Radius.circular(saya ? Radii.md : 4),
              bottomRight: Radius.circular(saya ? 4 : Radii.md),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  teks,
                  style: AppText.body.tint(
                    saya ? AppColors.onPrimary : AppColors.text,
                  ),
                ),
              ),
              if (w != null) ...[
                const SizedBox(height: 2),
                Text(
                  jamMenit(w),
                  style: AppText.caption.copyWith(
                    fontSize: 11,
                    color: saya ? AppColors.primarySoft : AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

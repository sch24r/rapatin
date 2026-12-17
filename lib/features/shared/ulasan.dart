import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/venue.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';

/// Bintang 1–5 (terisi sesuai [value]).
class BarisBintang extends StatelessWidget {
  const BarisBintang(this.value, {super.key, this.size = 16});
  final int value;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value dari 5 bintang',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i <= value ? AppColors.accent : AppColors.neutral,
          ),
      ],
    ),
  );
}

/// Satu ulasan publik beserta balasan mitra. [onBalas] hanya diisi di sisi mitra.
class KartuUlasan extends StatelessWidget {
  const KartuUlasan({
    super.key,
    required this.ulasan,
    this.onBalas,
    this.onLapor,
  });
  final VenueReview ulasan;
  final VoidCallback? onBalas;

  /// Hanya sisi mitra: laporkan ulasan yang melanggar ke admin.
  final VoidCallback? onLapor;

  @override
  Widget build(BuildContext context) {
    final u = ulasan;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(u.reviewerName, style: AppText.h3)),
              Text(tanggalPendek(u.createdAt), style: AppText.caption.muted),
            ],
          ),
          const SizedBox(height: 4),
          BarisBintang(u.value),
          if (u.comment != null) ...[
            const SizedBox(height: Gap.x8),
            Text(u.comment!, style: AppText.body),
          ],
          if (u.labels.isNotEmpty) ...[
            const SizedBox(height: Gap.x8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final l in u.labels) PillChip(label: l)],
            ),
          ],
          if (u.reply != null) ...[
            const SizedBox(height: Gap.x12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Gap.x12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balasan pemilik tempat'
                    '${u.repliedAt == null ? '' : ' · ${tanggalPendek(u.repliedAt!)}'}',
                    style: AppText.caption.muted,
                  ),
                  const SizedBox(height: 4),
                  Text(u.reply!, style: AppText.body),
                ],
              ),
            ),
          ],
          if (onBalas != null || onLapor != null) ...[
            const SizedBox(height: Gap.x8),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (onLapor != null)
                  TextButton.icon(
                    onPressed: onLapor,
                    icon: const Icon(LucideIcons300.flag, size: 16),
                    label: const Text('Laporkan'),
                  ),
                if (onBalas != null)
                  TextButton.icon(
                    onPressed: onBalas,
                    icon: const Icon(LucideIcons300.reply, size: 16),
                    label: Text(u.reply == null ? 'Balas' : 'Ubah balasan'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Cuplikan 3 ulasan terbaru di halaman tempat + tombol "Lihat semua".
class UlasanSection extends StatefulWidget {
  const UlasanSection({super.key, required this.venue});
  final Venue venue;

  @override
  State<UlasanSection> createState() => _UlasanSectionState();
}

class _UlasanSectionState extends State<UlasanSection> {
  Venue get venue => widget.venue;
  late Future<List<VenueReview>> _f = _ambil();
  StreamSubscription<void>? _sub;

  Future<List<VenueReview>> _ambil() => deps.venues.reviews(venue.id, limit: 3);

  @override
  void initState() {
    super.initState();
    // Ulasan baru/balasan mitra (tabel ratings ikut di sinyal booking).
    _sub = deps.bookings.changes.listen((_) {
      if (mounted) {
        setState(() {
          _f = _ambil();
        });
      }
    });
  }

  @override
  void didUpdateWidget(UlasanSection old) {
    super.didUpdateWidget(old);
    if (old.venue.id != venue.id) _f = _ambil();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (venue.ratingCount == 0) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Ulasan panitia',
          action: 'Lihat semua',
          onAction: () => navPush(context, Routes.ulasan, arguments: venue.id),
        ),
        const SizedBox(height: Gap.x12),
        FutureBuilder<List<VenueReview>>(
          future: _f,
          builder: (context, snap) {
            final list = snap.data;
            if (list == null) {
              return snap.hasError
                  ? Text(errorMessage(snap.error!), style: AppText.caption)
                  : const Center(child: CircularProgressIndicator());
            }
            if (list.isEmpty) {
              return Text('Belum ada ulasan.', style: AppText.caption.muted);
            }
            return Column(
              children: [
                for (final u in list) ...[
                  KartuUlasan(ulasan: u),
                  const SizedBox(height: Gap.x8),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: Gap.x16),
      ],
    );
  }
}

/// Daftar semua ulasan satu tempat (halaman demi halaman). Dengan [bisaBalas]
/// (sisi mitra) tiap kartu punya tombol balas.
class UlasanTempatScreen extends StatefulWidget {
  const UlasanTempatScreen({
    super.key,
    required this.venueId,
    this.bisaBalas = false,
  });
  final String venueId;
  final bool bisaBalas;

  @override
  State<UlasanTempatScreen> createState() => _UlasanTempatScreenState();
}

class _UlasanTempatScreenState extends State<UlasanTempatScreen> {
  static const _halaman = 20;
  final _daftar = <VenueReview>[];
  bool _memuat = true;
  bool _habis = false;
  Object? _galat;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _muat(ulang: true);
    _sub = deps.bookings.changes.listen((_) => _muat(ulang: true, diam: true));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool ulang = false, bool diam = false}) async {
    if (!mounted) return;
    if (!diam) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }
    try {
      final ambil = ulang ? _daftar.length.clamp(_halaman, 1 << 20) : _halaman;
      final hasil = await deps.venues.reviews(
        widget.venueId,
        limit: ambil,
        offset: ulang ? 0 : _daftar.length,
      );
      if (!mounted) return;
      setState(() {
        if (ulang) _daftar.clear();
        _daftar.addAll(hasil);
        _habis = hasil.length < ambil;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = e;
        _memuat = false;
      });
    }
  }

  Future<void> _balas(VenueReview u) async {
    final teks = await showBalasUlasan(context, u);
    if (teks == null || !mounted) return;
    final ok = await runAction(
      context,
      () => deps.venues.replyReview(u.bookingId, teks),
      done: teks.isEmpty ? 'Balasan dihapus.' : 'Balasan terkirim.',
    );
    if (ok && mounted) await _muat(ulang: true);
  }

  /// Laporan ulasan masuk ke kotak bantuan admin sebagai percakapan baru.
  /// Ulasan tidak dihapus mitra; admin yang menindaklanjuti.
  Future<void> _lapor(VenueReview u) async {
    final alasan = await showLaporUlasan(context, u);
    if (alasan == null || !mounted) return;
    final body =
        'Mitra melaporkan ulasan yang dinilai melanggar.\n'
        'ID booking: ${u.bookingId}\n'
        'ID tempat: ${widget.venueId}\n'
        'Penulis: ${u.reviewerName} · ${u.value}/5 · ${tanggalPendek(u.createdAt)}\n'
        'Isi ulasan: ${u.comment ?? '(tanpa teks)'}\n\n'
        'Alasan: $alasan\n'
        '(Admin: tinjau di halaman Ulasan, cari ID booking di atas.)';
    await runAction(context, () async {
      // Masuk ke percakapan yang sudah ada supaya chat sebelumnya tidak
      // "hilang" dari layar Chat admin (yang menampilkan satu percakapan).
      final threads = await deps.support.mine();
      if (threads.isEmpty) {
        await deps.support.open(
          subject: 'Laporan ulasan · ${u.reviewerName}',
          body: body,
        );
      } else {
        await deps.support.send(threads.first.id, body);
      }
    }, done: 'Laporan terkirim ke admin. Pantau di Bantuan.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Ulasan'),
      body: _daftar.isEmpty
          ? Center(
              child: _memuat
                  ? const CircularProgressIndicator()
                  : _galat != null
                  ? Text(errorMessage(_galat!), style: AppText.body)
                  : const EmptyState(
                      icon: LucideIcons300.star,
                      title: 'Belum ada ulasan',
                      message: 'Ulasan muncul setelah penyewa menilai booking yang selesai.',
                    ),
            )
          : RefreshIndicator(
              onRefresh: () => _muat(ulang: true),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Gap.x16,
                  Gap.x8,
                  Gap.x16,
                  Gap.x24,
                ),
                children: [
                  for (final u in _daftar) ...[
                    KartuUlasan(
                      ulasan: u,
                      onBalas: widget.bisaBalas ? () => _balas(u) : null,
                      onLapor: widget.bisaBalas ? () => _lapor(u) : null,
                    ),
                    const SizedBox(height: Gap.x8),
                  ],
                  if (!_habis)
                    OutlinedButton(
                      onPressed: _memuat ? null : () => _muat(),
                      child: const Text('Muat lebih banyak'),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Lembar balasan. Mengembalikan teks balasan (kosong = hapus balasan) atau
/// null bila dibatalkan.
Future<String?> showBalasUlasan(BuildContext context, VenueReview u) {
  final c = TextEditingController(text: u.reply ?? '');
  String? galat;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    // Galat tampil di kolom (SnackBar di belakang sheet tidak terlihat).
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          Gap.x16,
          0,
          Gap.x16,
          MediaQuery.viewInsetsOf(ctx).bottom + Gap.x16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Balas ulasan ${u.reviewerName}', style: AppText.h2),
            const SizedBox(height: Gap.x8),
            if (u.comment != null)
              Text(u.comment!, style: AppText.body.muted, maxLines: 3),
            const SizedBox(height: Gap.x12),
            LabeledField(
              label: 'Balasan (maks. 500 karakter)',
              hint: 'Terima kasih sudah memakai tempat kami',
              controller: c,
              maxLines: 4,
              errorText: galat,
            ),
            const SizedBox(height: Gap.x12),
            Row(
              children: [
                if (u.reply != null)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, ''),
                    child: const Text('Hapus balasan'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    final t = c.text.trim();
                    if (t.isEmpty || t.length > 500) {
                      setSheet(() => galat = 'Tulis balasan 1–500 karakter.');
                      return;
                    }
                    Navigator.pop(ctx, t);
                  },
                  child: const Text('Kirim'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Lembar alasan laporan. Mengembalikan alasan atau null bila dibatalkan.
Future<String?> showLaporUlasan(BuildContext context, VenueReview u) {
  final c = TextEditingController();
  String? galat;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          Gap.x16,
          0,
          Gap.x16,
          MediaQuery.viewInsetsOf(ctx).bottom + Gap.x16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Laporkan ulasan', style: AppText.h2),
            const SizedBox(height: Gap.x8),
            Text(
              'Ulasan tidak dihapus otomatis. Admin Rapatin meninjau laporanmu lewat Bantuan.',
              style: AppText.caption,
            ),
            const SizedBox(height: Gap.x12),
            LabeledField(
              label: 'Alasan',
              hint: 'Mis. ulasan berisi kata kasar atau bukan penyewa kami',
              controller: c,
              maxLines: 3,
              errorText: galat,
            ),
            const SizedBox(height: Gap.x12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () {
                  final t = c.text.trim();
                  if (t.length < 10) {
                    setSheet(
                      () => galat = 'Jelaskan alasannya (minimal 10 karakter).',
                    );
                    return;
                  }
                  Navigator.pop(ctx, t);
                },
                child: const Text('Kirim laporan'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

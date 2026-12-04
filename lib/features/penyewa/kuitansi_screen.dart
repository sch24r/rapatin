import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/bagikan.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/dummy_data.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// 15b · Kuitansi pembayaran booking yang sudah lunas. Bisa dibagikan
/// sebagai gambar (untuk laporan pertanggungjawaban dana panitia).
class KuitansiScreen extends StatefulWidget {
  const KuitansiScreen({super.key, required this.booking, required this.lunas});

  final Booking booking;

  /// Waktu admin memverifikasi pembayaran.
  final DateTime lunas;

  @override
  State<KuitansiScreen> createState() => _KuitansiScreenState();
}

class _KuitansiScreenState extends State<KuitansiScreen> {
  final _kertas = GlobalKey();
  bool _menyiapkan = false;

  Future<void> _bagikan() async {
    if (_menyiapkan) return;
    setState(() => _menyiapkan = true);
    try {
      final boundary =
          _kertas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final gambar = await boundary.toImage(pixelRatio: 3);
      final png = await gambar.toByteData(format: ui.ImageByteFormat.png);
      gambar.dispose();
      if (png == null || !mounted) return;
      final b = widget.booking;
      await bagikanBerkas(
        context,
        data: png.buffer.asUint8List(),
        nama: 'Kuitansi-${b.kode}.png',
        mimeType: 'image/png',
        teks: 'Kuitansi Rapatin ${b.kode} · ${b.venue.nama}',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kuitansi gagal disiapkan. Coba lagi.')),
        );
    } finally {
      if (mounted) setState(() => _menyiapkan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Kuitansi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          RepaintBoundary(
            key: _kertas,
            child: _Kertas(
              booking: widget.booking,
              lunas: widget.lunas,
              penyewa: profilPenyewa.value.nama,
            ),
          ),
          const SizedBox(height: Gap.x16),
          const InfoBanner(
            message: 'Simpan kuitansi ini untuk laporan pertanggungjawaban dana kegiatan.',
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton.icon(
          onPressed: _menyiapkan ? null : _bagikan,
          icon: _menyiapkan
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onPrimary,
                  ),
                )
              : const Icon(LucideIcons300.share2, size: 18),
          label: const Text('Bagikan kuitansi'),
        ),
      ),
    );
  }
}

/// Lembar kuitansi. Latar penuh (bukan transparan) supaya gambar hasil
/// bagikan tetap rapi di galeri atau chat.
class _Kertas extends StatelessWidget {
  const _Kertas({
    required this.booking,
    required this.lunas,
    required this.penyewa,
  });

  final Booking booking;
  final DateTime lunas;
  final String penyewa;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final garis = Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: Gap.x12),
      color: AppColors.paperLine,
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: AppColors.paperLine),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Image.asset(Brand.logo, width: 28, height: 28),
              const SizedBox(width: Gap.x8),
              Expanded(
                child: Text(
                  'RAPATIN',
                  style: AppText.h3.copyWith(letterSpacing: 2),
                ),
              ),
              Text('KUITANSI', style: AppText.monoLabel),
            ],
          ),
          const SizedBox(height: Gap.x16),
          _Baris('No. kuitansi', 'KW-${b.kode}', mono: true),
          _Baris(
            'Tanggal bayar',
            '${tanggalPendek(lunas)} ${lunas.year} · ${jamMenit(lunas)}',
          ),
          _Baris('Diterima dari', '$penyewa\n${b.organisasi}'),
          garis,
          Text('Untuk pembayaran', style: AppText.caption.muted),
          const SizedBox(height: 4),
          Text(
            '${b.venue.nama} · ${b.room.nama}',
            style: AppText.bodyMedium.semi,
          ),
          const SizedBox(height: 2),
          Text(b.acara, style: AppText.caption.muted),
          Text(
            '${tanggalPendek(b.tanggal)} · '
            '${jam(b.jamMulai)}–${jam(b.jamSelesai)} · ${b.orang} orang',
            style: AppText.caption.muted,
          ),
          garis,
          PriceRow(
            'Sewa ruang · ${b.durasi} jam',
            b.sewa == 0 ? 'Gratis' : rupiah(b.sewa),
          ),
          PriceRow('Min. order · ${b.orang} orang', rupiah(b.minOrder)),
          if (b.diskon > 0)
            PriceRow('Diskon jam sepi', '−${rupiah(b.diskon)}', discount: true),
          PriceRow('Biaya layanan', rupiah(Booking.biayaLayanan)),
          PriceRow('Kode unik', '−${rupiah(b.kodeUnik)}', discount: true),
          garis,
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total dibayar', style: AppText.caption.muted),
                    const SizedBox(height: 2),
                    Text(rupiah(b.total), style: AppText.h1),
                    const SizedBox(height: 2),
                    Text('QRIS Rapatin', style: AppText.caption.muted),
                  ],
                ),
              ),
              Transform.rotate(
                angle: -0.08,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.success, width: 2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'LUNAS',
                    style: AppText.monoLabel.copyWith(
                      color: AppColors.success,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.x16),
          Text(
            'Diverifikasi admin Rapatin. Kuitansi ini sah tanpa tanda tangan.',
            style: AppText.caption.muted,
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.nilai, {this.mono = false});

  final String label;
  final String nilai;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 104, child: Text(label, style: AppText.body.muted)),
          Expanded(
            child: Text(
              nilai,
              textAlign: TextAlign.right,
              style: mono ? AppText.monoCode : AppText.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

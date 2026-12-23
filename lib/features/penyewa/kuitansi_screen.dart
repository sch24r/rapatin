import 'dart:ui' as ui;

import '../../widgets/merchant_text.dart';
import '../../widgets/toast.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/image_saver.dart';
import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/di/service_locator.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../widgets/live.dart';
import '../../widgets/status_style.dart';
import '../../widgets/common.dart';

/// 15b · Kuitansi pembayaran booking yang sudah lunas. Bisa dibagikan
/// sebagai gambar (untuk laporan pertanggungjawaban dana panitia).
class KuitansiScreen extends StatefulWidget {
  const KuitansiScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<KuitansiScreen> createState() => _KuitansiScreenState();
}

class _KuitansiScreenState extends State<KuitansiScreen> {
  final _kertas = GlobalKey();
  BookingView? _view;
  bool _menyiapkan = false;

  Future<void> _aksi({required bool bagikan}) async {
    if (_menyiapkan) return;
    setState(() => _menyiapkan = true);
    try {
      final boundary =
          _kertas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final gambar = await boundary.toImage(pixelRatio: 3);
      final png = await gambar.toByteData(format: ui.ImageByteFormat.png);
      gambar.dispose();
      if (png == null || !mounted) return;
      final b = _view!;
      final data = png.buffer.asUint8List();
      final nama = 'Kuitansi-${b.code}.png';
      if (bagikan) {
        await bagikanGambar(
          context,
          data: data,
          nama: nama,
          teks: 'Kuitansi Rapatin ${b.code} · ${b.venue.name}',
        );
      } else {
        await simpanBerkas(context, data: data, nama: nama);
      }
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'Kuitansi gagal disiapkan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _menyiapkan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Live<BookingView>(
      load: () => deps.bookings.byId(widget.bookingId),
      changes: [deps.bookings.changes],
      builder: (context, v, _) {
        // Sama dengan syarat tombol Kuitansi di detail booking: hanya booking
        // yang pernah lunas (bukan menunggu bayar/dibayar sebagian/batal).
        if (v.booking.paidAt == null || v.status == BookingStatus.cancelled) {
          return Scaffold(
            appBar: const TopBar(title: 'Kuitansi'),
            body: Padding(
              padding: const EdgeInsets.all(Gap.x16),
              child: InfoBanner(
                tone: BannerTone.warning,
                title: 'Kuitansi belum tersedia',
                message:
                    'Kuitansi terbit setelah pembayaran ${v.code} lunas. Status sekarang: ${StatusStyle.ofView(v).label}.',
              ),
            ),
          );
        }
        _view = v;
        return _scaffold(context, v);
      },
    );
  }

  Widget _scaffold(BuildContext context, BookingView v) {
    return Scaffold(
      appBar: const TopBar(title: 'Kuitansi'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          RepaintBoundary(
            key: _kertas,
            child: _Kertas(
              booking: v,
              lunas: v.booking.paidAt ?? v.booking.createdAt,
              penyewa: v.renterName,
            ),
          ),
          const SizedBox(height: Gap.x16),
          const InfoBanner(
            message: 'Simpan kuitansi ini untuk laporan pertanggungjawaban dana kegiatan.',
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _menyiapkan ? null : () => _aksi(bagikan: false),
                icon: const Icon(LucideIcons300.download, size: 18),
                label: const Text('Simpan'),
              ),
            ),
            if (!kIsWeb) ...[
              const SizedBox(width: Gap.x12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _menyiapkan ? null : () => _aksi(bagikan: true),
                  icon: const Icon(LucideIcons300.share2, size: 18),
                  label: const Text('Bagikan'),
                ),
              ),
            ],
          ],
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

  final BookingView booking;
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
          _Baris('No. kuitansi', 'KW-${b.code}', mono: true),
          _Baris(
            'Tanggal bayar',
            '${tanggalPendek(lunas)} ${lunas.year} · ${jamMenit(lunas)}',
          ),
          _Baris('Diterima dari', '$penyewa\n${b.organizationName}'),
          garis,
          Text('Untuk pembayaran', style: AppText.caption.muted),
          const SizedBox(height: 4),
          Text(
            '${b.venue.name} · ${b.room.name}',
            style: AppText.bodyMedium.semi,
          ),
          const SizedBox(height: 2),
          Text(b.booking.eventName, style: AppText.caption.muted),
          Text(
            '${tanggalPendek(b.booking.startsAt)} · '
            '${jamRentang(b.booking.startsAt, b.booking.endsAt)} · ${b.booking.guestCount} orang',
            style: AppText.caption.muted,
          ),
          garis,
          PriceRow(
            'Sewa ruang · ${b.booking.durationHours == b.booking.durationHours.roundToDouble() ? b.booking.durationHours.round() : b.booking.durationHours.toStringAsFixed(1)} jam',
            b.booking.roomFee == 0 ? 'Gratis' : rupiah(b.booking.roomFee),
          ),
          PriceRow(
            'Min. order · ${b.booking.guestCount} orang',
            rupiah(b.booking.minOrderTotal),
          ),
          if (b.booking.discount > 0)
            PriceRow(
              'Diskon jam sepi',
              '−${rupiah(b.booking.discount)}',
              discount: true,
            ),
          if (b.booking.voucherDiscount > 0)
            PriceRow(
              'Voucher',
              '−${rupiah(b.booking.voucherDiscount)}',
              discount: true,
            ),
          PriceRow('Biaya layanan', rupiah(b.booking.serviceFee)),
          if (b.booking.uniqueCode > 0)
            PriceRow(
              'Kode unik',
              '−${rupiah(b.booking.uniqueCode)}',
              discount: true,
            ),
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
                    Text(rupiah(b.booking.totalAmount), style: AppText.h1),
                    const SizedBox(height: 2),
                    MerchantText(
                      style: AppText.caption.muted,
                      bookingId: b.booking.id,
                    ),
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

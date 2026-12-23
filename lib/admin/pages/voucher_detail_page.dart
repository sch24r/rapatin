import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../domain/booking.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';
import 'voucher_page.dart' show untungRugi;

enum _Status {
  belum('Belum dipakai'),
  menunggu('Belum lunas'),
  terpakai('Terpakai');

  const _Status(this.label);
  final String label;

  static _Status dari(BookingView? b) => b == null
      ? belum
      : b.booking.paidAt == null
      ? menunggu
      : terpakai;
}

typedef _Baris = ({String nama, DateTime? diklaim, BookingView? booking});

/// Pemakaian satu voucher: satu baris per penyewa.
class VoucherDetailPage extends StatefulWidget {
  const VoucherDetailPage({super.key, required this.id});
  final String id;

  @override
  State<VoucherDetailPage> createState() => _VoucherDetailPageState();
}

class _VoucherDetailPageState extends State<VoucherDetailPage> {
  static const _kolom = [
    Kolom('Penyewa', flex: 3),
    Kolom('Diklaim', flex: 3),
    Kolom('Status', flex: 2),
    Kolom('Booking', flex: 2),
    Kolom('Potongan', flex: 2, kanan: true),
  ];

  var _cari = '';
  _Status? _filter;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final v = store.vouchers.where((v) => v.id == widget.id).firstOrNull;
    final kembali = GhostButton(
      label: 'Semua voucher',
      icon: LucideIcons300.arrowLeft,
      onPressed: () => context.go('/voucher'),
    );
    if (v == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const KosongState(
            icon: LucideIcons300.ticket,
            judul: 'Voucher tidak ditemukan',
            pesan: 'Mungkin sudah dihapus.',
          ),
          kembali,
        ],
      );
    }

    final klaim = store.klaimVoucher(v);
    final booking = store.bookingVoucher(v);
    final dariPenyewa = {for (final b in booking) b.booking.renterId: b};
    final semua = <_Baris>[
      for (final c in klaim)
        (
          nama: store.namaPengguna(c.userId),
          diklaim: c.claimedAt,
          booking: dariPenyewa.remove(c.userId),
        ),
      // Akun terhapus: klaimnya ikut hilang, booking-nya tetap ada.
      for (final b in dariPenyewa.values)
        (nama: b.renterName, diklaim: null, booking: b),
    ];
    final q = _cari.trim().toLowerCase();
    final tampil = [
      for (final r in semua)
        if ((_filter == null || _Status.dari(r.booking) == _filter) &&
            (q.isEmpty || r.nama.toLowerCase().contains(q)))
          r,
    ];
    final hasil = store.hasilVoucher(v);
    final terpakai = booking.where((b) => b.booking.paidAt != null).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: v.name,
            subtitle:
                '${v.code} · ${v.benefit} · ${v.active ? 'Aktif' : 'Mati'}',
            actions: [kembali],
          ),
          BarisRingkas(
            kartu: [
              KartuRingkas(
                LucideIcons300.users,
                v.quota == null
                    ? '${klaim.length}'
                    : '${klaim.length}/${v.quota}',
                'Klaim',
              ),
              KartuRingkas(LucideIcons300.ticketCheck, '$terpakai', 'Terpakai'),
              KartuRingkas(
                LucideIcons300.wallet,
                terpakai == 0 ? '–' : untungRugi(hasil),
                'Hasil Rapatin',
                bahaya: hasil < 0,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    SegmenPil<_Status?>(
                      pilihan: [
                        (null, 'Semua'),
                        for (final s in _Status.values) (s, s.label),
                      ],
                      nilai: _filter,
                      onChanged: (x) => setState(() => _filter = x),
                    ),
                    SizedBox(
                      width: 280,
                      child: TextField(
                        onChanged: (x) => setState(() => _cari = x),
                        decoration: const InputDecoration(
                          hintText: 'Cari penyewa',
                          prefixIcon: Icon(LucideIcons300.search, size: 16),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (tampil.isEmpty)
                  KosongState(
                    icon: LucideIcons300.users,
                    judul: semua.isEmpty
                        ? 'Belum ada yang klaim'
                        : 'Tidak ada yang cocok',
                    pesan: semua.isEmpty
                        ? 'Bagikan kode ${v.code} ke penyewa.'
                        : 'Ubah pencarian atau saringan.',
                  )
                else
                  TabelGeser(
                    minimum: 720,
                    child: Column(
                      children: [
                        const TabelHeader(kolom: _kolom),
                        for (final r in tampil) _baris(context, r),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _baris(BuildContext context, _Baris r) {
    final b = r.booking;
    Text teks(String t) => Text(t, style: AdminText.body);
    return TabelBaris(
      kolom: _kolom,
      onTap: b == null ? null : () => context.go('/booking?kode=${b.code}'),
      sel: [
        Text(r.nama, style: AdminText.tableStrong),
        teks(r.diklaim == null ? '–' : tanggalJam(r.diklaim!)),
        teks(_Status.dari(b).label),
        b == null ? teks('–') : Text(b.code, style: AdminText.mono),
        teks(b == null ? '–' : rupiah(b.booking.voucherDiscount)),
      ],
    );
  }
}

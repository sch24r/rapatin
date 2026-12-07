import 'package:flutter/material.dart';

import '../../widgets/pickers.dart';

import '../../core/validators.dart';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../admin_data.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

/// Force majeure massal: batalkan semua booking lunas di satu tempat pada
/// satu tanggal. Refund 100% (termasuk biaya layanan), tanpa penalti mitra.
class ForceMajeurePage extends StatefulWidget {
  const ForceMajeurePage({super.key});

  @override
  State<ForceMajeurePage> createState() => _ForceMajeurePageState();
}

class _ForceMajeurePageState extends State<ForceMajeurePage> {
  String? _venueId;
  DateTime? _tanggal;
  final _alasan = TextEditingController();
  bool _jalan = false;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  bool _sama(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<BookingView> _terdampak(AdminStore s) {
    final t = _tanggal;
    final v = _venueId;
    if (t == null || v == null) return const [];
    return [
      for (final b in s.bookings)
        if (b.venue.id == v &&
            b.status == BookingStatus.paid &&
            _sama(b.startsAt, t))
          b,
    ];
  }

  Future<void> _pilihTanggal(DateTime sekarang) async {
    final t = await pickDate(
      context,
      initial: _tanggal ?? sekarang,
      first: DateUtils.dateOnly(sekarang).subtract(const Duration(days: 1)),
      help: 'Tanggal acara',
    );
    if (t != null) setState(() => _tanggal = t);
  }

  Future<void> _jalankan(AdminStore store, List<BookingView> daftar) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Batalkan ${daftar.length} booking?',
          style: AdminText.panelTitle,
        ),
        content: Text(
          'Semua penyewa mendapat refund 100% dan mitra tidak dikenai penalti. '
          'Tindakan ini tidak dapat dibatalkan.',
          style: AdminText.body,
        ),
        actions: [
          GhostButton(
            label: 'Batal',
            onPressed: () => Navigator.pop(ctx, false),
          ),
          InkButton(
            label: 'Ya, batalkan semua',
            icon: LucideIcons300.triangleAlert,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _jalan = true);
    final alasan = _alasan.text.trim();
    final berhasil = await jalankanAksi(
      context,
      () async {
        for (final b in daftar) {
          await store.forceMajeure(b, alasan);
        }
      },
      sukses:
          '${daftar.length} booking dibatalkan (force majeure). Refund 100% diproses.',
    );
    if (mounted) {
      setState(() => _jalan = false);
      if (berhasil) _alasan.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final venues = [
      for (final t in store.tempat)
        if (t.status == VerificationStatus.verified) t.venue,
    ];
    final daftar = _terdampak(store);
    final siap =
        daftar.isNotEmpty && Validators.reasonOk(_alasan.text) && !_jalan;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
      child: ListView(
        children: [
          const PageHeader(
            title: 'Force majeure',
            subtitle:
                'Batalkan booking lunas di satu tempat pada satu tanggal (banjir, listrik padam, dll). '
                'Refund 100% ke penyewa, tanpa penalti mitra.',
          ),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Tempat', style: AdminText.label),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _venueId,
                  hint: const Text('Pilih tempat'),
                  items: [
                    for (final v in venues)
                      DropdownMenuItem(value: v.id, child: Text(v.name)),
                  ],
                  onChanged: (v) => setState(() => _venueId = v),
                ),
                const SizedBox(height: 16),
                Text('Tanggal acara', style: AdminText.label),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: GhostButton(
                    label: _tanggal == null
                        ? 'Pilih tanggal'
                        : tanggalPendek(_tanggal!),
                    icon: LucideIcons300.calendarDays,
                    onPressed: () => _pilihTanggal(store.sekarang),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Alasan (terlihat oleh penyewa dan mitra)',
                  style: AdminText.label,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _alasan,
                  maxLines: 2,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'mis. Banjir di lokasi, tempat ditutup',
                    helperText: Validators.reasonHint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Booking terdampak (${daftar.length})',
                  style: AdminText.panelTitle,
                ),
                const SizedBox(height: 10),
                if (daftar.isEmpty)
                  Text(
                    _venueId == null || _tanggal == null
                        ? 'Pilih tempat dan tanggal.'
                        : 'Tidak ada booking lunas pada tanggal itu.',
                    style: AdminText.caption,
                  )
                else
                  for (final b in daftar)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Text(b.code, style: AdminText.mono),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${b.renterName} · ${b.eventName} · ${jamBooking(b)}',
                              style: AdminText.table,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(rupiah(b.total), style: AdminText.tableStrong),
                        ],
                      ),
                    ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: InkButton(
                    label: _jalan
                        ? 'Memproses…'
                        : 'Batalkan semua (force majeure)',
                    icon: LucideIcons300.triangleAlert,
                    onPressed: siap ? () => _jalankan(store, daftar) : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

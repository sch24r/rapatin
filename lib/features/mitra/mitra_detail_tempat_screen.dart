import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/di/service_locator.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import '../../app.dart';
import 'mitra_shell.dart';
import 'partner_data.dart';

/// Detail yang dilihat penyewa di halaman tempat: deskripsi, fasilitas, aturan,
/// harga termasuk pajak, hari tutup, dan kontak WhatsApp.
class MitraDetailTempatScreen extends StatelessWidget {
  const MitraDetailTempatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final v = partnerData.venue;
    return Scaffold(
      appBar: const TopBar(title: 'Detail tempat'),
      body: v == null
          ? const EmptyState(
              icon: LucideIcons300.store,
              title: 'Belum ada tempat',
              message: 'Daftarkan tempatmu lebih dulu.',
            )
          : Live<VenueContact?>(
              load: deps.venues.myContact,
              builder: (context, kontak, _) => _Form(venue: v, kontak: kontak),
            ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.venue, required this.kontak});
  final Venue venue;
  final VenueContact? kontak;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final TextEditingController _deskripsi;
  late final TextEditingController _aturan;
  late final TextEditingController _hp;
  late final TextEditingController _wa;
  late final Set<Facility> _fasilitas;
  late final Set<int> _tutup;
  late bool _pajak;
  String? _galat;

  @override
  void initState() {
    super.initState();
    final v = widget.venue;
    _deskripsi = TextEditingController(text: v.description ?? '');
    _aturan = TextEditingController(text: v.houseRules ?? '');
    _hp = TextEditingController(
      text: widget.kontak?.phone ?? deps.auth.currentUser?.phone ?? '',
    );
    _wa = TextEditingController(text: widget.kontak?.whatsapp ?? '');
    _fasilitas = {...v.facilities};
    _tutup = {...v.closedWeekdays};
    _pajak = v.priceIncludesTax;
  }

  @override
  void dispose() {
    for (final c in [_deskripsi, _aturan, _hp, _wa]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _digits(String s) => s.replaceAll(RegExp(r'[^0-9+]'), '');

  Future<void> _simpan() async {
    final hp = _digits(_hp.text);
    final wa = _digits(_wa.text);
    if (hp.replaceAll('+', '').length < 8) {
      setState(() => _galat = 'Isi nomor telepon tempat (min. 8 angka).');
      return;
    }
    if (wa.isNotEmpty && wa.replaceAll('+', '').length < 8) {
      setState(() => _galat = 'Nomor WhatsApp tidak valid.');
      return;
    }
    if (_tutup.length >= 7) {
      setState(() => _galat = 'Minimal satu hari harus buka.');
      return;
    }
    setState(() => _galat = null);
    final ok = await runAction(context, () async {
      await deps.venues.saveVenue(
        widget.venue.copyWith(
          description: _deskripsi.text.trim().isEmpty
              ? null
              : _deskripsi.text.trim(),
          houseRules: _aturan.text.trim().isEmpty ? null : _aturan.text.trim(),
          facilities: [
            for (final f in Facility.values)
              if (_fasilitas.contains(f)) f,
          ],
          closedWeekdays: _tutup.toList()..sort(),
          priceIncludesTax: _pajak,
        ),
        contact: VenueContact(
          venueId: widget.venue.id,
          phone: hp,
          whatsapp: wa.isEmpty ? null : wa,
        ),
      );
    }, done: 'Detail tempat disimpan.');
    if (ok) {
      await partnerData.refresh();
      if (mounted) {
        navBack(
          context,
          fallback: Routes.mitra,
          arguments: MitraShell.tabTempat,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
            children: [
              LabeledField(
                label: 'Deskripsi',
                controller: _deskripsi,
                maxLines: 4,
                maxLength: 1000,
                hint: 'Ceritakan suasana dan keunggulan tempatmu',
              ),
              const SizedBox(height: Gap.x16),
              Text('Fasilitas', style: AppText.h2),
              const SizedBox(height: Gap.x8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in Facility.values)
                    FilterChip(
                      label: Text(f.label),
                      selected: _fasilitas.contains(f),
                      onSelected: (on) => setState(
                        () => on ? _fasilitas.add(f) : _fasilitas.remove(f),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Gap.x16),
              LabeledField(
                label: 'Aturan tempat',
                controller: _aturan,
                maxLines: 4,
                maxLength: 1000,
                hint: 'mis. Dilarang merokok, maksimal pukul 22.00',
              ),
              const SizedBox(height: Gap.x16),
              Text('Hari tutup', style: AppText.h2),
              const SizedBox(height: 4),
              Text(
                'Penyewa tidak bisa memesan pada hari yang dipilih.',
                style: AppText.caption.muted,
              ),
              const SizedBox(height: Gap.x8),
              Wrap(
                spacing: 8,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(namaHari[d - 1]),
                      selected: _tutup.contains(d),
                      onSelected: (on) =>
                          setState(() => on ? _tutup.add(d) : _tutup.remove(d)),
                    ),
                ],
              ),
              const SizedBox(height: Gap.x8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Harga sudah termasuk pajak',
                  style: AppText.bodyMedium,
                ),
                value: _pajak,
                onChanged: (v) => setState(() => _pajak = v),
              ),
              const SizedBox(height: Gap.x8),
              Text('Kontak', style: AppText.h2),
              const SizedBox(height: 4),
              Text(
                'Hanya terlihat oleh penyewa setelah booking lunas.',
                style: AppText.caption.muted,
              ),
              const SizedBox(height: Gap.x8),
              LabeledField(
                label: 'Nomor telepon',
                controller: _hp,
                icon: LucideIcons300.phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: Gap.x16),
              LabeledField(
                label: 'WhatsApp (opsional)',
                controller: _wa,
                icon: LucideIcons300.messageCircle,
                keyboardType: TextInputType.phone,
              ),
              if (_galat != null) ...[
                const SizedBox(height: Gap.x12),
                Text(_galat!, style: AppText.caption.tint(AppColors.danger)),
              ],
            ],
          ),
        ),
        BottomActionBar(
          child: FilledButton(onPressed: _simpan, child: const Text('Simpan')),
        ),
      ],
    );
  }
}

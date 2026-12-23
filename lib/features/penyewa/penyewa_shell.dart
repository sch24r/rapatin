import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/pickers.dart';

import '../../widgets/toast.dart';

import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:lucide_icons_flutter/lucide_icons_500.dart';

import '../../app.dart';
import '../shared/notifications.dart';
import '../../core/photo_store.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/filter_pencarian.dart';
import '../../domain/account.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';
import '../../core/di/service_locator.dart';
import 'renter_data.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/foto_profil.dart';
import '../../widgets/nav_bar.dart';
import '../../widgets/ubah_sandi_dialog.dart';

/// Kerangka peran Penyewa: Beranda, Cari, Booking, Akun.
class PenyewaShell extends StatefulWidget {
  const PenyewaShell({super.key, this.initialTab = 0});
  final int initialTab;

  /// Jumlah tab di bilah navigasi (batas `?tab=` di URL).
  static const tabCount = 4;

  /// Indeks tab Booking.
  static const tabBooking = 2;

  /// Indeks tab Akun.
  static const tabAkun = 3;

  @override
  State<PenyewaShell> createState() => _PenyewaShellState();
}

class _PenyewaShellState extends State<PenyewaShell> {
  late int _tab = widget.initialTab;

  /// Kriteria pencarian yang dipakai bersama oleh Beranda dan Cari.
  /// Awalnya tanpa filter, supaya semua tempat terlihat.
  final _filter = ValueNotifier<FilterPencarian>(const FilterPencarian());

  /// Chip cepat di tab Cari (Semua / Promo / …), dibagi dengan Beranda.
  final _chip = ValueNotifier<String>('Semua');

  /// Ganti tab dan catat di URL (`?tab=`), supaya refresh/back browser tetap
  /// di tab yang sama. Halaman shell dipakai ulang (state tab tidak hilang).
  void _go(int i) {
    setState(() => _tab = i);
    context.go(routeLocation(Routes.penyewa, i));
  }

  @override
  void didUpdateWidget(PenyewaShell old) {
    super.didUpdateWidget(old);
    if (widget.initialTab != old.initialTab) _tab = widget.initialTab;
  }

  @override
  void dispose() {
    _filter.dispose();
    _chip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShellBackHandler(
      diBeranda: _tab == 0,
      keBeranda: () => _go(0),
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            BerandaTab(
              filter: _filter,
              onCari: () => _go(1),
              onLihatPromo: () {
                _chip.value = 'Promo';
                _go(1);
              },
              onBooking: () => _go(PenyewaShell.tabBooking),
            ),
            // Tab utama tidak memakai tombol back (sama dengan sisi mitra);
            // tombol back Android tetap kembali ke Beranda.
            CariTab(filter: _filter, chip: _chip),
            BookingSayaTab(onCari: () => _go(1)),
            const AkunPenyewaTab(),
          ],
        ),
        bottomNavigationBar: AppNavBar(
          index: _tab,
          onChanged: _go,
          items: const [
            NavItem(
              LucideIcons300.house,
              'Beranda',
              activeIcon: LucideIcons500.house,
            ),
            NavItem(
              LucideIcons300.search,
              'Cari',
              activeIcon: LucideIcons500.search,
            ),
            NavItem(
              LucideIcons300.ticket,
              'Booking',
              activeIcon: LucideIcons500.ticket,
            ),
            NavItem(
              LucideIcons300.user,
              'Akun',
              activeIcon: LucideIcons500.user,
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── 07 · Beranda ─────────────────────────

class BerandaTab extends StatelessWidget {
  const BerandaTab({
    super.key,
    required this.filter,
    required this.onCari,
    required this.onLihatPromo,
    required this.onBooking,
  });
  final ValueNotifier<FilterPencarian> filter;
  final VoidCallback onCari;
  final VoidCallback onLihatPromo;
  final VoidCallback onBooking;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: renterData,
    builder: (context, _) => DataGate(
      loading: renterData.loading,
      error: renterData.error,
      hasData: renterData.hasData,
      onRetry: renterData.refresh,
      builder: _content,
    ),
  );

  Widget _content(BuildContext context) {
    final data = renterData;
    final b = data.next;
    final semuaVenue = data.venues;
    final promoVenues = [
      for (final v in semuaVenue)
        if (v.promoLabel != null) v,
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: Gap.x24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${data.user?.firstName ?? ''}',
                        style: AppText.caption.copyWith(fontSize: 13),
                      ),
                      Builder(
                        builder: (context) => InkWell(
                          borderRadius: Radii.smAll,
                          onTap: () => showPilihOrganisasiSheet(context),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  data.activeOrganization?.name ??
                                      'Pilih organisasi',
                                  style: AppText.h2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(LucideIcons300.chevronDown, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const BellButton(route: Routes.notifikasi),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          if (b != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
              child: AppCard(
                color: AppColors.primary,
                borderColor: AppColors.primary,
                onTap: () => navPush(
                  context,
                  Routes.detailBooking,
                  arguments: b.booking.id,
                ),
                child: Row(
                  children: [
                    const IconBox(
                      LucideIcons300.ticket,
                      bg: AppColors.accent,
                      fg: AppColors.text,
                    ),
                    const SizedBox(width: Gap.x12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${b.venue.name} · ${b.room.name}',
                            style: AppText.h3.tint(Colors.white),
                          ),
                          Text(
                            'Berikutnya · ${tanggalPendek(b.booking.startsAt)} · ${jamMenit(b.booking.startsAt)}',
                            style: AppText.caption
                                .tint(AppColors.primarySoft)
                                .copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      LucideIcons300.chevronRight,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: Gap.x16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
            child: _QuickSearchCard(filter: filter, onCari: onCari),
          ),
          if (promoVenues.isNotEmpty) ...[
            const SizedBox(height: Gap.x24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
              child: SectionHeader(
                title: 'Promo jam sepi',
                action: 'Lihat semua',
                onAction: onLihatPromo,
              ),
            ),
            const SizedBox(height: Gap.x8),
            SizedBox(
              // Foto 150 tetap; bagian teks ikut ukuran huruf HP.
              height: 150 + MediaQuery.textScalerOf(context).scale(122),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x8),
                itemCount: promoVenues.length,
                separatorBuilder: (_, _) => const SizedBox(width: Gap.x12),
                itemBuilder: (context, i) {
                  final v = promoVenues[i];
                  return VenueCard(
                    venue: v,
                    width: 260,
                    photoHeight: 136,
                    onTap: () =>
                        navPush(context, Routes.detailTempat, arguments: v),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: Gap.x20),
          // Daftar ringkas (bukan kartu foto besar) supaya tidak terasa
          // mengulang carousel promo di atasnya; menyebut ruang yang muat.
          ValueListenableBuilder<FilterPencarian>(
            valueListenable: filter,
            builder: (context, f, _) {
              final cocok = [
                for (final v in semuaVenue)
                  if (ruangPas(v, f.orang) case final r?) (v, r),
              ]..sort((a, b) => b.$1.rating.compareTo(a.$1.rating));
              if (cocok.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.x16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(
                      title: f.orang == null
                          ? 'Semua tempat'
                          : 'Muat untuk ${f.orang} orang',
                      action: 'Cari',
                      onAction: onCari,
                    ),
                    const SizedBox(height: Gap.x8),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (i, (v, r)) in cocok.indexed) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                indent: 88,
                                color: AppColors.border,
                              ),
                            _BarisCocok(venue: v, ruang: r),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Ruang aktif terkecil yang muat untuk [orang] (null = berapa pun), atau null.
Room? ruangPas(Venue v, int? orang) {
  Room? pas;
  for (final r in v.rooms) {
    if (!r.isActive) continue;
    if (orang != null && (orang < r.capacityMin || orang > r.capacityMax)) {
      continue;
    }
    if (pas == null || r.capacityMax < pas.capacityMax) pas = r;
  }
  return pas;
}

/// Satu baris di "Muat untuk n orang": foto kecil, ruang yang pas, harga.
class _BarisCocok extends StatelessWidget {
  const _BarisCocok({required this.venue, required this.ruang});
  final Venue venue;
  final Room ruang;

  @override
  Widget build(BuildContext context) {
    final sewa = ruang.hourlyRate == 0
        ? 'Gratis sewa'
        : '${rupiahShort(ruang.hourlyRate)}/jam';
    return InkWell(
      onTap: () => navPush(context, Routes.detailTempat, arguments: venue),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Photo(venue.coverPhoto, width: 64, height: 64, radius: 12),
            const SizedBox(width: Gap.x12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          venue.name,
                          style: AppText.h3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        ratingLabel(venue.rating, venue.ratingCount),
                        style: AppText.label,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ruang ${ruang.name} · ${venue.area} · ${ruang.capacityLabel}',
                    style: AppText.caption.muted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$sewa · min. ${rupiahShort(ruang.minOrderPerPerson)}/org',
                    style: AppText.label.tint(AppColors.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Field ringkas (ikon + label + nilai) yang bisa diketuk.
class _FieldTile extends StatelessWidget {
  const _FieldTile({
    required this.icon,
    required this.value,
    required this.onTap,
    this.label,
  });
  final IconData icon;
  final String? label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: Radii.mdAll,
      child: InkWell(
        borderRadius: Radii.mdAll,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: label == null ? 14 : 10,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (label != null)
                      Text(
                        label!,
                        style: AppText.caption.copyWith(fontSize: 13),
                      ),
                    // Nilai pendek (jam/tanggal) diperkecil sedikit di layar
                    // sempit daripada terpotong "18.00–21…".
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: AppText.bodyMedium.semi.copyWith(fontSize: 15),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<DateTime?> _pilihTanggal(BuildContext context, DateTime? dipilih) {
  final hariIni = DateUtils.dateOnly(appNow());
  final awal = dipilih ?? hariIni;
  return pickDate(
    context,
    initial: awal,
    first: awal.isBefore(hariIni) ? awal : hariIni,
    help: 'Tanggal rapat',
  );
}

String _labelJam(WaktuRapat? w) => w == null ? 'Semua jam' : w.rentang;
String _labelOrang(int? n) => n == null ? 'Berapa pun' : '$n orang';
String _labelTanggal(DateTime? t) =>
    t == null ? 'Kapan saja' : tanggalPendek(t);

/// Ujung atas slider berarti tanpa batas atas, mis. "Rp30rb–Rp50rb+".
String _labelBudget(FilterPencarian f) {
  if (!f.budgetDibatasi) return 'Semua harga';
  final plus = f.minOrderMaks >= FilterPencarian.batasAtasOrder ? '+' : '';
  final maks = '${rupiahShort(f.minOrderMaks)}$plus';
  return f.minOrderMin == f.minOrderMaks
      ? maks
      : '${rupiahShort(f.minOrderMin)}–$maks';
}

/// Ringkasan hasil, mis. "5 tempat · 25 orang · Semua jam"; hanya kriteria
/// yang aktif yang disebut.
String _ringkasan(int jumlah, FilterPencarian f) => [
  '$jumlah tempat',
  if (f.orang != null) _labelOrang(f.orang),
  if (f.tanggal != null) _labelTanggal(f.tanggal),
  if (f.waktu != null) _labelJam(f.waktu),
].join(' · ');

class _QuickSearchCard extends StatelessWidget {
  const _QuickSearchCard({required this.filter, required this.onCari});
  final ValueNotifier<FilterPencarian> filter;
  final VoidCallback onCari;

  /// Label chip pencarian terakhir, mis. "25 orang · Sen 19.00".
  static String _label(FilterPencarian f) {
    final t = f.tanggal;
    final w = f.waktu;
    final waktu = [
      if (t != null) namaHari[t.weekday - 1],
      if (w != null) jam(w.mulai),
    ].join(' ');
    return [
      if (f.orang != null) _labelOrang(f.orang),
      if (waktu.isNotEmpty) waktu,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<FilterPencarian>(
      valueListenable: filter,
      builder: (context, f, _) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Cari tempat rapat', style: AppText.h2),
            const SizedBox(height: Gap.x12),
            _FieldTile(
              icon: LucideIcons300.users,
              label: 'Jumlah orang',
              value: _labelOrang(f.orang),
              onTap: () => _showFilterSheet(context, filter),
            ),
            const SizedBox(height: Gap.x8),
            Row(
              children: [
                Expanded(
                  child: _FieldTile(
                    icon: LucideIcons300.calendar,
                    label: 'Tanggal',
                    value: _labelTanggal(f.tanggal),
                    onTap: () async {
                      final d = await _pilihTanggal(context, f.tanggal);
                      if (d != null) {
                        filter.value = filter.value.copyWith(tanggal: d);
                      }
                    },
                  ),
                ),
                const SizedBox(width: Gap.x8),
                Expanded(
                  child: _FieldTile(
                    icon: LucideIcons300.clock,
                    label: 'Jam',
                    value: _labelJam(f.waktu),
                    onTap: () => _showFilterSheet(context, filter),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.x12),
            FilledButton(
              onPressed: () {
                renterData.addRecentSearch(filter.value);
                onCari();
              },
              child: const Text('Cari tempat'),
            ),
            ValueListenableBuilder<List<FilterPencarian>>(
              valueListenable: renterData.recentSearches,
              builder: (context, recent, _) => recent.isEmpty
                  ? const SizedBox.shrink()
                  : _terakhirBagian(recent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _terakhirBagian(List<FilterPencarian> recent) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: Gap.x12),
      Text('Pencarian terakhir', style: AppText.caption.copyWith(fontSize: 13)),
      const SizedBox(height: Gap.x8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: Gap.x8),
        child: Row(
          children: [
            for (final kriteria in recent)
              Padding(
                padding: const EdgeInsets.only(right: Gap.x8),
                child: ActionChip(
                  onPressed: () {
                    filter.value = kriteria;
                    onCari();
                  },
                  avatar: const Icon(
                    LucideIcons300.repeat,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text(_label(kriteria), style: AppText.label),
                  backgroundColor: AppColors.surfaceMuted,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

// ───────────────────────── 08 · Cari & hasil ─────────────────────────

class CariTab extends StatefulWidget {
  const CariTab({
    super.key,
    required this.filter,
    required this.chip,
    this.onBack,
  });
  final ValueNotifier<FilterPencarian> filter;

  /// Chip cepat aktif; dibagi dengan Beranda ("Lihat semua" promo).
  final ValueNotifier<String> chip;
  final VoidCallback? onBack;

  @override
  State<CariTab> createState() => _CariTabState();
}

class _CariTabState extends State<CariTab> {
  final _q = TextEditingController();
  String get _chip => widget.chip.value;
  set _chip(String v) => widget.chip.value = v;

  @override
  void initState() {
    super.initState();
    widget.chip.addListener(_onChip);
  }

  void _onChip() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.chip.removeListener(_onChip);
    _q.dispose();
    super.dispose();
  }

  List<Venue> _hasil(FilterPencarian f) {
    final q = _q.text.trim().toLowerCase();
    return f.saring(renterData.venues).where((v) {
      final cocokTeks =
          q.isEmpty ||
          v.name.toLowerCase().contains(q) ||
          v.area.toLowerCase().contains(q);
      final cocokChip = switch (_chip) {
        'Promo' => v.promoLabel != null,
        'Proyektor' => v.roomFacilities.contains(Facility.projector),
        'Ruang privat' => v.roomFacilities.contains(Facility.privateRoom),
        _ => true,
      };
      return cocokTeks && cocokChip;
    }).toList();
  }

  void _hapusSemua() {
    setState(() {
      _q.clear();
      _chip = 'Semua';
    });
    widget.filter.value = const FilterPencarian();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<FilterPencarian>(
      valueListenable: widget.filter,
      builder: (context, f, _) => _build(context, f),
    );
  }

  Widget _build(BuildContext context, FilterPencarian f) {
    final hasil = _hasil(f);
    final aktif = f.jumlahAktif;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, 0),
            child: Row(
              children: [
                if (widget.onBack != null) ...[
                  CircleIconButton(
                    icon: LucideIcons300.chevronLeft,
                    tooltip: 'Kembali ke Beranda',
                    onPressed: widget.onBack,
                  ),
                  const SizedBox(width: Gap.x8),
                ],
                Expanded(
                  child: TextField(
                    controller: _q,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari kafe, resto, atau area',
                      prefixIcon: const Icon(LucideIcons300.search, size: 20),
                      fillColor: AppColors.surfaceMuted,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: Radii.mdAll,
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: _q.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus',
                              icon: const Icon(LucideIcons300.x, size: 18),
                              onPressed: () => setState(_q.clear),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: Gap.x8),
                Badge(
                  isLabelVisible: aktif > 0,
                  label: Text('$aktif'),
                  backgroundColor: AppColors.accent,
                  textColor: AppColors.text,
                  child: IconButton.filled(
                    tooltip: aktif > 0 ? 'Filter · $aktif aktif' : 'Filter',
                    onPressed: () => _showFilterSheet(context, widget.filter),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size(52, 52),
                      shape: RoundedRectangleBorder(borderRadius: Radii.mdAll),
                    ),
                    icon: const Icon(
                      LucideIcons300.slidersHorizontal,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x12),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x8),
              children: [
                for (final c in const [
                  'Semua',
                  'Promo',
                  'Proyektor',
                  'Ruang privat',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: Gap.x8),
                    child: PillChip(
                      label: c,
                      selected: _chip == c,
                      onTap: () => setState(() => _chip = c),
                    ),
                  ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _showFilterSheet(context, widget.filter),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Gap.x16,
                        vertical: Gap.x8,
                      ),
                      child: Text(
                        _ringkasan(hasil.length, f),
                        style: AppText.caption.copyWith(fontSize: 13),
                      ),
                    ),
                  ),
                ),
                if (aktif > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: Gap.x8),
                    child: TextButton(
                      onPressed: () =>
                          widget.filter.value = const FilterPencarian(),
                      child: const Text('Hapus filter'),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: hasil.isEmpty
                ? SingleChildScrollView(
                    child: EmptyState(
                      icon: LucideIcons300.searchX,
                      title: 'Belum ada tempat yang cocok',
                      message: 'Coba kurangi jumlah orang, geser jamnya, atau hapus beberapa filter.',
                      action: 'Hapus semua filter',
                      onAction: _hapusSemua,
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.x16,
                      0,
                      Gap.x16,
                      Gap.x24,
                    ),
                    itemCount: hasil.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.x12),
                    itemBuilder: (context, i) => VenueCard(
                      venue: hasil[i],
                      onTap: () => navPush(
                        context,
                        Routes.detailTempat,
                        arguments: hasil[i],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 09 · Filter sheet ─────────────────────────

/// Buka sheet Filter. Kriteria baru disimpan ke [filter] saat diterapkan.
Future<void> _showFilterSheet(
  BuildContext context,
  ValueNotifier<FilterPencarian> filter,
) async {
  final hasil = await showModalBottomSheet<FilterPencarian>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FilterSheet(awal: filter.value),
  );
  if (hasil != null) filter.value = hasil;
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.awal});
  final FilterPencarian awal;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  /// Angka awal saat penyewa mulai menentukan jumlah orang.
  static const _orangAwal = 25;

  late FilterPencarian _f = widget.awal;

  void _ubah(FilterPencarian f) => setState(() => _f = f);

  @override
  Widget build(BuildContext context) {
    final jumlah = _f.saring(renterData.venues).length;
    final w = _f.waktu;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Filter', style: AppText.h1),
                CircleIconButton(
                  icon: LucideIcons300.x,
                  size: 38,
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Gap.x20,
                Gap.x16,
                Gap.x20,
                Gap.x20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Jumlah orang', style: AppText.h3),
                  const SizedBox(height: Gap.x8),
                  Wrap(
                    spacing: Gap.x8,
                    runSpacing: Gap.x8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PillChip(
                        label: _labelOrang(null),
                        selected: _f.orang == null,
                        onTap: () => _ubah(_f.copyWith(hapusOrang: true)),
                      ),
                      if (_f.orang case final n?)
                        QtyStepper(
                          value: n,
                          suffix: '',
                          onChanged: (v) => _ubah(_f.copyWith(orang: v)),
                        )
                      else
                        PillChip(
                          label: 'Tentukan jumlah',
                          onTap: () => _ubah(_f.copyWith(orang: _orangAwal)),
                        ),
                    ],
                  ),
                  const SizedBox(height: Gap.x20),
                  Text('Tanggal', style: AppText.h3),
                  const SizedBox(height: Gap.x8),
                  Wrap(
                    spacing: Gap.x8,
                    runSpacing: Gap.x8,
                    children: [
                      PillChip(
                        label: _labelTanggal(null),
                        selected: _f.tanggal == null,
                        onTap: () => _ubah(_f.copyWith(hapusTanggal: true)),
                      ),
                      PillChip(
                        label: _f.tanggal == null
                            ? 'Pilih tanggal'
                            : _labelTanggal(_f.tanggal),
                        icon: LucideIcons300.calendar,
                        selected: _f.tanggal != null,
                        onTap: () async {
                          final d = await _pilihTanggal(context, _f.tanggal);
                          if (d != null && mounted) {
                            _ubah(_f.copyWith(tanggal: d));
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.x20),
                  Text('Jam', style: AppText.h3),
                  const SizedBox(height: Gap.x8),
                  Wrap(
                    spacing: Gap.x8,
                    runSpacing: Gap.x8,
                    children: [
                      PillChip(
                        label: 'Semua jam',
                        selected: w == null,
                        onTap: () => _ubah(_f.copyWith(hapusWaktu: true)),
                      ),
                      for (final j in WaktuRapat.values)
                        PillChip(
                          label: j.label,
                          selected: w == j,
                          onTap: () => _ubah(_f.copyWith(waktu: j)),
                        ),
                    ],
                  ),
                  const SizedBox(height: Gap.x8),
                  Text(
                    w == null
                        ? 'Tampilkan tempat yang buka di jam berapa pun.'
                        : '${w.rentang} · tempat harus buka minimal ${FilterPencarian.minimalJam} jam di rentang ini.',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: Gap.x20),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Min. order per orang', style: AppText.h3),
                      ),
                      Text(
                        _labelBudget(_f),
                        style: AppText.bodyMedium.semi.tint(AppColors.primary),
                      ),
                    ],
                  ),
                  RangeSlider(
                    values: RangeValues(
                      _f.minOrderMin.toDouble(),
                      _f.minOrderMaks.toDouble(),
                    ),
                    min: FilterPencarian.batasBawahOrder.toDouble(),
                    max: FilterPencarian.batasAtasOrder.toDouble(),
                    divisions: 8,
                    activeColor: AppColors.primary,
                    inactiveColor: AppColors.primarySoft,
                    onChanged: (v) => _ubah(
                      _f.copyWith(
                        minOrderMin: v.start.round(),
                        minOrderMaks: v.end.round(),
                      ),
                    ),
                  ),
                  const SizedBox(height: Gap.x12),
                  Text('Fasilitas', style: AppText.h3),
                  const SizedBox(height: Gap.x8),
                  Wrap(
                    spacing: Gap.x8,
                    runSpacing: Gap.x8,
                    children: [
                      for (final fas in Facility.values)
                        PillChip(
                          label: fas.label,
                          icon: FacilityChip.iconOf(fas),
                          selected: _f.fasilitas.contains(fas),
                          onTap: () => _ubah(
                            _f.copyWith(
                              fasilitas: _f.fasilitas.contains(fas)
                                  ? (_f.fasilitas.toSet()..remove(fas))
                                  : {..._f.fasilitas, fas},
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.bg,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.x20,
                  Gap.x12,
                  Gap.x20,
                  Gap.x16,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _ubah(const FilterPencarian()),
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: Gap.x12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: jumlah == 0
                            ? null
                            : () => Navigator.pop(context, _f),
                        child: Text(
                          jumlah == 0
                              ? 'Tidak ada yang cocok'
                              : 'Tampilkan $jumlah tempat',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 19 · Booking saya ─────────────────────────

class BookingSayaTab extends StatefulWidget {
  const BookingSayaTab({super.key, this.onBack, this.onCari});
  final VoidCallback? onBack;

  /// Pindah ke tab Cari (tombol di keadaan kosong).
  final VoidCallback? onCari;

  @override
  State<BookingSayaTab> createState() => _BookingSayaTabState();
}

class _BookingSayaTabState extends State<BookingSayaTab> {
  int _seg = 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: renterData,
    builder: (context, _) => DataGate(
      loading: renterData.loading,
      error: renterData.error,
      hasData: renterData.hasData,
      onRetry: renterData.refresh,
      builder: _content,
    ),
  );

  Widget _content(BuildContext context) {
    final list = _seg == 0 ? renterData.current : renterData.history;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Row(
            children: [
              if (widget.onBack != null) ...[
                CircleIconButton(
                  icon: LucideIcons300.chevronLeft,
                  tooltip: 'Kembali ke Beranda',
                  onPressed: widget.onBack,
                ),
                const SizedBox(width: Gap.x8),
              ],
              Text('Booking saya', style: AppText.h1),
            ],
          ),
          const SizedBox(height: Gap.x16),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Aktif')),
              ButtonSegment(value: 1, label: Text('Riwayat')),
            ],
            selected: {_seg},
            onSelectionChanged: (s) => setState(() => _seg = s.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.primary,
              selectedForegroundColor: Colors.white,
              backgroundColor: AppColors.card,
              side: const BorderSide(color: AppColors.border),
              textStyle: AppText.bodyMedium,
              minimumSize: const Size.fromHeight(44),
            ),
          ),
          const SizedBox(height: Gap.x16),
          if (list.isEmpty)
            EmptyState(
              icon: LucideIcons300.ticket,
              title: 'Belum ada booking',
              message: 'Cari tempat rapat untuk panitiamu, slipnya akan muncul di sini.',
              action: 'Cari tempat',
              onAction: widget.onCari,
            ),
          for (final b in list) ...[
            BookingCard(
              booking: b,
              onTap: () => navPush(
                context,
                Routes.detailBooking,
                arguments: b.booking.id,
              ),
              action: _seg == 1
                  ? Row(
                      children: [
                        if (b.status == BookingStatus.completed &&
                            b.rating == null) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                              ),
                              onPressed: () => navPush(
                                context,
                                Routes.rating,
                                arguments: b.booking.id,
                              ),
                              icon: const Icon(LucideIcons300.star, size: 18),
                              label: const Text('Beri rating'),
                            ),
                          ),
                          const SizedBox(width: Gap.x8),
                        ],
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(44),
                            ),
                            onPressed: () => navPush(
                              context,
                              Routes.pilihSlot,
                              arguments: b.venue,
                            ),
                            icon: const Icon(LucideIcons300.repeat, size: 18),
                            label: const Text('Booking lagi'),
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: Gap.x12),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────── 20 · Akun ─────────────────────────

class AkunPenyewaTab extends StatelessWidget {
  const AkunPenyewaTab({super.key, this.onBack});
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x16, Gap.x16, Gap.x24),
        children: [
          Row(
            children: [
              if (onBack != null) ...[
                CircleIconButton(
                  icon: LucideIcons300.chevronLeft,
                  tooltip: 'Kembali ke Beranda',
                  onPressed: onBack,
                ),
                const SizedBox(width: Gap.x8),
              ],
              Text('Akun', style: AppText.h1),
            ],
          ),
          const SizedBox(height: Gap.x16),
          ListenableBuilder(
            listenable: renterData,
            builder: (context, _) {
              final p = renterData.user;
              if (p == null) return const SizedBox.shrink();
              return AppCard(
                onTap: () => navPush(context, Routes.editProfil),
                child: Row(
                  children: [
                    AvatarProfil(
                      inisial: p.initials,
                      image: p.avatarPath == null
                          ? null
                          : photoProvider(p.avatarPath!),
                    ),
                    const SizedBox(width: Gap.x16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: AppText.h3),
                          Text(
                            p.email,
                            style: AppText.caption.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Penyewa · ${p.campus ?? '-'}',
                            style: AppText.label.tint(AppColors.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuTile(
                  icon: LucideIcons300.pencil,
                  title: 'Edit profil',
                  subtitle: 'Foto, nama, email, nomor HP, kampus',
                  onTap: () => navPush(context, Routes.editProfil),
                ),
                MenuTile(
                  icon: LucideIcons300.ticket,
                  title: 'Kode voucher',
                  subtitle: 'Klaim kode dan lihat voucher milikmu',
                  onTap: () => navPush(context, Routes.voucher),
                ),
                MenuTile(
                  icon: LucideIcons300.triangleAlert,
                  title: 'Peringatan akun',
                  subtitle: 'Riwayat peringatan dari laporan mitra',
                  onTap: () => navPush(context, Routes.peringatan),
                ),
                ListenableBuilder(
                  listenable: renterData,
                  builder: (context, _) => MenuTile(
                    icon: LucideIcons300.building2,
                    title: 'Organisasi',
                    subtitle:
                        renterData.activeOrganization?.summary ??
                        'Belum ada organisasi',
                    onTap: () => showPilihOrganisasiSheet(context),
                  ),
                ),
                ValueListenableBuilder<Set<String>>(
                  valueListenable: renterData.favorites,
                  builder: (context, fav, _) => MenuTile(
                    icon: LucideIcons300.heart,
                    title: 'Tempat favorit',
                    subtitle: fav.isEmpty
                        ? 'Simpan tempat dengan ikon hati'
                        : '${fav.length} tempat disimpan',
                    onTap: () => navPush(context, Routes.favorit),
                  ),
                ),
                MenuTile(
                  icon: LucideIcons300.bell,
                  title: 'Notifikasi',
                  onTap: () => navPush(context, Routes.notifikasi),
                ),
                MenuTile(
                  icon: LucideIcons300.keyRound,
                  title: 'Ubah kata sandi',
                  onTap: () => showUbahSandiDialog(context),
                ),
                MenuTile(
                  icon: LucideIcons300.fileText,
                  title: 'Kebijakan pembatalan & refund',
                  onTap: () => _kebijakan(context),
                ),
                MenuTile(
                  icon: LucideIcons300.messageCircle,
                  title: 'Bantuan',
                  subtitle: 'FAQ dan chat admin Rapatin',
                  onTap: () => navPush(
                    context,
                    Routes.bantuan,
                    arguments: Peran.penyewa,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                MenuTile(
                  icon: LucideIcons300.logOut,
                  title: 'Keluar',
                  danger: true,
                  onTap: () => konfirmasiKeluar(context),
                ),
                MenuTile(
                  icon: LucideIcons300.userX,
                  title: 'Hapus akun',
                  subtitle:
                      'Data pribadi dihapus, riwayat booking tetap tercatat',
                  danger: true,
                  onTap: () => konfirmasiHapusAkun(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _kebijakan(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(Gap.x20, 0, Gap.x20, Gap.x32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pembatalan & refund', style: AppText.h2),
                CircleIconButton(
                  icon: LucideIcons300.x,
                  size: 38,
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: Gap.x12),
            for (final t in [
              'Bayar lewat QRIS sesuai tagihan, lalu diverifikasi admin. Bila nominal yang masuk kurang, admin menerbitkan QRIS untuk sisanya.',
              BookingPolicy.copy.cancelPolicy,
              BookingPolicy.copy.refundPolicy,
              BookingPolicy.copy.lateCancelPolicy,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.x8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(
                        LucideIcons300.check,
                        size: 16,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: Gap.x8),
                    Expanded(child: Text(t, style: AppText.body)),
                  ],
                ),
              ),
            const SizedBox(height: Gap.x16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> konfirmasiKeluar(BuildContext context) async {
  final ok = await confirmDialog(
    context,
    title: 'Keluar dari Rapatin?',
    message: 'Kamu perlu masuk lagi untuk melihat booking.',
    confirmLabel: 'Keluar',
    destructive: true,
  );
  if (!ok) return;
  try {
    await deps.auth.signOut();
  } catch (_) {
    // Tetap keluar dari UI; sesi lokal dibersihkan oleh repository.
  }
  if (context.mounted) {
    navGo(context, Routes.peran);
  }
}

/// Hapus akun (anonimkan + arsip). Ditolak server bila masih ada booking
/// berjalan atau dana mitra belum cair; pesannya ditampilkan apa adanya.
Future<void> konfirmasiHapusAkun(BuildContext context) async {
  final ok = await confirmDialog(
    context,
    title: 'Hapus akunmu?',
    message:
        'Nama, kontak, foto, dan rekeningmu dihapus dan akun tidak bisa dipakai masuk lagi. '
        'Riwayat booking dan transaksi tetap tersimpan untuk pembukuan.',
    confirmLabel: 'Hapus akun',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  final berhasil = await runAction(
    context,
    deps.auth.deleteAccount,
    done: 'Akunmu sudah dihapus.',
  );
  if (berhasil && context.mounted) {
    navGo(context, Routes.peran);
  }
}

// ───────────────────────── Pilih Organisasi Sheet ─────────────────────────

Future<void> showPilihOrganisasiSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _PilihOrganisasiSheet(),
  );
}

class _PilihOrganisasiSheet extends StatelessWidget {
  const _PilihOrganisasiSheet();

  Future<void> _hapus(BuildContext context, Organization org) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus ${org.name}?',
      message: 'Organisasi disembunyikan dari daftar. Booking lamamu tetap tercatat atas nama organisasi ini.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final berhasil = await runAction(
      context,
      () => deps.organizations.archive(org.id),
      done: 'Organisasi dihapus.',
    );
    if (berhasil) await renterData.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: renterData,
      builder: (context, _) {
        final list = renterData.organizations;
        return Builder(
          builder: (context) {
            final aktif = renterData.activeOrganization;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.x20,
                  0,
                  Gap.x20,
                  Gap.x20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Pilih organisasi', style: AppText.h2),
                        CircleIconButton(
                          icon: LucideIcons300.x,
                          size: 38,
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.x4),
                    Text(
                      'Reservasi tempat dan slip pemesanan akan diatasnamakan organisasi yang kamu pilih.',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: Gap.x16),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: list.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: Gap.x8),
                        itemBuilder: (context, index) {
                          final org = list[index];
                          final isSelected = org.id == aktif?.id;
                          return InkWell(
                            borderRadius: Radii.mdAll,
                            onTap: () {
                              renterData.selectOrganization(org);
                              Navigator.pop(context);
                              showToast(
                                context,
                                'Organisasi aktif diubah ke ${org.name}',
                                duration: const Duration(seconds: 2),
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.all(Gap.x12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primarySoft
                                    : AppColors.card,
                                borderRadius: Radii.mdAll,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  IconBox(
                                    LucideIcons300.building2,
                                    size: 40,
                                    fg: isSelected
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                    bg: isSelected
                                        ? AppColors.card
                                        : AppColors.bg,
                                  ),
                                  const SizedBox(width: Gap.x12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          org.name,
                                          style: AppText.bodyMedium.semi
                                              .copyWith(
                                                color: isSelected
                                                    ? AppColors.primary
                                                    : AppColors.text,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${org.type} · ${org.position}',
                                          style: AppText.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: Gap.x8),
                                  Icon(
                                    isSelected
                                        ? LucideIcons300.circleCheck
                                        : LucideIcons300.circle,
                                    size: 22,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                  ),
                                  IconButton(
                                    tooltip: 'Ubah organisasi',
                                    icon: const Icon(
                                      LucideIcons300.pencil,
                                      size: 20,
                                      color: AppColors.textMuted,
                                    ),
                                    onPressed: () {
                                      Navigator.pop(context);
                                      navPush(
                                        context,
                                        Routes.profilOrganisasi,
                                        arguments: org,
                                      );
                                    },
                                  ),
                                  // Organisasi terakhir tidak bisa dihapus:
                                  // booking selalu butuh satu organisasi.
                                  if (list.length > 1)
                                    IconButton(
                                      tooltip: 'Hapus organisasi',
                                      icon: const Icon(
                                        LucideIcons300.trash2,
                                        size: 20,
                                        color: AppColors.danger,
                                      ),
                                      onPressed: () => _hapus(context, org),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: Gap.x16),
                    OutlinedButton.icon(
                      icon: const Icon(LucideIcons300.plus, size: 18),
                      label: const Text('Tambah organisasi baru'),
                      onPressed: () {
                        Navigator.pop(context);
                        navPush(
                          context,
                          Routes.profilOrganisasi,
                          arguments: true,
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

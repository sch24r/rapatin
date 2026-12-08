import 'package:flutter/material.dart';

import '../../widgets/toast.dart';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/bagikan.dart';
import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/photo_store.dart';
import '../../core/policy/booking_policy.dart';
import '../../domain/venue.dart';
import '../shared/ulasan.dart';
import 'renter_data.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';

/// 10 · Detail tempat.
class DetailTempatScreen extends StatefulWidget {
  const DetailTempatScreen({super.key, required this.venue});
  final Venue venue;

  @override
  State<DetailTempatScreen> createState() => _DetailTempatScreenState();
}

class _DetailTempatScreenState extends State<DetailTempatScreen> {
  static const _tinggiFoto = 280.0;

  /// True setelah foto tergulung habis dan app bar berlatar terang.
  bool _tergulung = false;

  bool _gulir(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final batas =
        _tinggiFoto - kToolbarHeight - MediaQuery.paddingOf(context).top;
    final tergulung = n.metrics.pixels > batas;
    if (tergulung != _tergulung) setState(() => _tergulung = tergulung);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.venue;
    final ruangAktif = v.rooms.where((r) => r.isActive);
    // Biaya utama panitia adalah min. order per orang, jadi itu yang
    // ditonjolkan; sewa ruang jadi keterangan.
    final orderTermurah = ruangAktif.isEmpty
        ? null
        : ruangAktif
              .map((r) => r.minOrderPerPerson)
              .reduce((a, b) => a < b ? a : b);
    final adaGratis = ruangAktif.any((r) => r.hourlyRate == 0);
    final sewaTermurah = ruangAktif.isEmpty
        ? null
        : ruangAktif.map((r) => r.hourlyRate).reduce((a, b) => a < b ? a : b);
    // Ikon status bar putih selama foto terlihat, gelap setelah tergulung.
    final gayaStatus =
        (_tergulung ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
            .copyWith(statusBarColor: Colors.transparent);
    return AnnotatedRegion(
      value: gayaStatus,
      child: Scaffold(
        body: NotificationListener<ScrollNotification>(
          onNotification: _gulir,
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: _tinggiFoto,
                systemOverlayStyle: gayaStatus,
                pinned: true,
                automaticallyImplyLeading: false,
                backgroundColor: AppColors.bg,
                leadingWidth: 64,
                leading: const Padding(
                  padding: EdgeInsets.only(left: Gap.x8),
                  child: AppBackButton(),
                ),
                actions: [
                  CircleIconButton(
                    icon: LucideIcons300.share2,
                    tooltip: 'Bagikan',
                    onPressed: () =>
                        bagikanTeks(context, teksTempat(v), subjek: v.name),
                  ),
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: renterData.favorites,
                    builder: (context, fav, _) {
                      final aktif = fav.contains(v.id);
                      return CircleIconButton(
                        icon: aktif
                            ? Icons.favorite_rounded
                            : LucideIcons300.heart,
                        iconColor: aktif ? AppColors.danger : AppColors.text,
                        tooltip: aktif
                            ? 'Hapus dari favorit'
                            : 'Simpan ke favorit',
                        onPressed: () {
                          renterData.toggleFavorite(v.id);
                          showToast(
                            context,
                            aktif
                                ? 'Dihapus dari favorit'
                                : 'Disimpan ke favorit. Lihat di Akun.',
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(width: Gap.x8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image(
                        image: photoProvider(v.coverPhoto),
                        fit: BoxFit.cover,
                        semanticLabel: 'Foto ${v.name}',
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.primarySoft),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                            colors: [Color(0x66000000), Color(0x00000000)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.x16,
                  Gap.x16,
                  Gap.x16,
                  Gap.x24,
                ),
                sliver: SliverList.list(
                  children: [
                    if (v.promoLabel != null) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PromoBadge(v.promoLabel!),
                      ),
                      const SizedBox(height: Gap.x12),
                    ],
                    Text(v.name, style: AppText.h1.copyWith(fontSize: 24)),
                    const SizedBox(height: Gap.x8),
                    IconLine(
                      Icons.star_rounded,
                      '${ratingText(v.rating)} · ${v.ratingCount} ulasan dari panitia',
                      color: AppColors.accent,
                      style: AppText.body,
                    ),
                    const SizedBox(height: 6),
                    IconLine(LucideIcons300.mapPin, v.address),
                    const SizedBox(height: 6),
                    IconLine(LucideIcons300.clock, v.openLabel),
                    const SizedBox(height: Gap.x24),
                    Text('Fasilitas', style: AppText.h2),
                    const SizedBox(height: Gap.x12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final f in v.facilities) FacilityChip(f)],
                    ),
                    const SizedBox(height: Gap.x24),
                    SectionHeader(
                      title: 'Pilih ruang',
                      trailing: '${ruangAktif.length} ruang',
                    ),
                    const SizedBox(height: Gap.x12),
                    for (final r in ruangAktif) ...[
                      RoomRow(
                        room: r,
                        onTap: () => Navigator.pushNamed(
                          context,
                          Routes.pilihSlot,
                          arguments: (venue: v, roomId: r.id),
                        ),
                      ),
                      const SizedBox(height: Gap.x8),
                    ],
                    const SizedBox(height: Gap.x16),
                    Text('Menu & paket', style: AppText.h2),
                    const SizedBox(height: Gap.x12),
                    SizedBox(
                      height: 224,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, Gap.x8),
                        itemCount: v.menu.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: Gap.x12),
                        itemBuilder: (_, i) => MenuCard(menu: v.menu[i]),
                      ),
                    ),
                    const SizedBox(height: Gap.x20),
                    UlasanSection(venue: v),
                    Text('Ketentuan', style: AppText.h2),
                    const SizedBox(height: Gap.x12),
                    AppCard(
                      child: Column(
                        children: [
                          for (final (i, t) in [
                            (
                              LucideIcons300.utensils,
                              'Minimum order dihitung per orang dan dibayar di muka.',
                            ),
                            (
                              LucideIcons300.clock,
                              'Datang paling cepat ${BookingPolicy.checkInOpensBeforeMinutes} menit sebelum slot dimulai.',
                            ),
                            (
                              LucideIcons300.calendarX,
                              BookingPolicy.copy.cancelPolicy,
                            ),
                            (
                              LucideIcons300.banknote,
                              BookingPolicy.copy.lateCancelPolicy,
                            ),
                            if (v.priceIncludesTax)
                              (
                                LucideIcons300.receipt,
                                'Harga sudah termasuk pajak.',
                              ),
                            if (v.houseRules != null &&
                                v.houseRules!.isNotEmpty)
                              (LucideIcons300.info, v.houseRules!),
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(i, size: 18, color: AppColors.primary),
                                  const SizedBox(width: Gap.x12),
                                  Expanded(child: Text(t, style: AppText.body)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomActionBar(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Min. order mulai',
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: orderTermurah == null
                                ? '–'
                                : rupiahShort(orderTermurah),
                            style: AppText.h2.bold.tint(AppColors.primary),
                          ),
                          if (orderTermurah != null)
                            TextSpan(text: ' /org', style: AppText.caption),
                        ],
                      ),
                    ),
                    if (sewaTermurah != null)
                      Text(
                        adaGratis
                            ? 'Ada ruang gratis sewa'
                            : '+ sewa mulai ${rupiahShort(sewaTermurah)}/jam',
                        style: AppText.label.tint(
                          adaGratis ? AppColors.success : AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: ruangAktif.isEmpty
                      ? null
                      : () => Navigator.pushNamed(
                          context,
                          Routes.pilihSlot,
                          arguments: v,
                        ),
                  child: const Text('Pilih slot'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Daftar tempat favorit Penyewa (dari tombol hati di detail tempat).
class FavoritScreen extends StatelessWidget {
  const FavoritScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Tempat favorit'),
      body: ValueListenableBuilder<Set<String>>(
        valueListenable: renterData.favorites,
        builder: (context, fav, _) {
          final daftar = [
            for (final v in renterData.venues)
              if (fav.contains(v.id)) v,
          ];
          if (daftar.isEmpty) {
            return EmptyState(
              icon: LucideIcons300.heart,
              title: 'Belum ada favorit',
              message:
                  'Tekan ikon hati di halaman tempat untuk menyimpannya di '
                  'sini, supaya gampang dicari lagi untuk rapat berikutnya.',
              action: 'Cari tempat',
              onAction: () => Navigator.pushNamedAndRemoveUntil(
                context,
                Routes.penyewa,
                (_) => false,
                arguments: 1,
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
            itemCount: daftar.length,
            separatorBuilder: (_, _) => const SizedBox(height: Gap.x12),
            itemBuilder: (context, i) => VenueCard(
              venue: daftar[i],
              onTap: () => Navigator.pushNamed(
                context,
                Routes.detailTempat,
                arguments: daftar[i],
              ),
            ),
          );
        },
      ),
    );
  }
}

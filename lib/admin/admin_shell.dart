import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'admin_store.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'data/auth_service.dart';

class _Menu {
  const _Menu(this.path, this.label, this.icon, [this.hitung]);
  final String path;
  final String label;
  final IconData icon;

  /// Jumlah item yang menunggu tindakan (badge di sidebar).
  final int Function(AdminStore s)? hitung;
}

final _menu = <_Menu>[
  const _Menu('/', 'Beranda', LucideIcons.layoutDashboard),
  _Menu(
    '/verifikasi',
    'Verifikasi bayar',
    LucideIcons.receiptText,
    (s) => s.verifikasiMenunggu.length,
  ),
  _Menu(
    '/tempat',
    'Verifikasi tempat',
    LucideIcons.store,
    (s) => s.tempatMenunggu.length,
  ),
  _Menu('/refund', 'Refund', LucideIcons.undo2, (s) => s.refundMenunggu.length),
  _Menu(
    '/pencairan',
    'Pencairan mitra',
    LucideIcons.wallet,
    (s) => s.pencairanMenunggu.length,
  ),
  const _Menu('/booking', 'Semua booking', LucideIcons.calendarDays),
  _Menu(
    '/chat',
    'Chat bantuan',
    LucideIcons.messagesSquare,
    (s) => s.chatPerluDibalas,
  ),
];

/// Kerangka: sidebar mengambang di kiri, halaman di kanan.
class AdminShell extends StatelessWidget {
  const AdminShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.sizeOf(context).width;
    final ringkas = lebar < 1180;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Sidebar(location: location, ringkas: ringkas),
              const SizedBox(width: 12),
              Expanded(child: _Konten(child: child)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.location, required this.ringkas});
  final String location;
  final bool ringkas;

  bool _aktif(String path) =>
      path == '/' ? location == '/' : location.startsWith(path);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    return Container(
      width: ringkas ? 76 : 248,
      padding: EdgeInsets.symmetric(
        horizontal: ringkas ? 12 : 16,
        vertical: 20,
      ),
      decoration: BoxDecoration(
        color: AdminColors.panel,
        borderRadius: AdminRadii.panelAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ringkas
              ? const Center(child: TandaRapatin())
              : const MerekRapatin(),
          const SizedBox(height: 28),
          for (final m in _menu)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _NavItem(
                menu: m,
                aktif: _aktif(m.path),
                ringkas: ringkas,
                jumlah: m.hitung?.call(store) ?? 0,
              ),
            ),
          const Spacer(),
          _ProfilAdmin(ringkas: ringkas),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.menu,
    required this.aktif,
    required this.ringkas,
    required this.jumlah,
  });

  final _Menu menu;
  final bool aktif;
  final bool ringkas;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final fg = aktif ? AdminColors.onInk : AdminColors.text;
    final badge = jumlah == 0
        ? null
        : Container(
            constraints: const BoxConstraints(minWidth: 20),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: aktif ? AdminColors.onInk : AdminColors.ink,
              borderRadius: AdminRadii.pillAll,
            ),
            child: Text(
              '$jumlah',
              textAlign: TextAlign.center,
              style: AdminText.label.copyWith(
                fontSize: 11,
                color: aktif ? AdminColors.ink : AdminColors.onInk,
              ),
            ),
          );

    final isi = ringkas
        ? SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(menu.icon, size: 20, color: fg),
                if (jumlah > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: aktif ? AdminColors.onInk : AdminColors.danger,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(menu.icon, size: 18, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    menu.label,
                    style: AdminText.body.copyWith(
                      color: fg,
                      fontWeight: aktif ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                ?badge,
              ],
            ),
          );

    final item = Semantics(
      selected: aktif,
      button: true,
      label: jumlah > 0 ? '${menu.label}, $jumlah menunggu' : menu.label,
      child: Material(
        // Buat ulang saat status aktif berubah agar sorotan hover lama hilang.
        key: ValueKey('${menu.path}-$aktif'),
        color: aktif ? AdminColors.ink : Colors.transparent,
        borderRadius: AdminRadii.pillAll,
        child: InkWell(
          borderRadius: AdminRadii.pillAll,
          // Menu aktif berlatar gelap: hover cukup terangkan sedikit.
          hoverColor: aktif ? Colors.white10 : AdminColors.subtle,
          onTap: () => context.go(menu.path),
          child: isi,
        ),
      ),
    );
    return ringkas
        ? Tooltip(
            message: jumlah > 0 ? '${menu.label} ($jumlah)' : menu.label,
            child: item,
          )
        : item;
  }
}

class _ProfilAdmin extends StatelessWidget {
  const _ProfilAdmin({required this.ringkas});
  final bool ringkas;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final admin = auth.pengguna;
    final nama = admin?.nama ?? 'Admin';
    final keluar = IconButton(
      tooltip: 'Keluar',
      onPressed: auth.keluar,
      icon: const Icon(LucideIcons.logOut, size: 18),
      color: AdminColors.muted,
      style: IconButton.styleFrom(minimumSize: const Size(40, 40)),
    );
    if (ringkas) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(message: nama, child: Inisial(nama, dark: true)),
          const SizedBox(height: 6),
          keluar,
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: AdminColors.subtle,
        borderRadius: AdminRadii.tileAll,
      ),
      child: Row(
        children: [
          Inisial(nama, dark: true),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: AdminText.tableStrong,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  admin?.jabatan ?? '',
                  style: AdminText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          keluar,
        ],
      ),
    );
  }
}

/// Area halaman. Selama data pertama dimuat atau bila gagal, halaman
/// diganti status memuat/galat (sidebar tetap bisa dipakai).
class _Konten extends StatelessWidget {
  const _Konten({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    return switch (store.status) {
      StatusMuat.siap => SelectionArea(child: child),
      StatusMuat.memuat => const _StatusPanel(
        ikon: null,
        judul: 'Memuat data…',
        isi: 'Mengambil antrian terbaru.',
      ),
      StatusMuat.gagal => _StatusPanel(
        ikon: LucideIcons.cloudOff,
        judul: 'Data gagal dimuat',
        isi: store.galat ?? 'Coba lagi beberapa saat lagi.',
        aksi: InkButton(
          label: 'Coba lagi',
          icon: LucideIcons.refreshCw,
          onPressed: store.muat,
        ),
      ),
    };
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.ikon,
    required this.judul,
    required this.isi,
    this.aksi,
  });

  /// Null: tampilkan indikator berputar.
  final IconData? ikon;
  final String judul;
  final String isi;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AdminColors.panel,
      borderRadius: AdminRadii.panelAll,
    ),
    alignment: Alignment.center,
    padding: const EdgeInsets.all(24),
    child: Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: ikon == null
                ? const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AdminColors.dangerSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(ikon, size: 22, color: AdminColors.danger),
                  ),
          ),
          const SizedBox(height: 14),
          Text(judul, style: AdminText.panelTitle, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(isi, style: AdminText.caption, textAlign: TextAlign.center),
          if (aksi != null) ...[const SizedBox(height: 18), aksi!],
        ],
      ),
    ),
  );
}

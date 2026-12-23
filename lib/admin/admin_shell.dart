import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:lucide_icons_flutter/lucide_icons_500.dart';
import 'package:provider/provider.dart';

import 'admin_store.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'data/auth_service.dart';

class _Menu {
  const _Menu(this.path, this.label, this.icon, this.iconAktif, [this.hitung]);
  final String path;
  final String label;
  final IconData icon;

  /// Varian stroke lebih tebal untuk menu yang sedang dibuka.
  final IconData iconAktif;

  /// Jumlah item yang menunggu tindakan (badge di sidebar).
  final int Function(AdminStore s)? hitung;
}

final _menu = <_Menu>[
  const _Menu(
    '/',
    'Beranda',
    LucideIcons300.layoutDashboard,
    LucideIcons500.layoutDashboard,
  ),
  _Menu(
    '/verifikasi',
    'Verifikasi bayar',
    LucideIcons300.receiptText,
    LucideIcons500.receiptText,
    (s) => s.verifikasiMenunggu.length,
  ),
  _Menu(
    '/tempat',
    'Verifikasi tempat',
    LucideIcons300.store,
    LucideIcons500.store,
    (s) => s.tempatMenunggu.length,
  ),
  _Menu(
    '/refund',
    'Refund',
    LucideIcons300.undo2,
    LucideIcons500.undo2,
    (s) => s.refundMenunggu.length,
  ),
  _Menu(
    '/pencairan',
    'Pencairan mitra',
    LucideIcons300.wallet,
    LucideIcons500.wallet,
    (s) => s.pencairanMenunggu.length,
  ),
  _Menu(
    '/sengketa',
    'Sengketa',
    LucideIcons300.shieldAlert,
    LucideIcons500.shieldAlert,
    (s) => s.sengketaPerluTindakan.length,
  ),
  const _Menu(
    '/booking',
    'Semua booking',
    LucideIcons300.calendarDays,
    LucideIcons500.calendarDays,
  ),
  const _Menu(
    '/force-majeure',
    'Force majeure',
    LucideIcons300.cloudLightning,
    LucideIcons500.cloudLightning,
  ),
  const _Menu('/ulasan', 'Ulasan', LucideIcons300.star, LucideIcons500.star),
  const _Menu(
    '/voucher',
    'Kode voucher',
    LucideIcons300.ticket,
    LucideIcons500.ticket,
  ),
  const _Menu(
    '/pengguna',
    'Pengguna',
    LucideIcons300.users,
    LucideIcons500.users,
  ),
  const _Menu(
    '/log',
    'Log aktivitas',
    LucideIcons300.scrollText,
    LucideIcons500.scrollText,
  ),
  const _Menu(
    '/pengaturan/pembayaran',
    'Pengaturan pembayaran',
    LucideIcons300.qrCode,
    LucideIcons500.qrCode,
  ),
  _Menu(
    '/chat',
    'Chat bantuan',
    LucideIcons300.messagesSquare,
    LucideIcons500.messagesSquare,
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
    final halaman = _menu.firstWhere(
      (m) => m.path == '/' ? location == '/' : location.startsWith(m.path),
      orElse: () => _menu.first,
    );
    return Title(
      title: '${halaman.label} · Rapatin Admin',
      color: AdminColors.ink,
      child: Scaffold(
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
          ringkas ? const Center(child: TandaRapatin()) : const MerekRapatin(),
          const SizedBox(height: 28),
          // Bisa digulir: di layar pendek daftar menu tidak terpotong.
          Expanded(
            child: ListView(
              children: [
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
              ],
            ),
          ),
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
    // Menu aktif: latar latte lembut + ikon lebih tebal (sama seperti
    // indikator bottom nav di aplikasi), bukan blok cokelat penuh.
    final fg = aktif ? AdminColors.ink : AdminColors.muted;
    final ikon = aktif ? menu.iconAktif : menu.icon;
    final badge = jumlah == 0
        ? null
        : Container(
            constraints: const BoxConstraints(minWidth: 20),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AdminColors.ink,
              borderRadius: AdminRadii.pillAll,
            ),
            child: Text(
              '$jumlah',
              textAlign: TextAlign.center,
              style: AdminText.label.copyWith(
                fontSize: 11,
                color: AdminColors.onInk,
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
                Icon(ikon, size: 20, color: fg),
                if (jumlah > 0)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AdminColors.ink,
                        borderRadius: AdminRadii.pillAll,
                        border: Border.all(
                          color: AdminColors.panel,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        jumlah > 99 ? '99+' : '$jumlah',
                        textAlign: TextAlign.center,
                        style: AdminText.label.copyWith(
                          fontSize: 10,
                          height: 1.5,
                          color: AdminColors.onInk,
                        ),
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
                Icon(ikon, size: 18, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    menu.label,
                    style: AdminText.body.copyWith(
                      color: aktif ? AdminColors.ink : AdminColors.text,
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
        color: aktif ? AdminColors.inkSoft : Colors.transparent,
        borderRadius: AdminRadii.pillAll,
        child: InkWell(
          borderRadius: AdminRadii.pillAll,
          hoverColor: aktif ? Colors.transparent : AdminColors.subtle,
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
      icon: const Icon(LucideIcons300.logOut, size: 18),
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
        ikon: LucideIcons300.cloudOff,
        judul: 'Data gagal dimuat',
        isi: store.galat ?? 'Coba lagi beberapa saat lagi.',
        aksi: InkButton(
          label: 'Coba lagi',
          icon: LucideIcons300.refreshCw,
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

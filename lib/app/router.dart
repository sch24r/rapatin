import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/di/service_locator.dart';
import '../core/errors.dart';
import '../domain/account.dart';
import '../domain/enums.dart';
import '../domain/venue.dart';
import '../data/repositories/repositories.dart';
import '../features/auth/auth_link_screens.dart';
import '../features/auth/auth_screens.dart';
import '../features/auth/splash_screen.dart';
import '../features/bantuan/bantuan_screens.dart';
import '../features/mitra/mitra_booking_screens.dart';
import '../features/mitra/mitra_detail_tempat_screen.dart';
import '../features/mitra/mitra_edit_profil_screen.dart';
import '../features/mitra/mitra_onboarding_screens.dart';
import '../features/mitra/mitra_rekening_screen.dart';
import '../features/mitra/mitra_shell.dart';
import '../features/mitra/mitra_tempat_screens.dart';
import '../features/mitra/mitra_uang_screens.dart';
import '../features/mitra/partner_data.dart';
import '../features/penyewa/booking_flow_screens.dart';
import '../features/penyewa/edit_profil_screen.dart';
import '../features/mitra/mitra_laporan_saya_screen.dart';
import '../features/mitra/mitra_penalti_screen.dart';
import '../features/penyewa/peringatan_screen.dart';
import '../features/penyewa/voucher_screen.dart';
import '../features/penyewa/kuitansi_screen.dart';
import '../features/penyewa/payment_screens.dart';
import '../features/penyewa/penyewa_shell.dart';
import '../features/penyewa/renter_data.dart';
import '../features/penyewa/status_screens.dart';
import '../features/penyewa/venue_screens.dart';
import '../features/shared/notifications.dart';
import '../features/shared/ulasan.dart';
import '../widgets/common.dart';

enum Peran { penyewa, mitra }

/// Nama rute aplikasi (path dasar). Rute ber-id: `<dasar>/<id>`; parameter
/// lain lewat query. Bangun lokasi dengan [navPush]/[navGo]/[navReplace].
abstract final class Routes {
  static const splash = '/';
  static const peran = '/peran';

  /// Argumen: [Peran].
  static const login = '/login';
  static const register = '/register';

  /// Argumen: `({String email, Peran peran})`. Layar "Cek emailmu" setelah daftar.
  static const cekEmail = '/cek-email';
  static const lupaPassword = '/lupa-password';

  /// Tujuan tautan email: atur kata sandi baru (sesi pemulihan aktif).
  static const aturSandi = '/atur-sandi';
  static const emailTerkonfirmasi = '/email-terkonfirmasi';

  /// Query `alasan`: `link_expired` | `link_other_device` | …
  static const tautanTidakBerlaku = '/tautan-tidak-berlaku';

  /// Argumen: kampus (String), [Organization] (ubah), atau `true` (tambah).
  static const profilOrganisasi = '/profil-organisasi';

  /// Argumen: indeks tab (int).
  static const penyewa = '/penyewa';

  /// Argumen: id tempat atau [Venue].
  static const detailTempat = '/tempat';
  static const favorit = '/akun/favorit';

  /// Argumen: [Venue] atau `(venue: Venue, roomId: String)`.
  static const pilihSlot = '/slot';

  /// Argumen: [BookingDraft].
  static const checkout = '/checkout';

  /// Argumen untuk rute berikut: id booking.
  static const pembayaran = '/bayar';
  static const detailBooking = '/booking';
  static const kuitansi = '/kuitansi';
  static const rating = '/rating';
  static const notifikasi = '/notifikasi';

  /// Argumen: id tempat.
  static const ulasan = '/ulasan';
  static const mitraUlasan = '/mitra/ulasan';
  static const editProfil = '/akun/edit';
  static const peringatan = '/akun/peringatan';
  static const voucher = '/akun/voucher';

  /// Argumen: [Peran].
  static const bantuan = '/bantuan';
  static const chatAdmin = '/bantuan/chat';

  static const mitraRegister = '/mitra/daftar';

  /// Argumen: nama usaha (String, opsional).
  static const mitraDataTempat = '/mitra/data-tempat';
  static const mitraRekening = '/mitra/rekening';
  static const mitraDetailTempat = '/mitra/detail-tempat';

  /// Argumen: indeks tab (int).
  static const mitra = '/mitra';
  static const mitraDetailBooking = '/mitra/booking';
  static const mitraNotifikasi = '/mitra/notifikasi';

  /// Argumen: [Room] (ubah) atau null (baru).
  static const mitraEditRuang = '/mitra/ruang';
  static const mitraPromo = '/mitra/promo';
  static const mitraMenuPaket = '/mitra/menu-paket';
  static const mitraFotoTempat = '/mitra/foto-tempat';

  /// Argumen: [Promo] (ubah) atau null (baru).
  static const mitraBuatPromo = '/mitra/promo/baru';
  static const mitraPendapatan = '/mitra/pendapatan';
  static const mitraLaporan = '/mitra/laporan';
  static const mitraLaporanSaya = '/mitra/laporan-saya';
  static const mitraPenalti = '/mitra/penalti';
  static const mitraEditProfil = '/mitra/akun/edit';
}

String _q(String path, Map<String, String?> query) {
  final q = {
    for (final e in query.entries)
      if (e.value != null) e.key: e.value!,
  };
  return q.isEmpty ? path : Uri(path: path, queryParameters: q).toString();
}

/// Ubah (rute, argumen) bergaya Navigator menjadi lokasi URL.
String routeLocation(String route, [Object? a]) {
  String id() => switch (a) {
    final String s => s,
    final Venue v => v.id,
    _ => throw ArgumentError('Argumen $route harus berupa id: $a'),
  };
  return switch (route) {
    Routes.login => _q(route, {'peran': (a is Peran ? a : Peran.penyewa).name}),
    Routes.cekEmail => switch (a) {
      final ({String email, Peran peran}) r => _q(route, {
        'email': r.email,
        'peran': r.peran.name,
      }),
      _ => throw ArgumentError('Argumen cekEmail tidak valid: $a'),
    },
    Routes.bantuan || Routes.chatAdmin => _q(route, {
      'peran': (a is Peran ? a : Peran.penyewa).name,
    }),
    Routes.penyewa ||
    Routes.mitra => _q(route, {'tab': a is int && a != 0 ? '$a' : null}),
    Routes.detailTempat ||
    Routes.pembayaran ||
    Routes.detailBooking ||
    Routes.kuitansi ||
    Routes.rating ||
    Routes.ulasan ||
    Routes.mitraUlasan ||
    Routes.mitraDetailBooking => '$route/${id()}',
    Routes.pilihSlot => switch (a) {
      final Venue v => '$route/${v.id}',
      final ({Venue venue, String roomId}) r => _q('$route/${r.venue.id}', {
        'ruang': r.roomId,
      }),
      _ => throw ArgumentError('Argumen pilihSlot tidak valid: $a'),
    },
    Routes.checkout => switch (a) {
      final BookingDraft d => _q('$route/${d.venue.id}', {
        'ruang': d.room.id,
        'mulai': d.startsAt.toIso8601String(),
        'selesai': d.endsAt.toIso8601String(),
      }),
      _ => throw ArgumentError('Argumen checkout tidak valid: $a'),
    },
    Routes.profilOrganisasi => _q(route, {
      if (a is Organization) 'id': a.id,
      if (a == true) 'baru': '1',
      if (a is String && a.isNotEmpty) 'kampus': a,
    }),
    Routes.mitraDataTempat => _q(route, {
      'nama': a is String && a.isNotEmpty ? a : null,
    }),
    Routes.mitraEditRuang => _q(route, {'id': a is Room ? a.id : null}),
    Routes.mitraBuatPromo => _q(route, {'id': a is Promo ? a.id : null}),
    _ => route,
  };
}

/// Setara `Navigator.pushNamed`.
Future<T?> navPush<T extends Object?>(
  BuildContext context,
  String route, {
  Object? arguments,
}) => context.push<T>(routeLocation(route, arguments));

/// Setara `pushNamedAndRemoveUntil(..., (_) => false)`: ganti seluruh tumpukan.
void navGo(BuildContext context, String route, {Object? arguments}) =>
    context.go(routeLocation(route, arguments));

/// Setara `pushReplacementNamed`.
void navReplace(BuildContext context, String route, {Object? arguments}) =>
    context.pushReplacement(routeLocation(route, arguments));

/// Ganti tumpukan dengan [base], lalu buka [route] di atasnya (tombol kembali
/// kembali ke [base]).
void navGoThen(
  BuildContext context,
  String base,
  String route, {
  Object? arguments,
  Object? baseArguments,
}) {
  final router = GoRouter.of(context);
  final target = routeLocation(route, arguments);
  router.go(routeLocation(base, baseArguments));
  WidgetsBinding.instance.addPostFrameCallback((_) => router.push(target));
}

/// Kembali ke layar sebelumnya. Bila layar dibuka langsung (tautan, refresh
/// web) dan tak ada layar di bawahnya, buka [fallback] atau beranda peran,
/// bukan menyisakan layar kosong.
void navBack(BuildContext context, {String? fallback, Object? arguments}) {
  final router = GoRouter.of(context);
  if (router.canPop()) {
    router.pop();
    return;
  }
  final tujuan =
      fallback ?? homeFor(deps.auth.currentUser?.role) ?? Routes.peran;
  router.go(routeLocation(tujuan, arguments));
}

/// Layar khusus tamu (daftar, lupa sandi) dibuka saat sudah masuk: arahkan
/// ke beranda. Dicek sekali saat layar dibuka, jadi alur daftar → profil
/// organisasi (yang masuk di tengah jalan) tidak terganggu.
void keBerandaBilaSudahMasuk(BuildContext context) {
  final home = homeFor(deps.auth.currentUser?.role);
  if (home == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) context.go(home);
  });
}

/// Beranda sesuai peran akun; null bila tak punya beranda (belum masuk/admin).
String? homeFor(UserRole? role) => switch (role) {
  UserRole.renter => Routes.penyewa,
  UserRole.partner => Routes.mitra,
  _ => null,
};

/// Hanya path lokal yang diterima sebagai tujuan setelah masuk.
String? safeDari(String? dari) =>
    dari != null && dari.startsWith('/') && !dari.startsWith('//')
    ? dari
    : null;

const _publicPaths = {
  Routes.splash,
  Routes.peran,
  Routes.login,
  Routes.register,
  Routes.cekEmail,
  Routes.lupaPassword,
  Routes.tautanTidakBerlaku,
  Routes.mitraRegister,
};

bool _isShared(String loc) =>
    loc == Routes.bantuan ||
    loc == Routes.chatAdmin ||
    loc.startsWith('${Routes.ulasan}/');

/// Penjaga rute: anonim hanya rute publik; penyewa tak boleh `/mitra/*`;
/// mitra hanya `/mitra/*` dan rute bersama. Mengembalikan null bila boleh.
String? appRedirect(UserRole? role, Uri uri, {AuthLink? link}) {
  final loc = uri.path;
  // Hasil tautan email menang atas aturan lain: reset kata sandi wajib
  // diselesaikan, dan tautan rusak dijelaskan.
  if (link != null) {
    switch (link.event) {
      case AuthLinkEvent.passwordRecovery:
        return loc == Routes.aturSandi ? null : Routes.aturSandi;
      case AuthLinkEvent.emailConfirmed:
        if (role != null) {
          return loc == Routes.emailTerkonfirmasi
              ? null
              : Routes.emailTerkonfirmasi;
        }
      case AuthLinkEvent.linkInvalid:
        if (loc != Routes.tautanTidakBerlaku) {
          return _q(Routes.tautanTidakBerlaku, {
            if (link.reason != null) 'alasan': link.reason!,
          });
        }
        return null;
    }
  }
  if (loc == Routes.aturSandi || loc == Routes.emailTerkonfirmasi) {
    // Tanpa tautan yang menunggu, layar ini tak bermakna.
    return role == null ? Routes.login : homeFor(role) ?? Routes.peran;
  }
  // Tautan konfirmasi email (`rapatin://auth-callback?...`): supabase_flutter
  // menukar kode jadi sesi sendiri; layar peran meneruskan ke beranda bila
  // sudah masuk.
  if (uri.host == 'auth-callback' || loc == '/auth-callback') {
    return Routes.peran;
  }
  if (role == null || role == UserRole.admin) {
    if (_publicPaths.contains(loc)) return null;
    return _q(Routes.login, {
      'peran': loc.startsWith('/mitra') ? 'mitra' : 'penyewa',
      'dari': uri.toString(),
    });
  }
  final home = homeFor(role)!;
  final isMitraPath = loc == Routes.mitra || loc.startsWith('${Routes.mitra}/');
  // Sudah masuk dengan peran yang dipilih: lewati layar peran/masuk.
  if (loc == Routes.peran) return home;
  if (loc == Routes.login) {
    final want = uri.queryParameters['peran'];
    final cocok = (role == UserRole.renter) == (want != 'mitra');
    // Sudah masuk sebagai peran lain: jangan biarkan masuk lagi di sini.
    if (!cocok) return home;
    final dari = safeDari(uri.queryParameters['dari']);
    if (dari != null) {
      final dariMitra = dari == Routes.mitra || dari.startsWith('/mitra/');
      if (dariMitra == (role == UserRole.partner)) return dari;
    }
    return home;
  }
  if (_publicPaths.contains(loc) || _isShared(loc)) return null;
  if (role == UserRole.renter && isMitraPath) return home;
  if (role == UserRole.partner && !isMitraPath) return home;
  return null;
}

/// Jembatan `AuthRepository` (pendengar biasa) → [Listenable] untuk GoRouter.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh() {
    deps.auth.addListener(notifyListeners);
  }

  @override
  void dispose() {
    deps.auth.removeListener(notifyListeners);
    super.dispose();
  }
}

Peran _peranDari(GoRouterState s) =>
    s.uri.queryParameters['peran'] == 'mitra' ? Peran.mitra : Peran.penyewa;

/// Indeks tab dari query, dibatasi ke 0..[jumlah]-1 (URL rusak → tab pertama).
int _tab(GoRouterState s, int jumlah) {
  final t = int.tryParse(s.uri.queryParameters['tab'] ?? '') ?? 0;
  return t < 0 || t >= jumlah ? 0 : t;
}

/// Peran untuk Bantuan: akun yang masuk menentukan, query hanya untuk tamu.
Peran _peranBantuan(GoRouterState s) => switch (deps.auth.currentUser?.role) {
  UserRole.renter => Peran.penyewa,
  UserRole.partner => Peran.mitra,
  _ => _peranDari(s),
};

GoRouter buildAppRouter({Listenable? refresh}) => GoRouter(
  initialLocation: Routes.splash,
  refreshListenable: refresh ?? _AuthRefresh(),
  redirect: (context, state) => appRedirect(
    deps.auth.currentUser?.role,
    state.uri,
    link: deps.auth.pendingLink,
  ),
  errorBuilder: (context, state) => const _NotFound(),
  routes: [
    GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
    GoRoute(path: Routes.peran, builder: (_, _) => const PilihPeranScreen()),
    GoRoute(
      path: Routes.login,
      builder: (_, s) => LoginScreen(
        peran: _peranDari(s),
        dari: safeDari(s.uri.queryParameters['dari']),
      ),
    ),
    GoRoute(path: Routes.register, builder: (_, _) => const RegisterScreen()),
    GoRoute(
      path: Routes.cekEmail,
      builder: (_, s) => CekEmailScreen(
        email: s.uri.queryParameters['email'] ?? '',
        peran: _peranDari(s),
      ),
    ),
    GoRoute(path: Routes.aturSandi, builder: (_, _) => const AturSandiScreen()),
    GoRoute(
      path: Routes.emailTerkonfirmasi,
      builder: (_, _) => const EmailTerkonfirmasiScreen(),
    ),
    GoRoute(
      path: Routes.tautanTidakBerlaku,
      builder: (_, s) =>
          TautanTidakBerlakuScreen(alasan: s.uri.queryParameters['alasan']),
    ),
    GoRoute(
      path: Routes.lupaPassword,
      builder: (_, _) => const LupaPasswordScreen(),
    ),
    GoRoute(
      path: Routes.profilOrganisasi,
      builder: (_, s) {
        final q = s.uri.queryParameters;
        final id = q['id'];
        if (id == null) {
          return ProfilOrganisasiScreen(
            tambah: q['baru'] == '1',
            kampus: q['kampus'],
          );
        }
        return _WaitFor(
          listenable: renterData,
          ready: () => !renterData.loading,
          builder: (_) {
            final org = renterData.organizations
                .where((o) => o.id == id)
                .firstOrNull;
            if (org == null) return const _NotFound();
            return ProfilOrganisasiScreen(edit: org);
          },
        );
      },
    ),
    GoRoute(
      path: Routes.penyewa,
      builder: (_, s) =>
          PenyewaShell(initialTab: _tab(s, PenyewaShell.tabCount)),
    ),
    GoRoute(
      path: '${Routes.detailTempat}/:id',
      builder: (_, s) => _VenueLoader(
        id: s.pathParameters['id']!,
        builder: (v) => DetailTempatScreen(venue: v),
      ),
    ),
    GoRoute(path: Routes.favorit, builder: (_, _) => const FavoritScreen()),
    GoRoute(
      path: '${Routes.pilihSlot}/:id',
      builder: (_, s) => _VenueLoader(
        id: s.pathParameters['id']!,
        builder: (v) =>
            PilihSlotScreen(venue: v, roomId: s.uri.queryParameters['ruang']),
      ),
    ),
    GoRoute(
      path: '${Routes.checkout}/:id',
      builder: (_, s) => _VenueLoader(
        id: s.pathParameters['id']!,
        builder: (v) {
          final q = s.uri.queryParameters;
          final room = v.rooms.where((r) => r.id == q['ruang']).firstOrNull;
          final mulai = DateTime.tryParse(q['mulai'] ?? '');
          final selesai = DateTime.tryParse(q['selesai'] ?? '');
          if (room == null ||
              mulai == null ||
              selesai == null ||
              !selesai.isAfter(mulai) ||
              mulai.isBefore(appNow())) {
            return const _NotFound();
          }
          return CheckoutScreen(
            draft: BookingDraft(
              venue: v,
              room: room,
              startsAt: mulai,
              endsAt: selesai,
            ),
          );
        },
      ),
    ),
    GoRoute(
      path: '${Routes.pembayaran}/:id',
      builder: (_, s) => PembayaranScreen(bookingId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '${Routes.detailBooking}/:id',
      builder: (_, s) =>
          DetailBookingScreen(bookingId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '${Routes.kuitansi}/:id',
      builder: (_, s) => KuitansiScreen(bookingId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: Routes.notifikasi,
      builder: (_, _) => const NotificationsScreen(role: UserRole.renter),
    ),
    GoRoute(
      path: '${Routes.rating}/:id',
      builder: (_, s) => RatingScreen(bookingId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '${Routes.ulasan}/:id',
      builder: (_, s) => UlasanTempatScreen(venueId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: '${Routes.mitraUlasan}/:id',
      builder: (_, s) => _WaitFor(
        listenable: partnerData,
        ready: () => !partnerData.loading || partnerData.venue != null,
        builder: (_) => partnerData.venue?.id == s.pathParameters['id']
            // Mitra hanya membalas/melaporkan ulasan tempatnya sendiri.
            ? UlasanTempatScreen(
                venueId: s.pathParameters['id']!,
                bisaBalas: true,
              )
            : const _NotFound(),
      ),
    ),
    GoRoute(
      path: Routes.editProfil,
      builder: (_, _) => const EditProfilScreen(),
    ),
    GoRoute(path: Routes.voucher, builder: (_, _) => const VoucherScreen()),
    GoRoute(
      path: Routes.peringatan,
      builder: (_, _) => const PeringatanScreen(),
    ),
    GoRoute(
      path: Routes.bantuan,
      builder: (_, s) => BantuanScreen(peran: _peranBantuan(s)),
    ),
    GoRoute(
      path: Routes.chatAdmin,
      builder: (_, s) => ChatAdminScreen(peran: _peranBantuan(s)),
    ),
    GoRoute(
      path: Routes.mitraRegister,
      builder: (_, _) => const MitraRegisterScreen(),
    ),
    GoRoute(
      path: Routes.mitraRekening,
      builder: (_, _) => const MitraRekeningScreen(),
    ),
    GoRoute(
      path: Routes.mitraDetailTempat,
      builder: (_, _) => const MitraDetailTempatScreen(),
    ),
    GoRoute(
      path: Routes.mitraDataTempat,
      builder: (_, s) =>
          MitraDataTempatScreen(initialName: s.uri.queryParameters['nama']),
    ),
    GoRoute(
      path: Routes.mitra,
      builder: (_, s) => MitraShell(initialTab: _tab(s, MitraShell.tabCount)),
    ),
    GoRoute(
      path: '${Routes.mitraDetailBooking}/:id',
      builder: (_, s) =>
          MitraDetailBookingScreen(bookingId: s.pathParameters['id']!),
    ),
    GoRoute(
      path: Routes.mitraNotifikasi,
      builder: (_, _) => const NotificationsScreen(role: UserRole.partner),
    ),
    GoRoute(
      path: Routes.mitraEditRuang,
      builder: (_, s) {
        final id = s.uri.queryParameters['id'];
        return _WaitFor(
          listenable: partnerData,
          ready: () => !partnerData.loading || partnerData.venue != null,
          builder: (_) {
            final room = partnerData.venue?.rooms
                .where((r) => r.id == id)
                .firstOrNull;
            if (id != null && room == null) return const _NotFound();
            return EditRuangScreen(room: room);
          },
        );
      },
    ),
    GoRoute(path: Routes.mitraPromo, builder: (_, _) => const PromoScreen()),
    GoRoute(
      path: Routes.mitraMenuPaket,
      builder: (_, _) => const MitraMenuPaketScreen(),
    ),
    GoRoute(
      path: Routes.mitraFotoTempat,
      builder: (_, _) => const MitraFotoTempatScreen(),
    ),
    GoRoute(
      path: Routes.mitraBuatPromo,
      builder: (_, s) {
        final id = s.uri.queryParameters['id'];
        return _WaitFor(
          listenable: partnerData,
          ready: () => !partnerData.loading || partnerData.venue != null,
          builder: (_) {
            final promo = partnerData.venue?.promos
                .where((p) => p.id == id)
                .firstOrNull;
            if (id != null && promo == null) return const _NotFound();
            return BuatPromoScreen(promo: promo);
          },
        );
      },
    ),
    GoRoute(
      path: Routes.mitraPendapatan,
      builder: (_, _) => const PendapatanScreen(),
    ),
    GoRoute(
      path: Routes.mitraPenalti,
      builder: (_, _) => const MitraPenaltiScreen(),
    ),
    GoRoute(
      path: Routes.mitraLaporanSaya,
      builder: (_, _) => const MitraLaporanSayaScreen(),
    ),
    GoRoute(
      path: Routes.mitraLaporan,
      builder: (_, _) => const LaporanScreen(),
    ),
    GoRoute(
      path: Routes.mitraEditProfil,
      builder: (_, _) => const MitraEditProfilScreen(),
    ),
  ],
);

/// Muat tempat menurut id sebelum membangun layar (deep link/refresh aman).
class _VenueLoader extends StatefulWidget {
  const _VenueLoader({required this.id, required this.builder});
  final String id;
  final Widget Function(Venue venue) builder;

  @override
  State<_VenueLoader> createState() => _VenueLoaderState();
}

class _VenueLoaderState extends State<_VenueLoader> {
  late Future<Venue> _f = deps.venues.byId(widget.id);
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    // Mitra mengubah tempat/ruang/harga/promo: muat ulang; data lama tetap
    // tampil selagi memuat.
    _sub = deps.venues.changes.listen((_) {
      if (mounted) {
        setState(() {
          _f = deps.venues.byId(widget.id);
        });
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Venue>(
    future: _f,
    builder: (context, snap) {
      if (snap.hasData) return widget.builder(snap.data!);
      if (snap.hasError) {
        return _ErrorPage(
          message: errorMessage(snap.error!),
          onRetry: () => setState(() {
            _f = deps.venues.byId(widget.id);
          }),
        );
      }
      return const _LoadingPage();
    },
  );
}

/// Tunggu data bersama (mis. [renterData]) selesai dimuat.
class _WaitFor extends StatelessWidget {
  const _WaitFor({
    required this.listenable,
    required this.ready,
    required this.builder,
  });
  final Listenable listenable;
  final bool Function() ready;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listenable,
    builder: (context, _) => ready() ? builder(context) : const _LoadingPage(),
  );
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _ErrorPage extends StatelessWidget {
  const _ErrorPage({required this.message, this.onRetry});
  final String message;

  /// Null bila mencoba lagi tidak berguna (mis. halaman memang tidak ada).
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TopBar(title: ''),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            if (onRetry != null)
              FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
            TextButton(
              onPressed: () => context.go(
                homeFor(deps.auth.currentUser?.role) ?? Routes.peran,
              ),
              child: const Text('Ke beranda'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) =>
      const _ErrorPage(message: 'Halaman tidak ditemukan.');
}

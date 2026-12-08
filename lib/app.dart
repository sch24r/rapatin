import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_theme.dart';
import 'domain/enums.dart';
import 'domain/venue.dart';
import 'features/shared/notifications.dart';
import 'features/shared/ulasan.dart';
import 'features/auth/auth_screens.dart';
import 'features/auth/splash_screen.dart';
import 'features/bantuan/bantuan_screens.dart';
import 'features/mitra/mitra_booking_screens.dart';
import 'features/mitra/mitra_detail_tempat_screen.dart';
import 'features/mitra/mitra_edit_profil_screen.dart';
import 'features/mitra/mitra_onboarding_screens.dart';
import 'features/mitra/mitra_rekening_screen.dart';
import 'features/mitra/mitra_shell.dart';
import 'features/mitra/mitra_tempat_screens.dart';
import 'features/mitra/mitra_uang_screens.dart';
import 'features/penyewa/booking_flow_screens.dart';
import 'features/penyewa/edit_profil_screen.dart';
import 'features/penyewa/payment_screens.dart';
import 'features/penyewa/kuitansi_screen.dart';
import 'features/penyewa/penyewa_shell.dart';
import 'features/penyewa/status_screens.dart';
import 'features/penyewa/venue_screens.dart';

enum Peran { penyewa, mitra }

/// Nama rute aplikasi.
abstract final class Routes {
  static const splash = '/';
  static const peran = '/peran';
  static const login = '/login';
  static const register = '/register';
  static const lupaPassword = '/lupa-password';
  static const profilOrganisasi = '/profil-organisasi';

  static const penyewa = '/penyewa';
  static const detailTempat = '/tempat';
  static const favorit = '/akun/favorit';
  static const pilihSlot = '/tempat/slot';
  static const checkout = '/checkout';
  static const pembayaran = '/pembayaran';
  static const detailBooking = '/booking';
  static const kuitansi = '/booking/kuitansi';
  static const notifikasi = '/notifikasi';
  static const rating = '/rating';

  /// Argumen: id tempat.
  static const ulasan = '/ulasan';
  static const mitraUlasan = '/mitra/ulasan';
  static const editProfil = '/akun/edit';

  /// Argumen: [Peran].
  static const bantuan = '/bantuan';
  static const chatAdmin = '/bantuan/chat';

  static const mitraRegister = '/mitra/daftar';
  static const mitraDataTempat = '/mitra/data-tempat';
  static const mitraRekening = '/mitra/rekening';
  static const mitraDetailTempat = '/mitra/detail-tempat';
  static const mitra = '/mitra';
  static const mitraDetailBooking = '/mitra/booking';
  static const mitraNotifikasi = '/mitra/notifikasi';
  static const mitraEditRuang = '/mitra/ruang';
  static const mitraPromo = '/mitra/promo';
  static const mitraMenuPaket = '/mitra/menu-paket';
  static const mitraFotoTempat = '/mitra/foto-tempat';
  static const mitraBuatPromo = '/mitra/promo/baru';
  static const mitraPendapatan = '/mitra/pendapatan';
  static const mitraLaporan = '/mitra/laporan';
  static const mitraEditProfil = '/mitra/akun/edit';
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
  };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Di HP (Android/iOS) scrollbar tidak ditampilkan, termasuk di daftar
    // chip dan carousel horizontal. Di web/desktop tetap terlihat.
    switch (getPlatform(context)) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return child;
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return Scrollbar(
          controller: details.controller,
          thumbVisibility: true,
          child: child,
        );
    }
  }
}

class RapatinApp extends StatelessWidget {
  const RapatinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rapatin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      scrollBehavior: const AppScrollBehavior(),
      // Default ikon status bar gelap (latar app terang). Layar berlatar
      // gelap (splash, foto tempat) memasang AnnotatedRegion sendiri.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: _WebFrame(child: child!),
      ),
      initialRoute: Routes.splash,
      onGenerateRoute: _route,
    );
  }

  static Route<dynamic> _route(RouteSettings s) {
    final arg = s.arguments;
    final Widget page = switch (s.name) {
      Routes.splash => const SplashScreen(),
      Routes.peran => const PilihPeranScreen(),
      Routes.login => LoginScreen(peran: arg is Peran ? arg : Peran.penyewa),
      Routes.register => const RegisterScreen(),
      Routes.lupaPassword => const LupaPasswordScreen(),
      Routes.profilOrganisasi => const ProfilOrganisasiScreen(),
      Routes.penyewa => PenyewaShell(initialTab: arg is int ? arg : 0),
      Routes.detailTempat => DetailTempatScreen(venue: arg as Venue),
      Routes.favorit => const FavoritScreen(),
      Routes.pilihSlot => switch (arg) {
        final Venue v => PilihSlotScreen(venue: v),
        final ({Venue venue, String roomId}) r => PilihSlotScreen(
          venue: r.venue,
          roomId: r.roomId,
        ),
        _ => throw ArgumentError('Argumen pilihSlot tidak valid: $arg'),
      },
      Routes.checkout => CheckoutScreen(draft: arg as BookingDraft),
      Routes.pembayaran => PembayaranScreen(bookingId: arg as String),
      Routes.detailBooking => DetailBookingScreen(bookingId: arg as String),
      Routes.kuitansi => KuitansiScreen(bookingId: arg as String),
      Routes.notifikasi => const NotificationsScreen(role: UserRole.renter),
      Routes.rating => RatingScreen(bookingId: arg as String),
      Routes.ulasan => UlasanTempatScreen(venueId: arg as String),
      Routes.mitraUlasan => UlasanTempatScreen(
        venueId: arg as String,
        bisaBalas: true,
      ),
      Routes.editProfil => const EditProfilScreen(),
      Routes.bantuan => BantuanScreen(
        peran: arg is Peran ? arg : Peran.penyewa,
      ),
      Routes.chatAdmin => ChatAdminScreen(
        peran: arg is Peran ? arg : Peran.penyewa,
      ),
      Routes.mitraRegister => const MitraRegisterScreen(),
      Routes.mitraRekening => const MitraRekeningScreen(),
      Routes.mitraDetailTempat => const MitraDetailTempatScreen(),
      Routes.mitraDataTempat => MitraDataTempatScreen(
        initialName: arg is String ? arg : null,
      ),
      Routes.mitra => MitraShell(initialTab: arg is int ? arg : 0),
      Routes.mitraDetailBooking => MitraDetailBookingScreen(
        bookingId: arg as String,
      ),
      Routes.mitraNotifikasi => const NotificationsScreen(
        role: UserRole.partner,
      ),
      Routes.mitraEditRuang => EditRuangScreen(room: arg as Room?),
      Routes.mitraPromo => const PromoScreen(),
      Routes.mitraMenuPaket => const MitraMenuPaketScreen(),
      Routes.mitraFotoTempat => const MitraFotoTempatScreen(),
      Routes.mitraBuatPromo => BuatPromoScreen(
        promo: arg is Promo ? arg : null,
      ),
      Routes.mitraPendapatan => const PendapatanScreen(),
      Routes.mitraLaporan => const LaporanScreen(),
      Routes.mitraEditProfil => const MitraEditProfilScreen(),
      _ => const PilihPeranScreen(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: s);
  }
}

/// Di web layar lebar, tampilan HP dipusatkan dalam bingkai ±430 px.
class _WebFrame extends StatelessWidget {
  const _WebFrame({required this.child});
  final Widget child;
  static const maxWidth = 430.0;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w <= maxWidth + 40) return child;
    return ColoredBox(
      color: const Color(0xFFE9E6DF),
      child: Center(
        child: ClipRect(
          child: SizedBox(
            width: maxWidth,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: Size(maxWidth, MediaQuery.sizeOf(context).height),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

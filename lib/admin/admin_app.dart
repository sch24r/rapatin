import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'admin_shell.dart';
import 'admin_store.dart';
import 'admin_theme.dart';
import 'data/auth_service.dart';
import '../core/di/service_locator.dart';
import '../data/repositories/repositories.dart';
import 'pages/beranda_page.dart';
import 'pages/booking_page.dart';
import 'pages/chat_page.dart';
import 'pages/force_majeure_page.dart';
import 'pages/log_page.dart';
import 'pages/pengguna_page.dart';
import 'pages/sengketa_page.dart';
import 'pages/ulasan_page.dart';
import 'pages/voucher_page.dart';
import 'pages/login_page.dart';
import 'pages/payment_settings_page.dart';
import 'pages/pencairan_page.dart';
import 'pages/refund_page.dart';
import 'pages/tempat_page.dart';
import 'pages/verifikasi_page.dart';
import 'pages/voucher_detail_page.dart';

Page<void> _halaman(GoRouterState state, Widget child) =>
    NoTransitionPage(key: state.pageKey, child: child);

/// Tujuan setelah masuk, dari `?dari=`. Hanya path lokal yang diterima,
/// supaya tautan masuk tidak bisa mengarahkan ke situs lain.
String _tujuanAman(String? dari) =>
    dari != null && dari.startsWith('/') && !dari.startsWith('//') ? dari : '/';

GoRouter buatRouter(AuthService auth) => GoRouter(
  refreshListenable: auth,
  redirect: (context, state) {
    final keLogin = state.matchedLocation == '/login';
    if (!auth.sudahMasuk) {
      if (keLogin) return null;
      final dari = state.uri.toString();
      return dari == '/'
          ? '/login'
          : Uri(path: '/login', queryParameters: {'dari': dari}).toString();
    }
    if (keLogin) return _tujuanAman(state.uri.queryParameters['dari']);
    return null;
  },
  routes: [
    GoRoute(
      path: '/login',
      pageBuilder: (_, s) => _halaman(s, const LoginPage()),
    ),
    ShellRoute(
      builder: (context, state, child) =>
          AdminShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (_, s) => _halaman(s, const BerandaPage()),
        ),
        GoRoute(
          path: '/verifikasi',
          pageBuilder: (_, s) => _halaman(s, const VerifikasiPage()),
        ),
        GoRoute(
          path: '/tempat',
          pageBuilder: (_, s) => _halaman(s, const TempatPage()),
        ),
        GoRoute(
          path: '/refund',
          pageBuilder: (_, s) => _halaman(s, const RefundPage()),
        ),
        GoRoute(
          path: '/pencairan',
          pageBuilder: (_, s) => _halaman(s, const PencairanPage()),
        ),
        GoRoute(
          path: '/booking',
          pageBuilder: (_, s) =>
              _halaman(s, BookingPage(kodeAwal: s.uri.queryParameters['kode'])),
        ),
        GoRoute(
          path: '/sengketa',
          pageBuilder: (_, s) => _halaman(s, const SengketaPage()),
        ),
        GoRoute(
          path: '/force-majeure',
          pageBuilder: (_, s) => _halaman(s, const ForceMajeurePage()),
        ),
        GoRoute(
          path: '/ulasan',
          pageBuilder: (_, s) => _halaman(s, const UlasanPage()),
        ),
        GoRoute(
          path: '/voucher',
          pageBuilder: (_, s) => _halaman(s, const VoucherPage()),
          routes: [
            GoRoute(
              path: ':id',
              pageBuilder: (_, s) =>
                  _halaman(s, VoucherDetailPage(id: s.pathParameters['id']!)),
            ),
          ],
        ),
        GoRoute(
          path: '/pengguna',
          pageBuilder: (_, s) => _halaman(s, const PenggunaPage()),
        ),
        GoRoute(
          path: '/log',
          pageBuilder: (_, s) => _halaman(s, const LogPage()),
        ),
        GoRoute(
          path: '/pengaturan/pembayaran',
          pageBuilder: (_, s) => _halaman(s, const PaymentSettingsPage()),
        ),
        GoRoute(
          path: '/chat',
          pageBuilder: (_, s) => _halaman(s, const ChatPage()),
        ),
      ],
    ),
  ],
);

/// Aplikasi dashboard admin.
///
/// [auth] dan [repository] bisa diganti (mis. tiruan di test). Default: yang
/// dipilih `setupBackend()` (Supabase, atau dummy bila `USE_DUMMY=true`).
class AdminApp extends StatefulWidget {
  const AdminApp({super.key, this.auth, this.repository});

  final AuthService? auth;
  final AdminRepository? repository;

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  late final AuthService _auth = widget.auth ?? RepoAuthService();
  late final AdminStore _store = AdminStore(widget.repository ?? deps.admin);
  late final GoRouter _router = buatRouter(_auth);

  @override
  void initState() {
    super.initState();
    _auth.addListener(_sesiBerubah);
    _sesiBerubah();
  }

  /// Data hanya dimuat selama admin masuk (RLS menolak sebelum login).
  void _sesiBerubah() {
    if (_auth.sudahMasuk) {
      _store.mulai();
    } else {
      _store.berhenti();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_sesiBerubah);
    _router.dispose();
    _store.dispose();
    if (widget.auth == null) _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: _auth),
      ChangeNotifierProvider.value(value: _store),
    ],
    child: MaterialApp.router(
      title: 'Rapatin Admin',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.light(),
      routerConfig: _router,
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'admin_data.dart';
import 'admin_shell.dart';
import 'admin_theme.dart';
import 'pages/beranda_page.dart';
import 'pages/booking_page.dart';
import 'pages/chat_page.dart';
import 'pages/pencairan_page.dart';
import 'pages/refund_page.dart';
import 'pages/tempat_page.dart';
import 'pages/verifikasi_page.dart';

Page<void> _halaman(GoRouterState state, Widget child) =>
    NoTransitionPage(key: state.pageKey, child: child);

final adminRouter = GoRouter(
  routes: [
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
          path: '/chat',
          pageBuilder: (_, s) => _halaman(s, const ChatPage()),
        ),
      ],
    ),
  ],
);

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => AdminStore(),
    child: MaterialApp.router(
      title: 'Rapatin Admin',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.light(),
      routerConfig: adminRouter,
    ),
  );
}

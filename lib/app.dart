import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'app/router.dart';
export 'app/router.dart';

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

class RapatinApp extends StatefulWidget {
  const RapatinApp({super.key});

  @override
  State<RapatinApp> createState() => _RapatinAppState();
}

class _RapatinAppState extends State<RapatinApp> {
  late final GoRouter _router = buildAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Rapatin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Picker tanggal/jam dan label bawaan berbahasa Indonesia.
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: _router,
      // Default ikon status bar gelap (latar app terang). Layar berlatar
      // gelap (splash, foto tempat) memasang AnnotatedRegion sendiri.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: _WebFrame(child: child!),
      ),
    );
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

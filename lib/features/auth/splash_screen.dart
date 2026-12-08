import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../core/di/service_locator.dart';
import '../../domain/enums.dart';
import '../../core/brand.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Foto latar splash: ruang rapat kafe dengan lampu hangat.
const _fotoLatar = AssetImage('assets/images/resto_vip.jpg');

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  /// Lama splash foto tampil, dihitung sejak fotonya siap.
  static const _durasi = Duration(milliseconds: 2000);

  /// Zoom-out pelan pada foto (1,08 → 1,0) selama splash tampil.
  late final _zoom = AnimationController(vsync: this, duration: _durasi);

  bool _mulai = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_mulai) return;
    _mulai = true;
    // Timer baru jalan setelah foto ter-decode, supaya splash foto tidak
    // habis di balik splash native saat aplikasi masih memuat.
    precacheImage(_fotoLatar, context).whenComplete(() {
      if (!mounted) return;
      // Hormati pengaturan "kurangi animasi" di HP.
      if (MediaQuery.disableAnimationsOf(context)) {
        _zoom.value = 1;
      } else {
        _zoom.forward();
      }
      Future.delayed(_durasi, () {
        if (!mounted) return;
        // Sesi tersimpan (Supabase) langsung ke beranda sesuai peran.
        final tujuan = switch (deps.auth.currentUser?.role) {
          UserRole.renter => Routes.penyewa,
          UserRole.partner => Routes.mitra,
          _ => Routes.peran,
        };
        Navigator.of(context).pushReplacementNamed(tujuan);
      });
    });
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final skala = Tween(
      begin: 1.08,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _zoom, curve: Curves.easeOutCubic));
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Foto dibesarkan untuk layar potret; blur tipis menyamarkan
            // pembesaran dan menjaga fokus ke logo.
            ScaleTransition(
              scale: skala,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
                child: Image(
                  image: _fotoLatar,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, sinkron) =>
                      sinkron || frame != null
                      ? child
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            // Gradasi espresso: foto masih terlihat di atas, pekat di bawah.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.55),
                    AppColors.primary.withValues(alpha: 0.72),
                    AppColors.primaryPressed.withValues(alpha: 0.96),
                  ],
                  stops: const [0, 0.5, 1],
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      Brand.logo,
                      semanticLabel: 'Logo Rapatin',
                    ),
                  ),
                  const SizedBox(height: Gap.x20),
                  Text(
                    'RAPATIN',
                    style: AppText.display
                        .tint(Colors.white)
                        .copyWith(letterSpacing: 3),
                  ),
                  const SizedBox(height: Gap.x4),
                  Text(
                    'Satu slip, semua beres.',
                    style: AppText.body.tint(AppColors.primarySoft),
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

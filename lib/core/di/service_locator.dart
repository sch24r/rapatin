import 'package:get_it/get_it.dart';

import '../../data/dummy/in_memory_backend.dart';
import '../../data/dummy/in_memory_repositories.dart';
import '../../data/dummy/seed_data.dart';
import '../../data/repositories/repositories.dart';
import '../config/app_config.dart';
import '../photo_store.dart';
import '../storage/file_storage.dart';

/// Kumpulan dependensi aplikasi. Semua ViewModel memintanya lewat `get_it`
/// (di luar widget tree) atau `Provider` (di dalam).
class AppDependencies {
  AppDependencies({
    required this.config,
    required this.auth,
    required this.organizations,
    required this.venues,
    required this.bookings,
    required this.payouts,
    required this.notifications,
    required this.favorites,
    required this.settings,
    required this.admin,
    required this.support,
    required this.storage,
    this.backend,
  });

  final AppConfig config;
  final AuthRepository auth;
  final OrganizationRepository organizations;
  final VenueRepository venues;
  final BookingRepository bookings;
  final PayoutRepository payouts;
  final NotificationRepository notifications;
  final FavoriteRepository favorites;
  final SettingsRepository settings;
  final AdminRepository admin;
  final SupportRepository support;
  final FileStorage storage;

  /// Hanya ada pada mode dummy; dipakai panel dev untuk memajukan jam.
  final InMemoryBackend? backend;

  /// Jam aplikasi. Mode dummy memakai jam backend (bisa dimajukan panel dev).
  DateTime now() => backend?.clockNow ?? DateTime.now();

  /// Backend in-memory berisi [SeedData]. [clock] bisa diganti di test.
  factory AppDependencies.dummy({
    AppConfig config = const AppConfig(),
    DateTime Function()? clock,
    bool withQris = true,
    Duration latency = const Duration(milliseconds: 250),
  }) {
    final now = (clock ?? DateTime.now)();
    final db = InMemoryBackend(clock: clock);
    SeedData.load(db, now: now, withQris: withQris);
    final auth = InMemoryAuthRepository(db, latency: latency);
    return AppDependencies(
      config: config,
      auth: auth,
      organizations: InMemoryOrganizationRepository(db, auth),
      venues: InMemoryVenueRepository(db, auth),
      bookings: InMemoryBookingRepository(db, auth),
      payouts: InMemoryPayoutRepository(db, auth),
      notifications: InMemoryNotificationRepository(db, auth),
      favorites: InMemoryFavoriteRepository(db, auth),
      settings: InMemorySettingsRepository(db),
      admin: InMemoryAdminRepository(db, auth),
      support: InMemorySupportRepository(db, auth),
      storage: InMemoryFileStorage(photoStore),
      backend: db,
    );
  }
}

final getIt = GetIt.instance;

/// Daftarkan dependensi. Dipanggil sekali di `main`. [deps] opsional (test).
void setupLocator({AppConfig? config, AppDependencies? deps}) {
  if (getIt.isRegistered<AppDependencies>()) {
    getIt.unregister<AppDependencies>();
  }
  final cfg = config ?? AppConfig.fromEnvironment();
  // Integrasi Supabase menyusul: saat ini selalu backend dummy.
  final d = deps ?? AppDependencies.dummy(config: cfg);
  getIt.registerSingleton<AppDependencies>(d);
  photoResolver = d.storage.imageOf;
}

AppDependencies get deps => getIt<AppDependencies>();

/// Jam aplikasi saat ini (lihat [AppDependencies.now]).
DateTime appNow() => deps.now();

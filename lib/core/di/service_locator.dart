import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/dummy/in_memory_backend.dart';
import '../../data/supabase/supabase_admin_repository.dart';
import '../../data/supabase/supabase_auth_repository.dart';
import '../../data/supabase/supabase_repositories.dart';
import '../storage/supabase_file_storage.dart';
import '../wib.dart';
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
    required this.vouchers,
    required this.storage,
    this.backend,
    this.clock,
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
  final VoucherRepository vouchers;
  final FileStorage storage;

  /// Hanya ada pada mode dummy; dipakai panel dev untuk memajukan jam.
  final InMemoryBackend? backend;

  /// Jam khusus (mode Supabase: jam server dalam WIB). Null = jam perangkat.
  final DateTime Function()? clock;

  /// Jam aplikasi. Mode dummy memakai jam backend (bisa dimajukan panel dev).
  DateTime now() => backend?.clockNow ?? clock?.call() ?? DateTime.now();

  /// Backend Supabase. [client] sudah diinisialisasi (`Supabase.initialize`);
  /// [serverOffset] = jam server − jam perangkat (lihat [selarasJamServer]).
  factory AppDependencies.supabase({
    required AppConfig config,
    required SupabaseClient client,
    Duration serverOffset = Duration.zero,
  }) {
    final storage = SupabaseFileStorage(client);
    return AppDependencies(
      config: config,
      auth: SupabaseAuthRepository(client),
      organizations: SupabaseOrganizationRepository(client),
      venues: SupabaseVenueRepository(client),
      bookings: SupabaseBookingRepository(client, storage),
      payouts: SupabasePayoutRepository(client),
      notifications: SupabaseNotificationRepository(client),
      favorites: SupabaseFavoriteRepository(client),
      settings: SupabaseSettingsRepository(client),
      admin: SupabaseAdminRepository(client),
      support: SupabaseSupportRepository(client),
      vouchers: SupabaseVoucherRepository(client),
      storage: storage,
      clock: () => wibDariInstan(DateTime.now().add(serverOffset)),
    );
  }

  /// Backend in-memory berisi [SeedData]. [clock] bisa diganti di test.
  factory AppDependencies.dummy({
    AppConfig config = const AppConfig(useDummy: true, demoMode: true),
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
      vouchers: InMemoryVoucherRepository(db, auth),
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
  final d = deps ?? AppDependencies.dummy(config: cfg);
  getIt.registerSingleton<AppDependencies>(d);
  photoResolver = d.storage.imageOf;
}

AppDependencies get deps => getIt<AppDependencies>();

/// Jam aplikasi saat ini (lihat [AppDependencies.now]).
DateTime appNow() => deps.now();

/// Pasang backend sesuai [AppConfig]: Supabase bila `USE_DUMMY=false` dan URL
/// + kunci terisi, selain itu dummy. Dipanggil di `main` sebelum `runApp`.
Future<void> setupBackend({AppConfig? config}) async {
  final cfg = config ?? AppConfig.fromEnvironment();
  if (cfg.useDummy) {
    setupLocator(config: cfg);
    return;
  }
  if (!cfg.hasSupabase) {
    throw StateError(
      'USE_DUMMY=false tetapi SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY kosong. '
      'Isi lewat --dart-define-from-file=.env.json (lihat .env.json.example).',
    );
  }
  await Supabase.initialize(
    url: cfg.supabaseUrl,
    publishableKey: cfg.supabasePublishableKey,
    // Web: tautan email diproses `handleAuthLink` di bawah (setelah repository
    // berlangganan), supaya hasilnya — termasuk galat — sampai ke layar.
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: !kIsWeb),
  );
  final client = Supabase.instance.client;
  final offset = await selarasJamServer(client);
  final d = AppDependencies.supabase(
    config: cfg,
    client: client,
    serverOffset: offset,
  );
  setupLocator(config: cfg, deps: d);
  if (kIsWeb) await d.auth.handleAuthLink(Uri.base);
  await d.auth.restore();
}

/// Selisih jam server dengan jam perangkat. Gagal (offline) → nol.
Future<Duration> selarasJamServer(SupabaseClient client) async {
  try {
    final t0 = DateTime.now();
    final res = await client.rpc('server_now');
    final t1 = DateTime.now();
    final server = DateTime.parse(res as String);
    final tengah = t0.add(t1.difference(t0) ~/ 2);
    return server.difference(tengah);
  } catch (_) {
    return Duration.zero;
  }
}

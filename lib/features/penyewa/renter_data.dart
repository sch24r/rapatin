import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../data/filter_pencarian.dart';
import '../../domain/account.dart';
import '../../domain/booking.dart';
import '../../domain/venue.dart';

/// Data bersama sisi penyewa: tempat, booking, organisasi aktif, favorit.
/// Dimuat ulang saat repository berubah atau akun ganti.
class RenterData extends ChangeNotifier {
  RenterData() {
    deps.auth.addListener(_onAuth);
    _subs = [
      deps.venues.changes.listen((_) => refresh()),
      deps.bookings.changes.listen((_) => refresh()),
      deps.organizations.changes.listen((_) => refresh()),
      deps.favorites.changes.listen((_) => refresh()),
    ];
    _onAuth();
  }

  late final List<StreamSubscription<void>> _subs;
  String? _userId;

  List<Venue> venues = const [];
  List<BookingView> bookings = const [];
  List<Organization> organizations = const [];
  Organization? activeOrganization;
  final favorites = ValueNotifier<Set<String>>(<String>{});

  /// Pencarian terakhir (terbaru dulu, maks. [maxRecent]); hanya di sesi ini.
  final recentSearches = ValueNotifier<List<FilterPencarian>>(const []);
  static const maxRecent = 3;
  bool loading = true;
  Object? error;

  /// Sudah ada data yang bisa ditampilkan (penyegaran gagal tidak menghapusnya).
  bool get hasData =>
      venues.isNotEmpty || bookings.isNotEmpty || organizations.isNotEmpty;

  Profile? get user => deps.auth.currentUser;

  void _onAuth() {
    final id = user?.id;
    if (id == _userId) return;
    _userId = id;
    venues = const [];
    bookings = const [];
    organizations = const [];
    activeOrganization = null;
    favorites.value = <String>{};
    recentSearches.value = const [];
    loading = id != null;
    notifyListeners();
    if (id != null) refresh();
  }

  Future<void> refresh() async {
    if (user == null) return;
    try {
      final r = await Future.wait([
        deps.venues.listVerified(),
        deps.bookings.forRenter(),
        deps.organizations.mine(),
        deps.favorites.ids(),
      ]);
      venues = r[0] as List<Venue>;
      bookings = r[1] as List<BookingView>;
      organizations = r[2] as List<Organization>;
      favorites.value = r[3] as Set<String>;
      final keep = organizations.where((o) => o.id == activeOrganization?.id);
      activeOrganization = keep.isNotEmpty
          ? keep.first
          : (organizations.isEmpty ? null : organizations.first);
      error = null;
    } catch (e) {
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  void selectOrganization(Organization o) {
    activeOrganization = o;
    notifyListeners();
  }

  /// Catat pencarian yang dijalankan penyewa; kriteria sama tidak digandakan
  /// dan pencarian tanpa orang/tanggal/jam tidak dicatat.
  void addRecentSearch(FilterPencarian f) {
    if (f.orang == null && f.tanggal == null && f.waktu == null) return;
    bool sama(FilterPencarian o) =>
        o.orang == f.orang && o.tanggal == f.tanggal && o.waktu == f.waktu;
    recentSearches.value = [
      f,
      ...recentSearches.value.where((o) => !sama(o)),
    ].take(maxRecent).toList();
  }

  /// Ubah favorit langsung di layar (optimistis), lalu simpan ke repository;
  /// bila gagal, kembalikan ke keadaan semula.
  void toggleFavorite(String venueId) {
    final awal = favorites.value;
    final s = {...awal};
    final tambah = !s.remove(venueId);
    if (tambah) s.add(venueId);
    favorites.value = s;
    final simpan = tambah
        ? deps.favorites.add(venueId)
        : deps.favorites.remove(venueId);
    simpan.catchError((_) {
      favorites.value = awal;
    });
  }

  /// Booking yang masih berjalan, terdekat lebih dulu.
  List<BookingView> get current =>
      bookings.where((b) => !b.status.isTerminal).toList()
        ..sort((a, b) => a.booking.startsAt.compareTo(b.booking.startsAt));

  /// Selesai / batal / ditolak / kedaluwarsa, terbaru lebih dulu.
  List<BookingView> get history =>
      bookings.where((b) => b.status.isTerminal).toList()
        ..sort((a, b) => b.booking.startsAt.compareTo(a.booking.startsAt));

  /// Booking lunas terdekat yang belum dimulai (kartu "Berikutnya").
  BookingView? get next {
    final now = appNow();
    final l = current.where((b) => b.booking.endsAt.isAfter(now)).toList();
    return l.isEmpty ? null : l.first;
  }

  Venue? venueById(String id) {
    for (final v in venues) {
      if (v.id == id) return v;
    }
    return null;
  }

  @override
  void dispose() {
    deps.auth.removeListener(_onAuth);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}

RenterData? _instance;

/// Instans tunggal selama aplikasi berjalan.
RenterData get renterData => _instance ??= RenterData();

/// Dipakai test untuk memulai dari kondisi bersih.
void resetRenterData() {
  _instance?.dispose();
  _instance = null;
}

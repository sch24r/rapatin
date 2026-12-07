import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/di/service_locator.dart';
import '../../domain/account.dart';
import '../../domain/booking.dart';
import '../../domain/enums.dart';
import '../../domain/venue.dart';

/// Data bersama sisi mitra: tempat milik mitra, booking masuk, payout, blokir slot.
class PartnerData extends ChangeNotifier {
  PartnerData() {
    deps.auth.addListener(_onAuth);
    _subs = [
      deps.venues.changes.listen((_) => refresh()),
      deps.bookings.changes.listen((_) => refresh()),
      deps.payouts.changes.listen((_) => refresh()),
    ];
    _onAuth();
  }

  late final List<StreamSubscription<void>> _subs;
  String? _userId;

  Venue? venue;
  List<BookingView> bookings = const [];
  List<Payout> payouts = const [];
  List<SlotBlock> blocks = const [];
  bool loading = true;
  Object? error;

  /// Sudah ada data yang bisa ditampilkan (penyegaran gagal tidak menghapusnya).
  bool get hasData =>
      venue != null || bookings.isNotEmpty || payouts.isNotEmpty;

  Profile? get user => deps.auth.currentUser;

  void _onAuth() {
    final id = user?.id;
    if (id == _userId) return;
    _userId = id;
    venue = null;
    bookings = const [];
    payouts = const [];
    blocks = const [];
    loading = id != null;
    notifyListeners();
    if (id != null) refresh();
  }

  Future<void> refresh() async {
    final u = user;
    if (u == null) return;
    try {
      venue = await deps.venues.mine(u.id);
      bookings = await deps.bookings.forPartner();
      payouts = await deps.payouts.forPartner();
      blocks = venue == null ? const [] : await deps.venues.blocks(venue!.id);
      error = null;
    } catch (e) {
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  /// Booking yang menunggu balasan mitra.
  List<BookingView> get needsResponse =>
      bookings
          .where((b) => b.status == BookingStatus.pendingConfirmation)
          .toList()
        ..sort(
          (a, b) =>
              a.booking.responseDeadline.compareTo(b.booking.responseDeadline),
        );

  BookingView? byId(String id) {
    for (final b in bookings) {
      if (b.booking.id == id) return b;
    }
    return null;
  }

  /// Payout yang siap ditransfer admin.
  List<Payout> get ready =>
      payouts.where((p) => p.status == PayoutStatus.ready).toList();

  @override
  void dispose() {
    deps.auth.removeListener(_onAuth);
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}

PartnerData? _instance;

/// Instans tunggal selama aplikasi berjalan.
PartnerData get partnerData => _instance ??= PartnerData();

void resetPartnerData() {
  _instance?.dispose();
  _instance = null;
}

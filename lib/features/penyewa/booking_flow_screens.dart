import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../app.dart';
import '../../core/di/service_locator.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/policy/booking_policy.dart';
import '../../core/policy/booking_rules.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/repositories/repositories.dart';
import '../../domain/booking.dart';
import '../../domain/venue.dart';
import '../../domain/voucher.dart';
import '../../widgets/cards.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import 'penyewa_shell.dart';
import 'renter_data.dart';
import 'voucher_screen.dart';

/// Draf booking dari layar pilih slot ke checkout (belum dikirim ke mitra).
class BookingDraft {
  const BookingDraft({
    required this.venue,
    required this.room,
    required this.startsAt,
    required this.endsAt,
  });
  final Venue venue;
  final Room room;
  final DateTime startsAt;
  final DateTime endsAt;

  double get hours => endsAt.difference(startsAt).inMinutes / 60;

  /// Perkiraan harga. Kode unik baru dibuat saat mitra menerima.
  PriceBreakdown estimate(int guests, [Voucher? voucher]) {
    final roomFee = (room.hourlyRate * hours).round();
    var discount = 0;
    for (final p in venue.promos) {
      if (p.appliesTo(
        roomId: room.id,
        startsAt: startsAt,
        endsAt: endsAt,
        guests: guests,
      )) {
        discount = (roomFee * p.percent / 100).round();
        break;
      }
    }
    final minOrder = room.minOrderPerPerson * guests;
    return PriceBreakdown(
      roomFee: roomFee,
      minOrderTotal: minOrder,
      discount: discount,
      // Voucher tak bisa digabung dengan diskon jam sepi.
      voucherDiscount: discount > 0
          ? 0
          : voucher?.discountFor(roomFee + minOrder) ?? 0,
      uniqueCode: 0,
    );
  }
}

/// 11 · Pilih slot: ruang, tanggal, lalu rentang jam (grid 30 menit).
class PilihSlotScreen extends StatefulWidget {
  const PilihSlotScreen({super.key, required this.venue, this.roomId});
  final Venue venue;
  final String? roomId;

  @override
  State<PilihSlotScreen> createState() => _PilihSlotScreenState();
}

class _PilihSlotScreenState extends State<PilihSlotScreen> {
  /// null = sedang dicek. Tanpa QRIS, penyewa tidak boleh lanjut ke checkout.
  bool? _qrisAda;
  late List<Room> _ruangAktif = _aktif();

  List<Room> _aktif() => widget.venue.rooms.where((r) => r.isActive).toList();

  @override
  void didUpdateWidget(PilihSlotScreen old) {
    super.didUpdateWidget(old);
    // Data tempat disegarkan (mitra mengubah ruang): pakai daftar terbaru.
    _ruangAktif = _aktif();
    if (_room >= _ruangAktif.length) _room = 0;
  }

  late int _room = _indexAwal();
  late DateTime _tanggal = _tanggalAwal();
  DateTime? _mulai;
  DateTime? _selesai; // eksklusif
  String? _pesan;
  List<BusySlot> _busy = const [];
  bool _memuat = true;

  /// Slot terisi gagal dimuat: grid disembunyikan supaya slot yang sudah
  /// dipesan orang lain tidak tampak kosong.
  bool _gagalMuat = false;

  int _indexAwal() {
    final i = _ruangAktif.indexWhere((r) => r.id == widget.roomId);
    return i >= 0 ? i : 0;
  }

  /// Hari terdekat yang masih bisa dipesan (lead time 3 jam).
  DateTime _tanggalAwal() {
    final now = appNow();
    var d = DateUtils.dateOnly(now);
    for (var i = 0; i < 14; i++) {
      final cand = d.add(Duration(days: i));
      if (widget.venue.closedWeekdays.contains(cand.weekday)) continue;
      final close = cand.add(Duration(minutes: widget.venue.closeMinute));
      if (close.isAfter(
        now.add(const Duration(minutes: BookingPolicy.minLeadMinutes + 60)),
      )) {
        return cand;
      }
    }
    return d;
  }

  @override
  void initState() {
    super.initState();
    deps.settings
        .paymentSettings()
        .then((s) {
          if (mounted) setState(() => _qrisAda = s.hasQris);
        })
        .catchError((_) {
          if (mounted) setState(() => _qrisAda = false);
        });
    _muatBusy();
    // Slot terisi berubah (penyewa lain memesan, mitra memblokir): segarkan
    // diam-diam tanpa menggeser pilihan.
    _subs = [
      deps.bookings.changes.listen((_) => _muatBusy(diam: true)),
      deps.venues.changes.listen((_) => _muatBusy(diam: true)),
    ];
  }

  List<StreamSubscription<void>> _subs = const [];

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Room get room => _ruangAktif[_room];

  Future<void> _muatBusy({bool diam = false}) async {
    if (_ruangAktif.isEmpty || !mounted) return;
    if (!diam) {
      setState(() {
        _memuat = true;
        _gagalMuat = false;
      });
    }
    try {
      final b = await deps.venues.busySlots(room.id, _tanggal);
      if (mounted) setState(() => _busy = b);
    } catch (e) {
      if (mounted && !diam) setState(() => _gagalMuat = true);
    } finally {
      if (mounted && !diam) setState(() => _memuat = false);
    }
  }

  DateTime _at(int minute) => DateTime(
    _tanggal.year,
    _tanggal.month,
    _tanggal.day,
  ).add(Duration(minutes: minute));

  static const _step = Duration(minutes: BookingPolicy.slotMinutes);

  bool _bentrok(DateTime s, DateTime e) =>
      _busy.any((b) => BookingRules.slotsConflict(s, e, b.startsAt, b.endsAt));

  bool _terlaluDekat(DateTime s) =>
      s.difference(appNow()).inMinutes < BookingPolicy.minLeadMinutes;

  bool _tutup() => widget.venue.closedWeekdays.contains(_tanggal.weekday);

  void _tapSlot(DateTime t) {
    setState(() {
      _pesan = null;
      final m = _mulai;
      final akhirSlot = t.add(_step);
      if (m == null || t.isBefore(m)) {
        _mulai = t;
        _selesai = akhirSlot;
        return;
      }
      if (t == m) {
        _mulai = null;
        _selesai = null;
        return;
      }
      // Ketuk di dalam rentang: rentang dipendekkan sampai slot itu.
      if (t.isBefore(_selesai!)) {
        _selesai = akhirSlot;
        return;
      }
      // Ketuk sesudah rentang: rentang diperpanjang (dicek di bawah).
      if (_bentrok(m, akhirSlot)) {
        _pesan = 'Rentang ini melewati slot yang sudah terisi. Pilih jam lain.';
      } else if (akhirSlot.difference(m).inMinutes >
          room.maxDurationHours * 60) {
        _pesan =
            'Ruang ${room.name} maksimal ${room.maxDurationHours} jam per booking.';
      } else {
        _selesai = akhirSlot;
      }
    });
  }

  Promo? _promoUntuk(DateTime t) {
    for (final p in widget.venue.promos) {
      if (!p.isActive) continue;
      if (p.roomIds.isNotEmpty && !p.roomIds.contains(room.id)) continue;
      if (!p.weekdays.contains(t.weekday)) continue;
      final m = t.hour * 60 + t.minute;
      if (m >= p.startMinute && m < p.endMinute) return p;
    }
    return null;
  }

  SlotState _state(DateTime t) {
    final akhir = t.add(_step);
    if (_terlaluDekat(t) || _bentrok(t, akhir)) return SlotState.terisi;
    if (_mulai != null && !t.isBefore(_mulai!) && t.isBefore(_selesai!)) {
      return SlotState.dipilih;
    }
    if (_promoUntuk(t) != null) return SlotState.promo;
    return SlotState.kosong;
  }

  bool get _durasiCukup =>
      _mulai != null &&
      _selesai!.difference(_mulai!).inMinutes >=
          BookingPolicy.minDurationMinutes;

  @override
  Widget build(BuildContext context) {
    final v = widget.venue;
    if (_ruangAktif.isEmpty) {
      return const Scaffold(
        appBar: TopBar(title: 'Pilih slot'),
        body: Center(child: Text('Belum ada ruang yang bisa dipesan.')),
      );
    }
    final adaPilihan = _mulai != null;
    final slots = <DateTime>[
      for (
        var m = v.openMinute;
        m + BookingPolicy.slotMinutes <= v.closeMinute;
        m += BookingPolicy.slotMinutes
      )
        _at(m),
    ];
    final menit = adaPilihan ? _selesai!.difference(_mulai!).inMinutes : 0;
    return Scaffold(
      appBar: const TopBar(title: 'Pilih slot'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: Gap.x8),
            child: Row(
              children: [
                for (var i = 0; i < _ruangAktif.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: Gap.x8),
                    child: PillChip(
                      label: i == _room
                          ? '${_ruangAktif[i].name} · ${_ruangAktif[i].capacityMin}–${_ruangAktif[i].capacityMax}'
                          : _ruangAktif[i].name,
                      selected: i == _room,
                      onTap: () {
                        setState(() {
                          _room = i;
                          _pesan = null;
                          _mulai = _selesai = null;
                        });
                        _muatBusy();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Gap.x12),
          _Kalender(
            selected: _tanggal,
            tutup: widget.venue.closedWeekdays.toSet(),
            onSelect: (d) {
              setState(() {
                _tanggal = d;
                _mulai = _selesai = null;
                _pesan = null;
              });
              _muatBusy();
            },
          ),
          const SizedBox(height: Gap.x16),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: const [
              _Legend(AppColors.card, AppColors.border, 'Kosong'),
              _Legend(
                AppColors.neutralSoft,
                AppColors.neutralSoft,
                'Terisi / tidak tersedia',
              ),
              _Legend(AppColors.accentSoft, AppColors.accent, 'Promo'),
              _Legend(AppColors.primary, AppColors.primary, 'Dipilih'),
            ],
          ),
          const SizedBox(height: Gap.x16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jam · ${tanggalPendek(_tanggal)}',
                  style: AppText.h3,
                ),
              ),
              if (adaPilihan)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: Radii.pillAll,
                  ),
                  child: Text(
                    '${jamRentang(_mulai!, _selesai!)} · ${_labelDurasi(menit)}',
                    style: AppText.label,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Ketuk jam mulai, lalu jam terakhir. Slot per 30 menit, minimal 1 jam, '
            'dengan jeda ${BookingPolicy.cleaningBufferMinutes} menit antar booking.',
            style: AppText.caption,
          ),
          const SizedBox(height: Gap.x12),
          if (_tutup())
            const InfoBanner(
              tone: BannerTone.warning,
              message: 'Tempat ini tutup di hari tersebut. Pilih tanggal lain.',
            )
          else if (_memuat)
            const Padding(
              padding: EdgeInsets.all(Gap.x24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_gagalMuat)
            InfoBanner(
              tone: BannerTone.danger,
              message: 'Gagal memuat slot yang sudah terisi.',
              trailing: TextButton(
                onPressed: _muatBusy,
                child: const Text('Coba lagi'),
              ),
            )
          else
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.45,
              children: [
                for (final t in slots)
                  SlotTile(
                    jamLabel: jamMenit(t),
                    state: _state(t),
                    promoLabel: switch (_promoUntuk(t)) {
                      null => null,
                      final p when p.minGuests != null =>
                        '−${p.percent}% ≥${p.minGuests}',
                      final p => '−${p.percent}%',
                    },
                    onTap: () => _tapSlot(t),
                  ),
              ],
            ),
          if (_qrisAda == false) ...[
            const SizedBox(height: Gap.x12),
            const InfoBanner(
              tone: BannerTone.danger,
              message: 'QRIS belum tersedia, jadi pembayaran belum bisa dilakukan. Coba lagi nanti.',
            ),
          ],
          if (_pesan != null) ...[
            const SizedBox(height: Gap.x12),
            InfoBanner(tone: BannerTone.danger, message: _pesan!),
          ],
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adaPilihan
                        ? '${tanggalPendek(_tanggal)} · ${_labelDurasi(menit)}'
                        : 'Belum pilih jam',
                    style: AppText.caption.copyWith(fontSize: 13),
                  ),
                  Text(
                    adaPilihan ? jamRentang(_mulai!, _selesai!) : '–',
                    style: AppText.h2.bold.tint(AppColors.primary),
                  ),
                  if (adaPilihan && !_durasiCukup)
                    Text(
                      'Minimal 1 jam',
                      style: AppText.label.tint(AppColors.danger),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: !_durasiCukup || _qrisAda != true
                    ? null
                    : () => navPush(
                        context,
                        Routes.checkout,
                        arguments: BookingDraft(
                          venue: v,
                          room: room,
                          startsAt: _mulai!,
                          endsAt: _selesai!,
                        ),
                      ),
                child: const Text('Lanjut ke checkout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _labelDurasi(int menit) {
  final j = menit ~/ 60;
  final m = menit % 60;
  if (m == 0) return '$j jam';
  return j == 0 ? '$m menit' : '$j jam $m menit';
}

class _Legend extends StatelessWidget {
  const _Legend(this.bg, this.border, this.label);
  final Color bg;
  final Color border;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: border, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppText.caption.copyWith(fontSize: 13)),
      ],
    );
  }
}

class _Kalender extends StatefulWidget {
  const _Kalender({
    required this.selected,
    required this.onSelect,
    this.tutup = const {},
  });
  final DateTime selected;

  /// Hari tutup tempat (1 = Senin): tidak bisa dipilih.
  final Set<int> tutup;
  final ValueChanged<DateTime> onSelect;

  @override
  State<_Kalender> createState() => _KalenderState();
}

class _KalenderState extends State<_Kalender> {
  late DateTime _bulan = DateTime(widget.selected.year, widget.selected.month);
  late final DateTime _hariIni = DateUtils.dateOnly(appNow());

  @override
  Widget build(BuildContext context) {
    final offset = _bulan.weekday - 1; // Senin = 0
    final jumlahHari = DateUtils.getDaysInMonth(_bulan.year, _bulan.month);
    final bisaMundur = _bulan.isAfter(DateTime(_hariIni.year, _hariIni.month));
    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                onPressed: bisaMundur
                    ? () => setState(
                        () => _bulan = DateTime(_bulan.year, _bulan.month - 1),
                      )
                    : null,
                icon: const Icon(LucideIcons300.chevronLeft, size: 20),
              ),
              Expanded(
                child: Text(
                  '${namaBulan[_bulan.month - 1]} ${_bulan.year}',
                  textAlign: TextAlign.center,
                  style: AppText.h3,
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                onPressed: () => setState(
                  () => _bulan = DateTime(_bulan.year, _bulan.month + 1),
                ),
                icon: const Icon(LucideIcons300.chevronRight, size: 20),
              ),
            ],
          ),
          Row(
            children: [
              for (final h in namaHari)
                Expanded(
                  child: Text(
                    h,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(fontSize: 13),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: offset + jumlahHari,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 44,
            ),
            itemBuilder: (context, i) {
              if (i < offset) return const SizedBox();
              final d = DateTime(_bulan.year, _bulan.month, i - offset + 1);
              final lewat =
                  d.isBefore(_hariIni) || widget.tutup.contains(d.weekday);
              final dipilih = DateUtils.isSameDay(d, widget.selected);
              final hariIni = DateUtils.isSameDay(d, _hariIni);
              return Center(
                child: InkResponse(
                  onTap: lewat ? null : () => widget.onSelect(d),
                  radius: 22,
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dipilih ? AppColors.primary : null,
                      shape: BoxShape.circle,
                      border: hariIni && !dipilih
                          ? Border.all(color: AppColors.primary)
                          : null,
                    ),
                    child: Text(
                      '${d.day}',
                      style: AppText.body.copyWith(
                        color: dipilih
                            ? Colors.white
                            : (lewat ? AppColors.neutral : AppColors.text),
                        fontWeight: dipilih ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 12 · Checkout: kirim permintaan ke mitra.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.draft});
  final BookingDraft draft;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _event = TextEditingController();
  final _notes = TextEditingController();
  late int _guests = _guestAwal();
  bool _setuju = false;
  bool _kirim = false;
  VoucherClaim? _voucher;

  int _guestAwal() {
    final r = widget.draft.room;
    final g = renterData.activeOrganization?.groupSize ?? r.capacityMin;
    return g.clamp(r.capacityMin, r.capacityMax);
  }

  @override
  void dispose() {
    _event.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _acaraDekat =>
      widget.draft.startsAt.difference(appNow()).inHours <
      BookingPolicy.cancelDeadlineHours;

  Future<void> _submit() async {
    final org = renterData.activeOrganization;
    if (org == null) return;
    final d = widget.draft;
    setState(() => _kirim = true);
    BookingView? hasil;
    final ok = await runAction(context, () async {
      hasil = await deps.bookings.create(
        NewBooking(
          organizationId: org.id,
          roomId: d.room.id,
          startsAt: d.startsAt,
          endsAt: d.endsAt,
          guestCount: _guests,
          eventName: _event.text.trim(),
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          voucherId: d.estimate(_guests, _voucher?.voucher).voucherDiscount > 0
              ? _voucher!.voucher.id
              : null,
          acceptedVenueRules: _setuju,
        ),
      );
    });
    if (!mounted) return;
    setState(() => _kirim = false);
    if (ok && hasil != null) {
      navGoThen(
        context,
        Routes.penyewa,
        Routes.detailBooking,
        arguments: hasil!.booking.id,
        baseArguments: PenyewaShell.tabBooking,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final price = d.estimate(_guests, _voucher?.voucher);
    final org = renterData.activeOrganization;
    final siap =
        org != null && _event.text.trim().length >= 3 && _setuju && !_kirim;
    return Scaffold(
      appBar: const TopBar(title: 'Checkout'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, Gap.x8, Gap.x16, Gap.x24),
        children: [
          Row(
            children: [
              Photo(d.venue.coverPhoto, width: 60, height: 60, radius: 12),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.venue.name, style: AppText.h3),
                    Text(
                      'Ruang ${d.room.name} · ${d.room.capacityLabel}',
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                    Text(
                      '${tanggalPendek(d.startsAt)} · ${jamRentang(d.startsAt, d.endsAt)}',
                      style: AppText.label.tint(AppColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.x20),
          const Divider(),
          const SizedBox(height: Gap.x20),
          Text('Detail acara', style: AppText.h2),
          const SizedBox(height: Gap.x16),
          ListenableBuilder(
            listenable: renterData,
            builder: (context, _) => LabeledField(
              key: ValueKey(renterData.activeOrganization?.id),
              label: 'Organisasi',
              initialValue:
                  renterData.activeOrganization?.name ?? 'Belum ada organisasi',
              icon: LucideIcons300.building,
              readOnly: true,
              suffix: const Icon(LucideIcons300.chevronDown, size: 20),
              onTap: () => showPilihOrganisasiSheet(context),
            ),
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Nama acara',
            hint: 'Mis. Rapat koordinasi panitia',
            controller: _event,
            icon: LucideIcons300.notebookPen,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: Gap.x16),
          Text('Jumlah orang', style: AppText.label),
          const SizedBox(height: Gap.x8),
          QtyStepper(
            value: _guests,
            min: d.room.capacityMin,
            max: d.room.capacityMax,
            onChanged: (v) => setState(() => _guests = v),
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Catatan untuk mitra (opsional)',
            controller: _notes,
            maxLines: 3,
          ),
          const SizedBox(height: Gap.x20),
          AppCard(
            padding: EdgeInsets.zero,
            child: MenuTile(
              icon: LucideIcons300.ticket,
              title: _voucher == null
                  ? 'Pakai voucher'
                  : _voucher!.voucher.name,
              subtitle: price.discount > 0
                  ? 'Tidak bisa digabung dengan diskon jam sepi'
                  : _voucher == null
                  ? 'Pilih dari voucher milikmu'
                  : price.voucherDiscount > 0
                  ? 'Hemat ${rupiah(price.voucherDiscount)}'
                  : ruleMessages[_voucher!.voucher.rejection(price.gross)] ??
                        'Voucher tidak dipakai',
              onTap: price.discount > 0
                  ? null
                  : () async {
                      final pilih = await pickVoucher(context);
                      if (pilih != null && mounted) {
                        setState(() => _voucher = pilih.claim);
                      }
                    },
            ),
          ),
          const SizedBox(height: Gap.x16),
          RincianBiaya(
            price: price,
            hours: d.hours,
            guests: _guests,
            label: 'PERKIRAAN',
            estimate: true,
          ),
          const SizedBox(height: Gap.x16),
          InfoBanner(
            message:
                'Mitra mengonfirmasi dulu ketersediaan slot (maks ${BookingPolicy.partnerResponseBusinessMinutes} menit jam buka). '
                '${BookingPolicy.copy.paymentWindowPolicy} Kode unik dikurangkan dari total saat mitra menerima.',
          ),
          if (_acaraDekat) ...[
            const SizedBox(height: Gap.x12),
            InfoBanner(
              tone: BannerTone.warning,
              message: BookingPolicy.copy.noRefundWarning,
            ),
          ],
          const SizedBox(height: Gap.x16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aturan & pembatalan', style: AppText.h3),
                const SizedBox(height: Gap.x8),
                if (d.venue.houseRules != null &&
                    d.venue.houseRules!.isNotEmpty)
                  Text(d.venue.houseRules!, style: AppText.body),
                Text(
                  d.venue.priceIncludesTax
                      ? 'Harga sudah termasuk pajak.'
                      : 'Harga belum termasuk pajak bila berlaku.',
                  style: AppText.caption,
                ),
                Text(BookingPolicy.copy.cancelPolicy, style: AppText.caption),
                Text(
                  BookingPolicy.copy.lateCancelPolicy,
                  style: AppText.caption,
                ),
                const SizedBox(height: Gap.x8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _setuju,
                  onChanged: (v) => setState(() => _setuju = v ?? false),
                  title: Text(
                    'Saya setuju dengan aturan kafe dan kebijakan pembatalan.',
                    style: AppText.body,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        note: 'Status awal: Menunggu konfirmasi dari mitra',
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Perkiraan total',
                    style: AppText.caption.copyWith(fontSize: 13),
                  ),
                  Text(
                    rupiah(price.total),
                    style: AppText.h3.bold.tint(AppColors.primary),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: siap ? _submit : null,
                child: Text(_kirim ? 'Mengirim…' : 'Booking sekarang'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu rincian biaya bergaya slip (dipakai di Checkout & Pembayaran).
class RincianBiaya extends StatelessWidget {
  const RincianBiaya({
    super.key,
    required this.price,
    required this.hours,
    required this.guests,
    required this.label,
    this.estimate = false,
  });

  factory RincianBiaya.forBooking(
    Booking b, {
    Key? key,
    required String label,
  }) => RincianBiaya(
    key: key,
    price: b.price,
    hours: b.durationHours,
    guests: b.guestCount,
    label: label,
  );

  final PriceBreakdown price;
  final double hours;
  final int guests;
  final String label;

  /// Perkiraan: kode unik belum ada.
  final bool estimate;

  @override
  Widget build(BuildContext context) {
    final j = hours == hours.roundToDouble()
        ? hours.round().toString()
        : hours.toStringAsFixed(1).replaceAll('.', ',');
    return Container(
      padding: const EdgeInsets.all(Gap.x16),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: Radii.lgAll,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('RINCIAN BIAYA', style: AppText.monoLabel)),
              Text(label, style: AppText.monoLabel.tint(AppColors.text)),
            ],
          ),
          const SizedBox(height: Gap.x12),
          PriceRow(
            'Sewa ruang · $j jam',
            price.roomFee == 0 ? 'Gratis' : rupiah(price.roomFee),
          ),
          PriceRow('Min. order · $guests orang', rupiah(price.minOrderTotal)),
          if (price.discount > 0)
            PriceRow(
              'Diskon jam sepi',
              '−${rupiah(price.discount)}',
              discount: true,
            ),
          if (price.voucherDiscount > 0)
            PriceRow(
              'Voucher',
              '−${rupiah(price.voucherDiscount)}',
              discount: true,
            ),
          PriceRow('Biaya layanan', rupiah(price.serviceFee)),
          if (!estimate && price.uniqueCode > 0)
            PriceRow(
              'Kode unik',
              '−${rupiah(price.uniqueCode)}',
              discount: true,
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: AppColors.paperLine),
          ),
          PriceRow('Total', rupiah(price.total), total: true),
        ],
      ),
    );
  }
}

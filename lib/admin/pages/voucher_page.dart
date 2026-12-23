import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../domain/voucher.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

/// Kelola kode voucher: buat, ubah, hidupkan/matikan, hapus (lunak).
class VoucherPage extends StatelessWidget {
  const VoucherPage({super.key});

  Future<void> _form(BuildContext context, [Voucher? lama]) async {
    final store = context.read<AdminStore>();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormVoucher(store: store, lama: lama),
    );
  }

  Future<void> _hapus(BuildContext context, Voucher v) async {
    final store = context.read<AdminStore>();
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${v.name}?', style: AdminText.panelTitle),
        content: SizedBox(
          width: 420,
          child: Text(
            'Penyewa yang belum memakainya tidak bisa memakai lagi. Booking '
            'yang sudah memakai tetap dapat potongan. Kode ${v.code} tidak bisa '
            'dipakai ulang.',
            style: AdminText.body,
          ),
        ),
        actions: [
          GhostButton(
            label: 'Batal',
            onPressed: () => Navigator.pop(context, false),
          ),
          InkButton(
            label: 'Hapus',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (ya != true || !context.mounted) return;
    await jalankanAksi(
      context,
      () => store.hapusVoucher(v),
      sukses: '${v.name} dihapus.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final list = store.vouchers;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: 'Kode voucher',
            subtitle: 'Potongan ditanggung Rapatin. Satu kode hanya sekali per penyewa; harga setelah voucher minimal Rp1.000.',
            actions: [
              InkButton(
                label: 'Buat voucher',
                icon: LucideIcons300.plus,
                onPressed: () => _form(context),
              ),
            ],
          ),
          Expanded(
            child: Panel(
              child: list.isEmpty
                  ? const KosongState(
                      icon: LucideIcons300.ticket,
                      judul: 'Belum ada voucher',
                      pesan: 'Buat kode pertama lewat tombol di atas.',
                    )
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final v = list[i];
                        return InkWell(
                          onTap: () => context.go('/voucher/${v.id}'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v.name,
                                        style: AdminText.tableStrong,
                                      ),
                                      Text(
                                        '${v.code} · ${v.benefit}',
                                        style: AdminText.body,
                                      ),
                                      Text(
                                        [
                                          v.newUsersOnly
                                              ? 'Pengguna baru'
                                              : 'Semua pengguna',
                                          v.startsAt == null
                                              ? 'Tanpa batas waktu'
                                              : '${tanggalJam(v.startsAt!)} – ${tanggalJam(v.endsAt!)}',
                                          if (v.useWithinDays != null)
                                            '${v.useWithinDays} hari setelah klaim',
                                          if (v.minSpend != null)
                                            'Min. ${rupiah(v.minSpend!)}',
                                        ].join(' · '),
                                        style: AdminText.caption,
                                      ),
                                      _Ringkasan(store: store, v: v),
                                    ],
                                  ),
                                ),
                                Text(
                                  v.active ? 'Aktif' : 'Mati',
                                  style: AdminText.caption,
                                ),
                                Switch(
                                  value: v.active,
                                  onChanged: (x) => jalankanAksi(
                                    context,
                                    () => store.aktifkanVoucher(v, x),
                                    sukses: x
                                        ? '${v.code} diaktifkan.'
                                        : '${v.code} dimatikan.',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GhostButton(
                                  label: 'Ubah',
                                  icon: LucideIcons300.pencil,
                                  onPressed: () => _form(context, v),
                                ),
                                const SizedBox(width: 8),
                                GhostButton(
                                  label: 'Hapus',
                                  icon: LucideIcons300.trash2,
                                  onPressed: () => _hapus(context, v),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "rugi Rp5.000" / "untung Rp5.000".
String untungRugi(int n) =>
    n < 0 ? 'rugi ${rupiah(-n)}' : 'untung ${rupiah(n)}';

/// Angka klaim, pemakaian, dan untung-rugi satu voucher.
class _Ringkasan extends StatelessWidget {
  const _Ringkasan({required this.store, required this.v});
  final AdminStore store;
  final Voucher v;

  @override
  Widget build(BuildContext context) {
    final booking = store.bookingVoucher(v);
    final lunas = booking.where((b) => b.booking.paidAt != null).length;
    final hasil = store.hasilVoucher(v);
    final kuota = v.quota == null ? '' : '/${v.quota}';
    return Text(
      [
        'Klaim ${store.klaimVoucher(v).length}$kuota',
        'Terpakai $lunas',
        if (booking.length > lunas) 'Belum lunas ${booking.length - lunas}',
        if (lunas > 0) 'Rapatin ${untungRugi(hasil)}',
      ].join(' · '),
      style: AdminText.caption.copyWith(
        color: hasil < 0 ? AdminColors.danger : AdminColors.text,
      ),
    );
  }
}

class _FormVoucher extends StatefulWidget {
  const _FormVoucher({required this.store, this.lama});
  final AdminStore store;
  final Voucher? lama;

  @override
  State<_FormVoucher> createState() => _FormVoucherState();
}

class _FormVoucherState extends State<_FormVoucher> {
  late final Voucher? v = widget.lama;
  late final _code = TextEditingController(text: v?.code);
  late final _name = TextEditingController(text: v?.name);
  late final _value = TextEditingController(
    text: v?.kind == VoucherKind.percent ? '${v!.value}' : _ribuan(v?.value),
  );
  late final _max = TextEditingController(text: _ribuan(v?.maxDiscount));
  late final _days = TextEditingController(text: v?.useWithinDays?.toString());
  late final _minSpend = TextEditingController(text: _ribuan(v?.minSpend));
  late final _quota = TextEditingController(text: v?.quota?.toString());
  late VoucherKind _kind = v?.kind ?? VoucherKind.amount;
  late bool _newOnly = v?.newUsersOnly ?? false;
  late bool _lifetime = v?.startsAt != null;
  late bool _deadline = v?.useWithinDays != null;
  late DateTime _start = v?.startsAt ?? _jam(widget.store.sekarang);
  late DateTime _end = v?.endsAt ?? _start.add(const Duration(days: 30));

  static String? _ribuan(int? n) =>
      n == null ? null : rupiah(n, withPrefix: false);

  static DateTime _jam(DateTime t) => DateTime(t.year, t.month, t.day, t.hour);

  @override
  void dispose() {
    for (final c in [_code, _name, _value, _max, _days, _minSpend, _quota]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime awal) async {
    final d = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(awal),
    );
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  /// Pesan galat pertama, atau null bila isian sah.
  String? get _galat {
    final value = angkaDariTeks(_value.text) ?? 0;
    final nama = _name.text.trim().toLowerCase();
    if (nama.length < 3) return 'Nama voucher minimal 3 karakter.';
    if (widget.store.vouchers.any(
      (o) => o.id != v?.id && o.name.toLowerCase() == nama,
    )) {
      return 'Nama voucher sudah dipakai.';
    }
    if (!RegExp(r'^[A-Za-z0-9]{3,20}$').hasMatch(_code.text.trim())) {
      return 'Kode 3–20 huruf/angka tanpa spasi.';
    }
    if (_kind == VoucherKind.amount) {
      if (value <= 0) return 'Isi nominal potongan.';
    } else {
      if (value < 1 || value > 99) return 'Persen 1–99.';
      if ((angkaDariTeks(_max.text) ?? 0) <= 0) {
        return 'Isi batas maksimum potongan.';
      }
    }
    for (final c in [_minSpend, _quota]) {
      if (c.text.trim().isNotEmpty && (angkaDariTeks(c.text) ?? 0) <= 0) {
        return 'Minimum belanja dan kuota: kosongkan atau isi di atas 0.';
      }
    }
    if (_lifetime && !_end.isAfter(_start)) {
      return 'Waktu selesai harus setelah waktu mulai.';
    }
    if (_deadline) {
      final days = angkaDariTeks(_days.text) ?? 0;
      final maks = _lifetime ? Voucher.maxUseDays(_start, _end) : null;
      if (maks == 0) return 'Masa voucher kurang dari 1 hari.';
      if (days < 1 || (maks != null && days > maks)) {
        return maks == null
            ? 'Isi jumlah hari (minimal 1).'
            : 'Jumlah hari 1–$maks (sesuai masa voucher).';
      }
    }
    return null;
  }

  Future<void> _simpan() async {
    final ok = await jalankanAksi(
      context,
      () => widget.store.simpanVoucher(
        Voucher(
          id: v?.id ?? '',
          code: _code.text.trim().toUpperCase(),
          name: _name.text.trim(),
          kind: _kind,
          value: angkaDariTeks(_value.text)!,
          maxDiscount: _kind == VoucherKind.percent
              ? angkaDariTeks(_max.text)
              : null,
          newUsersOnly: _newOnly,
          active: v?.active ?? true,
          startsAt: _lifetime ? _start : null,
          endsAt: _lifetime ? _end : null,
          useWithinDays: _deadline ? angkaDariTeks(_days.text) : null,
          minSpend: angkaDariTeks(_minSpend.text),
          quota: angkaDariTeks(_quota.text),
        ),
      ),
      sukses: 'Voucher disimpan.',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  /// Perkiraan terburuk dari isian saat ini; null bila potongan belum diisi.
  Widget? get _indikator {
    final value = angkaDariTeks(_value.text) ?? 0;
    final maks = angkaDariTeks(_max.text) ?? 0;
    final persen = _kind == VoucherKind.percent;
    if (value <= 0 || (persen && maks <= 0)) return null;
    final draf = Voucher(
      id: '',
      code: '',
      name: '',
      kind: _kind,
      value: value,
      maxDiscount: persen ? maks : null,
    );
    final n = draf.worstRevenue;
    final batas = draf.lossFromGross;
    final kuota = angkaDariTeks(_quota.text) ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        '${batas == null ? '' : 'Rugi mulai belanja ${rupiah(batas)}.\n'}'
        'Perkiraan terburuk per pemakaian: ${untungRugi(n)}.'
        '${n >= 0
            ? ''
            : kuota > 0
            ? ' Total dengan $kuota klaim: ${untungRugi(n * kuota)}.'
            : ' Tanpa kuota, total rugi tidak terbatas.'}',
        style: AdminText.bodyStrong.copyWith(
          color: n < 0 ? AdminColors.danger : AdminColors.success,
        ),
      ),
    );
  }

  /// [angka] = panjang maksimum isian angka bulat; [rp] = nominal rupiah.
  Widget _field(
    TextEditingController c,
    String label, {
    bool enabled = true,
    bool rp = false,
    int? angka,
    String? suffix,
    int? maxLength,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: c,
      enabled: enabled,
      maxLength: maxLength,
      keyboardType: rp || angka != null ? TextInputType.number : null,
      inputFormatters: [
        if (rp) const RupiahInputFormatter(),
        if (angka != null) ...[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(angka),
        ],
      ],
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        prefixText: rp ? 'Rp' : null,
        suffixText: suffix,
      ),
    ),
  );

  Widget _waktu(String label, DateTime value, ValueChanged<DateTime> set) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: AdminText.label),
        subtitle: Text(
          '${tanggalJam(value)} ${value.year}',
          style: AdminText.body,
        ),
        trailing: const Icon(LucideIcons300.calendarDays, size: 18),
        onTap: () async {
          final t = await _pick(value);
          if (t != null && mounted) setState(() => set(t));
        },
      );

  @override
  Widget build(BuildContext context) {
    final galat = _galat;
    final persen = _kind == VoucherKind.percent;
    return AlertDialog(
      title: Text(
        v == null ? 'Buat voucher' : 'Ubah ${v!.code}',
        style: AdminText.panelTitle,
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(_name, 'Nama voucher', maxLength: 40),
              _field(_code, 'Kode', enabled: v == null),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final k in VoucherKind.values)
                    ChoiceChip(
                      label: Text(
                        k == VoucherKind.amount ? 'Nominal' : 'Persen',
                      ),
                      selected: _kind == k,
                      onSelected: (_) => setState(() {
                        if (_kind == k) return;
                        _kind = k;
                        _value.clear();
                        _max.clear();
                      }),
                    ),
                ],
              ),
              // Key: ganti jenis membuat field baru, bukan memakai ulang
              // formatter lama.
              KeyedSubtree(
                key: ValueKey(_kind),
                child: persen
                    ? _field(_value, 'Persen (1–99)', angka: 2, suffix: '%')
                    : _field(_value, 'Potongan', rp: true),
              ),
              if (persen) _field(_max, 'Maksimum potongan', rp: true),
              _field(_minSpend, 'Minimum belanja (opsional)', rp: true),
              _field(_quota, 'Kuota klaim (opsional)', angka: 6),
              ?_indikator,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Khusus pengguna baru', style: AdminText.body),
                subtitle: Text(
                  'Belum pernah punya acara yang selesai.',
                  style: AdminText.caption,
                ),
                value: _newOnly,
                onChanged: (x) => setState(() => _newOnly = x),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Batasi masa voucher', style: AdminText.body),
                value: _lifetime,
                onChanged: (x) => setState(() => _lifetime = x),
              ),
              if (_lifetime) ...[
                _waktu('Mulai (WIB)', _start, (t) => _start = t),
                _waktu('Selesai (WIB)', _end, (t) => _end = t),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Batas pakai setelah diklaim',
                  style: AdminText.body,
                ),
                value: _deadline,
                onChanged: (x) => setState(() => _deadline = x),
              ),
              if (_deadline) _field(_days, 'Jumlah hari', angka: 4),
              if (galat != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    galat,
                    style: AdminText.caption.copyWith(
                      color: AdminColors.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        GhostButton(label: 'Batal', onPressed: () => Navigator.pop(context)),
        InkButton(label: 'Simpan', onPressed: galat == null ? _simpan : null),
      ],
    );
  }
}

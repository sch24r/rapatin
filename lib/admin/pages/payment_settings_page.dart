import 'package:material_ui/material_ui.dart';

import '../../widgets/toast.dart';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:provider/provider.dart';

import '../../widgets/bank_dropdown.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/qris/qris_codec.dart';
import '../../core/qris/qris_image_decoder.dart';
import '../../domain/account.dart';
import '../../domain/bank_account.dart';
import '../admin_store.dart';
import '../admin_theme.dart';
import '../admin_widgets.dart';

/// Pengaturan pembayaran: satu QRIS statis (unggah gambar atau tempel teks
/// EMV) dan rekening transfer keluar Rapatin.
class PaymentSettingsPage extends StatefulWidget {
  const PaymentSettingsPage({super.key});

  @override
  State<PaymentSettingsPage> createState() => _PaymentSettingsPageState();
}

class _PaymentSettingsPageState extends State<PaymentSettingsPage> {
  final _emv = TextEditingController();
  String? _bank;
  final _accountName = TextEditingController();

  // Hasil dekode/validasi yang menunggu konfirmasi simpan.
  ({String emv, String name, String? nmid})? _pending;
  String? _inputError;
  bool _busy = false;
  bool _showPaste = false;

  /// Isi awal form rekening dari data yang sudah dimuat store (sekali saja).
  bool _terisi = false;

  void _isiAwal(PaymentSettings s) {
    if (_terisi) return;
    if (s.disbursementAccount == null) return;
    _terisi = true;
    _bank = s.disbursementAccount!.bank;
    _accountName.text = s.disbursementAccount!.accountName;
  }

  @override
  void dispose() {
    _emv.dispose();
    _accountName.dispose();
    super.dispose();
  }

  void _toast(String msg) => showToast(context, msg);

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _toast(done);
    } catch (e) {
      if (mounted) _toast(errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _inputError = null;
      _pending = null;
    });
    try {
      final bytes = await file.readAsBytes();
      final raw = decodeQrFromImage(bytes);
      if (raw == null) throw const FormatException('no qr');
      _prepare(raw);
    } on QrisException catch (e) {
      setState(() => _inputError = e.message);
    } catch (_) {
      setState(
        () => _inputError =
            'Kode QR tidak terbaca. Pakai gambar yang jelas dan tidak terpotong, '
            'atau tempel teks QRIS.',
      );
    }
  }

  void _prepare(String raw) {
    try {
      setState(() {
        _pending = QrisCodec.prepareStatic(raw);
        _inputError = null;
      });
    } on QrisException catch (e) {
      setState(() {
        _pending = null;
        _inputError = e.message;
      });
    }
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus QRIS?'),
        content: const Text(
          'Setelah dihapus, penyewa tidak bisa membuat booking baru sampai '
          'QRIS baru dipasang. Booking yang sudah berjalan tidak berubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(context.read<AdminStore>().hapusQris, 'QRIS dihapus');
  }

  Future<void> _saveDisbursement() async {
    final bank = _bank;
    final name = _accountName.text.trim();
    if (bank == null || name.isEmpty) {
      _toast('Pilih bank dan isi nama pemilik rekening.');
      return;
    }
    await _run(
      () => context.read<AdminStore>().setRekeningKeluar(
        BankAccount(bank: bank, accountName: name),
      ),
      'Rekening transfer keluar disimpan',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final s = store.settings;
    if (store.status == StatusMuat.siap) _isiAwal(s);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const PageHeader(
          title: 'Pengaturan pembayaran',
          subtitle: 'Satu QRIS untuk semua pembayaran penyewa, dan rekening transfer keluar untuk refund serta pencairan.',
        ),
        if (store.status == StatusMuat.gagal)
          Panel(
            child: Text(store.galat ?? 'Gagal memuat.', style: AdminText.body),
          )
        else if (store.status == StatusMuat.memuat)
          const Panel(child: Center(child: CircularProgressIndicator()))
        else ...[
          _qrisPanel(s),
          const SizedBox(height: 16),
          _qrisLamaPanel(store),
          _disbursementPanel(),
          const SizedBox(height: 16),
          _riwayatRekeningPanel(store),
        ],
      ],
    );
  }

  Widget _qrisPanel(PaymentSettings s) {
    final pending = _pending;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PanelHeader(
            title: 'QRIS',
            subtitle: s.hasQris
                ? 'Aktif. Kode dinamis dibuat per booking dari QRIS ini.'
                : 'Belum dipasang. Penyewa melihat "QRIS belum tersedia" dan belum bisa bertransaksi.',
            trailing: Pill(
              s.hasQris ? 'Aktif' : 'Belum ada',
              fg: s.hasQris ? AdminColors.success : AdminColors.danger,
              bg: s.hasQris ? AdminColors.successSoft : AdminColors.dangerSoft,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 24,
            runSpacing: 16,
            children: [
              if (pending != null)
                _qrisPreview(
                  emv: pending.emv,
                  name: pending.name,
                  nmid: pending.nmid,
                  label: 'Pratinjau QRIS baru · belum disimpan',
                )
              else if (s.hasQris)
                _qrisPreview(
                  emv: s.qrisEmv!,
                  name: s.merchantName,
                  nmid: s.nmid,
                  label: 'QRIS aktif',
                ),
              SizedBox(width: 420, child: _qrisForm(pending, s.hasQris)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qrisPreview({
    required String emv,
    required String? name,
    required String? nmid,
    required String label,
  }) => SizedBox(
    width: 220,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AdminText.caption),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AdminColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: QrImageView(
            data: emv,
            size: 194,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
          ),
        ),
        const SizedBox(height: 8),
        Text(name ?? '-', style: AdminText.label),
        if (nmid != null) Text('NMID $nmid', style: AdminText.caption),
      ],
    ),
  );

  Widget _qrisForm(
    ({String emv, String name, String? nmid})? pending,
    bool has,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          has ? 'Ganti QRIS' : 'Pasang QRIS',
          style: AdminText.label.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Unggah gambar QRIS statis (dibaca otomatis), atau tempel teks QRIS-nya.',
          style: AdminText.caption,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InkButton(
              label: 'Unggah gambar',
              icon: LucideIcons300.upload,
              onPressed: _busy ? null : _pickImage,
            ),
            GhostButton(
              label: 'Tempel teks',
              icon: LucideIcons300.clipboardPaste,
              onPressed: _busy
                  ? null
                  : () => setState(() => _showPaste = !_showPaste),
            ),
            if (has)
              GhostButton(
                label: 'Hapus',
                icon: LucideIcons300.trash2,
                danger: true,
                onPressed: _busy ? null : _confirmClear,
              ),
          ],
        ),
        if (_showPaste) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _emv,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: '00020101021126…',
              labelText: 'Teks QRIS (EMV)',
            ),
          ),
          const SizedBox(height: 8),
          GhostButton(
            label: 'Periksa teks',
            onPressed: _busy ? null : () => _prepare(_emv.text),
          ),
        ],
        if (_inputError != null) ...[
          const SizedBox(height: 12),
          Text(
            _inputError!,
            style: AdminText.body.copyWith(color: AdminColors.danger),
          ),
        ],
        if (pending != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AdminColors.subtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('QRIS valid', style: AdminText.label),
                const SizedBox(height: 6),
                Text('Merchant: ${pending.name}', style: AdminText.body),
                if (pending.nmid != null)
                  Text('NMID: ${pending.nmid}', style: AdminText.body),
                const SizedBox(height: 12),
                Row(
                  children: [
                    InkButton(
                      label: has ? 'Ganti QRIS' : 'Simpan QRIS',
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                              if (has && !await _konfirmasiGanti()) return;
                              if (!mounted) return;
                              await context.read<AdminStore>().setQris(
                                pending.emv,
                              );
                              setState(() {
                                _pending = null;
                                _emv.clear();
                                _showPaste = false;
                              });
                            }, 'QRIS disimpan'),
                    ),
                    const SizedBox(width: 8),
                    GhostButton(
                      label: 'Batal',
                      onPressed: () => setState(() => _pending = null),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Peringatan sebelum QRIS diganti bila masih ada transaksi di QRIS aktif.
  Future<bool> _konfirmasiGanti() async {
    final store = context.read<AdminStore>();
    final aktif = store.qrisAktif;
    final n = aktif == null ? 0 : store.transaksiDiQris(aktif.id).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        key: const Key('konfirmasi-ganti-qris'),
        title: const Text('Ganti QRIS?'),
        content: Text(
          n == 0
              ? 'QRIS baru berlaku untuk transaksi yang dibuat sesudah ini.'
              : '$n transaksi masih memakai QRIS lama dan tetap membayar ke '
                    'sana. Jangan tutup merchant lama sebelum transaksi itu '
                    'selesai, atau pindahkan/batalkan dari panel di bawah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Ganti'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<String?> _mintaAlasan(String judul, String isi) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(judul),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isi),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Alasan'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(c, ctrl.text.trim());
            },
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }

  /// Transaksi yang masih terkunci di QRIS lama: pindahkan atau batalkan
  /// massal (mis. merchant lama sudah tutup).
  Widget _qrisLamaPanel(AdminStore store) {
    final aktif = store.qrisAktif;
    final lama = [
      for (final v in store.qrisVersions)
        if (v.id != aktif?.id && store.transaksiDiQris(v.id).isNotEmpty) v,
    ];
    if (lama.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PanelHeader(
              title: 'Transaksi di QRIS lama',
              subtitle: 'Transaksi tetap membayar ke QRIS saat dibuat. Pindahkan ke QRIS aktif atau batalkan yang belum dibayar.',
            ),
            for (final v in lama) _barisQrisLama(store, v, aktif != null),
          ],
        ),
      ),
    );
  }

  Widget _barisQrisLama(AdminStore store, QrisVersion v, bool adaAktif) {
    final daftar = store.transaksiDiQris(v.id);
    final belumBayar = daftar.where((b) => b.booking.paidAmount == 0).length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${v.merchantName ?? 'QRIS lama'} · ${daftar.length} transaksi '
            '($belumBayar belum dibayar)',
            style: AdminText.body,
          ),
          GhostButton(
            label: 'Pindahkan semua ke QRIS aktif',
            onPressed: _busy || !adaAktif
                ? null
                : () async {
                    final a = await _mintaAlasan(
                      'Pindahkan ${daftar.length} transaksi?',
                      'Booking yang sedang menunggu verifikasi bukti dilewati.',
                    );
                    if (a == null || !mounted) return;
                    await _run(
                      () => store.pindahkanQrisMassal(v.id, a),
                      'Transaksi dipindahkan ke QRIS aktif',
                    );
                  },
          ),
          GhostButton(
            label: 'Batalkan semua yang belum dibayar',
            onPressed: _busy || belumBayar == 0
                ? null
                : () async {
                    final a = await _mintaAlasan(
                      'Batalkan $belumBayar booking?',
                      'Booking yang sudah ada pembayaran atau bukti dilewati.',
                    );
                    if (a == null || !mounted) return;
                    await _run(() async {
                      final r = await store.batalkanBookingQris(v.id, a);
                      if (mounted) {
                        _toast(
                          '${r.cancelled} dibatalkan, ${r.skipped} dilewati',
                        );
                      }
                    }, 'Pembatalan diproses');
                  },
          ),
        ],
      ),
    );
  }

  /// Rekening pengirim yang pernah dipakai transfer + koreksi rekening tujuan.
  Widget _riwayatRekeningPanel(AdminStore store) {
    final akun = store.rekeningKeluar;
    final bawaan = store.settings.disbursementAccount;
    final koreksi = store.koreksi.reversed.take(10).toList();
    String rek(String? b, String? n, String? a) =>
        '${b ?? '—'}${n == null ? '' : ' ••${n.length > 4 ? n.substring(n.length - 4) : n}'} · a.n. ${a ?? '—'}';
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PanelHeader(
            title: 'Riwayat rekening transfer keluar',
            subtitle: 'Rekening pengirim yang pernah dipakai pada pencairan dan refund yang sudah terkirim.',
          ),
          const SizedBox(height: 12),
          if (akun.isEmpty)
            Text('Belum ada transfer keluar.', style: AdminText.body)
          else
            for (final a in akun)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${a.bank} · a.n. ${a.nama}'
                        '${bawaan != null && bawaan.bank == a.bank && bawaan.accountName == a.nama ? '  (bawaan saat ini)' : ''}',
                        style: AdminText.bodyStrong,
                      ),
                    ),
                    Text(
                      '${a.pencairan} pencairan · ${a.refund} refund · terakhir ${tanggalJam(a.terakhir)}',
                      style: AdminText.caption,
                    ),
                  ],
                ),
              ),
          if (koreksi.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Koreksi rekening tujuan terbaru', style: AdminText.label),
            for (final k in koreksi)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${tanggalJam(k.createdAt)} · ${store.bookingById(k.bookingId)?.code ?? ''} (${k.kind.name}): '
                  '${rek(k.oldBank, k.oldAccountNumber, k.oldAccountName)} → '
                  '${rek(k.newBank, k.newAccountNumber, k.newAccountName)}. Alasan: ${k.reason}',
                  style: AdminText.body,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _disbursementPanel() => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PanelHeader(
          title: 'Rekening transfer keluar',
          subtitle: 'Dicatat sebagai akun pengirim pada setiap refund dan pencairan mitra.',
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 420,
          child: Column(
            children: [
              BankDropdown(
                value: _bank,
                onChanged: (b) => setState(() => _bank = b),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _accountName,
                decoration: const InputDecoration(
                  labelText: 'Nama pemilik rekening',
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: InkButton(
                  label: 'Simpan rekening',
                  onPressed: _busy ? null : _saveDisbursement,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

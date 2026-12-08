import 'package:material_ui/material_ui.dart';

import '../../widgets/toast.dart';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:provider/provider.dart';

import '../../widgets/bank_dropdown.dart';
import '../../core/errors.dart';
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
    if (s.disbursementAccount == null) {
      // Belum ada rekening: usulkan nama merchant dari QRIS.
      if (s.merchantName != null && _accountName.text.isEmpty) {
        _accountName.text = s.merchantName!;
      }
      return;
    }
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
          _disbursementPanel(),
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
              if (s.hasQris) _currentQris(s),
              SizedBox(width: 420, child: _qrisForm(pending, s.hasQris)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _currentQris(PaymentSettings s) => SizedBox(
    width: 220,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AdminColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: QrImageView(
            data: s.qrisEmv!,
            size: 194,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
          ),
        ),
        const SizedBox(height: 8),
        Text(s.merchantName ?? '-', style: AdminText.label),
        if (s.nmid != null) Text('NMID ${s.nmid}', style: AdminText.caption),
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
              if (context.read<AdminStore>().settings.merchantName
                  case final m?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => setState(() => _accountName.text = m),
                    child: Text(
                      'Pakai nama merchant QRIS ($m'
                      '${context.read<AdminStore>().settings.nmid == null ? '' : ' · NMID ${context.read<AdminStore>().settings.nmid}'})',
                    ),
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

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:provider/provider.dart';

import '../core/banks.dart';
import '../core/format.dart';
import '../core/validators.dart';
import '../data/repositories/repositories.dart' show SupportThread;
import '../domain/account.dart';
import '../domain/bank_account.dart';
import '../widgets/bank_dropdown.dart';
import 'admin_store.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';

/// Tombol "Koreksi rekening" + riwayat koreksi untuk satu item (payout,
/// refund, atau ganti rugi). Koreksi wajib bukti: satu thread Bantuan milik
/// pemilik yang berisi pesannya sesudah item dibuat ([sejak]).
class KoreksiRekening extends StatelessWidget {
  const KoreksiRekening({
    super.key,
    required this.kind,
    required this.itemId,
    required this.ownerId,
    required this.sejak,
    required this.lama,
    this.label = 'Koreksi rekening',
  });

  final RecipientKind kind;
  final String itemId;
  final String ownerId;
  final DateTime sejak;
  final BankAccount? lama;
  final String label;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AdminStore>();
    final riwayat = [
      for (final k in store.koreksi)
        if (k.itemId == itemId && k.kind == kind) k,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GhostButton(
          label: label,
          icon: LucideIcons300.pencil,
          onPressed: () => _buka(context),
        ),
        for (final k in riwayat)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Dikoreksi ${tanggalJam(k.createdAt)}: '
              '${k.oldBank ?? '—'} → ${k.newBank} · ${k.reason}',
              style: AdminText.caption,
            ),
          ),
      ],
    );
  }

  Future<void> _buka(BuildContext context) async {
    final store = context.read<AdminStore>();
    final threads = store.threadBukti(ownerId, sejak);
    final hasil = await showDialog<_Isian>(
      context: context,
      builder: (_) => _KoreksiDialog(threads: threads, lama: lama),
    );
    if (hasil == null || !context.mounted) return;
    await jalankanAksi(
      context,
      () => store.koreksiRekening(
        kind: kind,
        itemId: itemId,
        threadId: hasil.threadId,
        rekening: hasil.akun,
        alasan: hasil.alasan,
      ),
      sukses: 'Rekening dikoreksi. Pemilik diberi tahu.',
    );
  }
}

class _Isian {
  const _Isian(this.threadId, this.akun, this.alasan);
  final String threadId;
  final BankAccount akun;
  final String alasan;
}

class _KoreksiDialog extends StatefulWidget {
  const _KoreksiDialog({required this.threads, required this.lama});
  final List<SupportThread> threads;
  final BankAccount? lama;

  @override
  State<_KoreksiDialog> createState() => _KoreksiDialogState();
}

class _KoreksiDialogState extends State<_KoreksiDialog> {
  final _form = GlobalKey<FormState>();
  final _nomor = TextEditingController();
  final _nama = TextEditingController();
  final _alasan = TextEditingController();
  String _bank = kBanks.first;
  String? _thread;

  @override
  void initState() {
    super.initState();
    if (widget.threads.isNotEmpty) _thread = widget.threads.first.id;
  }

  @override
  void dispose() {
    _nomor.dispose();
    _nama.dispose();
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate() || _thread == null) return;
    final akun = BankAccount(
      bank: _bank,
      accountName: _nama.text.trim(),
      accountNumber: _nomor.text.trim(),
    );
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('konfirmasi-koreksi-rekening'),
        title: Text('Ganti rekening tujuan?', style: AdminText.panelTitle),
        content: Text(
          'Dari: ${widget.lama?.masked ?? '—'}\nKe: ${akun.masked}\n\n'
          'Pemilik akan diberi tahu. Perubahan dicatat di riwayat.',
          style: AdminText.body,
        ),
        actions: [
          GhostButton(
            label: 'Periksa lagi',
            onPressed: () => Navigator.pop(ctx, false),
          ),
          InkButton(
            label: 'Ya, ganti',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ya == true && mounted) {
      Navigator.pop(context, _Isian(_thread!, akun, _alasan.text.trim()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ada = widget.threads.isNotEmpty;
    return AlertDialog(
      title: Text('Koreksi rekening', style: AdminText.panelTitle),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Rekening sekarang', style: AdminText.label),
                Text(widget.lama?.masked ?? '—', style: AdminText.body),
                const SizedBox(height: 14),
                Text('Bukti: dialog Bantuan pemilik', style: AdminText.label),
                const SizedBox(height: 6),
                if (!ada)
                  Text(
                    'Belum ada pesan dari pemilik sesudah item ini. '
                    'Minta pemilik menghubungi Bantuan dulu.',
                    style: AdminText.body,
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: _thread,
                    isExpanded: true,
                    items: [
                      for (final t in widget.threads)
                        DropdownMenuItem(
                          value: t.id,
                          child: Text(
                            '${t.subject} · ${tanggalJam(t.lastAt)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() => _thread = v),
                  ),
                const SizedBox(height: 14),
                BankDropdown(
                  value: _bank,
                  onChanged: (b) => setState(() => _bank = b ?? _bank),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nomor,
                  decoration: const InputDecoration(labelText: 'No. rekening'),
                  keyboardType: TextInputType.number,
                  validator: Validators.accountNumber,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nama,
                  decoration: const InputDecoration(
                    labelText: 'Nama pemilik rekening',
                  ),
                  validator: Validators.accountName,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _alasan,
                  decoration: const InputDecoration(labelText: 'Alasan'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Alasan wajib diisi.'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        GhostButton(label: 'Batal', onPressed: () => Navigator.pop(context)),
        InkButton(
          label: 'Simpan',
          icon: LucideIcons300.check,
          onPressed: ada ? _simpan : null,
        ),
      ],
    );
  }
}

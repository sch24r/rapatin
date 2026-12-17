import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../../core/di/service_locator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/validators.dart';
import '../../domain/bank_account.dart';
import '../../widgets/bank_dropdown.dart';
import '../../widgets/common.dart';
import '../../widgets/live.dart';
import '../../app.dart';
import 'mitra_shell.dart';
import 'partner_data.dart';
import 'riwayat_rekening.dart';

/// Ubah rekening pencairan tanpa melewati form tempat. Pencairan yang masih
/// ditahan/siap ikut memakai rekening baru.
class MitraRekeningScreen extends StatefulWidget {
  const MitraRekeningScreen({super.key});

  @override
  State<MitraRekeningScreen> createState() => _MitraRekeningScreenState();
}

class _MitraRekeningScreenState extends State<MitraRekeningScreen> {
  late final TextEditingController _noRek;
  late final TextEditingController _nama;
  String? _bank;
  String? _galat;

  @override
  void initState() {
    super.initState();
    final u = deps.auth.currentUser;
    final rek = u?.payoutAccount;
    _noRek = TextEditingController(text: rek?.accountNumber ?? '');
    _nama = TextEditingController(text: rek?.accountName ?? u?.name ?? '');
    _bank = rek?.bank;
  }

  @override
  void dispose() {
    _noRek.dispose();
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final noRek = _noRek.text.replaceAll(RegExp(r'\D'), '');
    if (_bank == null) {
      setState(() => _galat = 'Pilih bank atau e-wallet untuk pencairan.');
      return;
    }
    if (Validators.accountNumber(noRek) != null ||
        !Validators.accountNameOk(_nama.text)) {
      setState(
        () => _galat =
            'Isi nomor rekening (8–20 angka) dan nama pemilik rekening (minimal ${Validators.minAccountName} huruf).',
      );
      return;
    }
    setState(() => _galat = null);
    final ok = await runAction(
      context,
      () => deps.auth.updatePayoutAccount(
        BankAccount(
          bank: _bank!,
          accountNumber: noRek,
          accountName: _nama.text.trim(),
        ),
      ),
      done: 'Rekening pencairan diperbarui (berlaku untuk booking berikutnya).',
    );
    if (ok) {
      await partnerData.refresh();
      if (mounted) {
        navBack(context, fallback: Routes.mitra, arguments: MitraShell.tabAkun);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TopBar(title: 'Rekening pencairan'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.x16, 0, Gap.x16, Gap.x24),
        children: [
          Text(
            'Pendapatan bersih ditransfer ke sini. Rekening baru berlaku untuk booking berikutnya; pencairan yang sudah berjalan tetap ke rekening lama. Salah isi? Hubungi Bantuan, admin bisa mengoreksinya.',
            style: AppText.caption.copyWith(fontSize: 13),
          ),
          const SizedBox(height: Gap.x16),
          BankDropdown(
            value: _bank,
            onChanged: (b) => setState(() => _bank = b),
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: Validators.isEwallet(_bank)
                ? 'Nomor HP e-wallet'
                : 'Nomor rekening',
            controller: _noRek,
            icon: LucideIcons300.wallet,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: Gap.x16),
          LabeledField(
            label: 'Nama pemilik rekening',
            controller: _nama,
            icon: LucideIcons300.user,
          ),
          if (_galat != null) ...[
            const SizedBox(height: Gap.x12),
            Text(_galat!, style: AppText.caption.tint(AppColors.danger)),
          ],
          const RiwayatRekeningMitra(),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(onPressed: _simpan, child: const Text('Simpan')),
      ),
    );
  }
}

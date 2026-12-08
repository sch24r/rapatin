import 'package:material_ui/material_ui.dart';

import '../core/banks.dart';

/// Pilihan bank / e-wallet. Satu komponen untuk semua peran: penyewa (bank
/// pengirim bukti & tujuan refund), mitra (rekening pencairan), admin
/// (rekening transfer keluar).
class BankDropdown extends StatelessWidget {
  const BankDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Bank',
    this.errorText,
  });

  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;
  final String? errorText;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: label,
      hintText: 'Pilih bank atau e-wallet',
      errorText: errorText,
    ),
    items: [for (final b in kBanks) DropdownMenuItem(value: b, child: Text(b))],
    onChanged: onChanged,
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../data/repositories/repositories.dart';
import '../widgets/toast.dart';
import 'errors.dart';

/// Batas unggahan foto bukti; sama dengan bucket Storage (jpeg/png/webp, 5 MB).
abstract final class EvidenceRules {
  static const maxBytes = 5 * 1024 * 1024;
  static const extensions = {'jpg', 'jpeg', 'png', 'webp'};
}

/// Pilih satu foto dari galeri dan baca byte-nya. Null bila dibatalkan atau
/// berkas ditolak (format/ukuran); penolakan ditampilkan sebagai toast.
Future<EvidenceFile?> pickEvidence(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final f = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 2000,
    imageQuality: 85,
  );
  if (f == null) return null;
  final ext = f.name.split('.').last.toLowerCase();
  if (!EvidenceRules.extensions.contains(ext)) {
    showToastOn(
      messenger,
      const RuleViolation(
        'invalid_file',
        'Format foto harus JPG, PNG, atau WebP.',
      ).message,
      error: true,
    );
    return null;
  }
  final bytes = await f.readAsBytes();
  if (bytes.length > EvidenceRules.maxBytes) {
    showToastOn(messenger, 'Ukuran foto maksimal 5 MB.', error: true);
    return null;
  }
  return EvidenceFile(name: f.name, bytes: bytes);
}

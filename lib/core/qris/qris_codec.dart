/// QRIS (EMVCo TLV): validasi, baca info merchant, dan konversi statis →
/// dinamis (tag 01 `11`→`12`, tag 54 nominal, hitung ulang CRC16 tag 63).
/// Algoritma mengikuti https://github.com/verssache/qris-dinamis (MIT).
library;

class QrisException implements Exception {
  const QrisException(this.message);
  final String message;
  @override
  String toString() => message;
}

class Tlv {
  const Tlv(this.tag, this.value);
  final String tag;
  final String value;

  String encode() => '$tag${value.length.toString().padLeft(2, '0')}$value';
}

/// Info ringkas untuk preview di admin.
class QrisInfo {
  const QrisInfo({
    required this.merchantName,
    required this.merchantCity,
    required this.isStatic,
    this.nmid,
  });
  final String merchantName;
  final String merchantCity;
  final bool isStatic;
  final String? nmid;
}

abstract final class QrisCodec {
  /// CRC16-CCITT (poly 0x1021, init 0xFFFF), 4 hex huruf besar.
  static String crc16(String data) {
    var crc = 0xFFFF;
    for (final unit in data.codeUnits) {
      crc ^= (unit & 0xFF) << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0
            ? ((crc << 1) ^ 0x1021) & 0xFFFF
            : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static List<Tlv> parse(String emv) {
    final out = <Tlv>[];
    var i = 0;
    while (i < emv.length) {
      if (i + 4 > emv.length) {
        throw const QrisException('Format QRIS terpotong.');
      }
      final tag = emv.substring(i, i + 2);
      final len = int.tryParse(emv.substring(i + 2, i + 4));
      if (len == null || !RegExp(r'^\d{2}$').hasMatch(tag)) {
        throw const QrisException('Format QRIS tidak valid.');
      }
      if (i + 4 + len > emv.length) {
        throw const QrisException('Panjang data QRIS tidak sesuai.');
      }
      out.add(Tlv(tag, emv.substring(i + 4, i + 4 + len)));
      i += 4 + len;
    }
    return out;
  }

  /// Buang spasi tepi dan baris baru hasil copy-paste; spasi di dalam nilai
  /// (mis. nama merchant) dipertahankan.
  static String _clean(String s) =>
      s.replaceAll(RegExp(r'[\r\n\t]'), '').trim();

  /// Mengembalikan pesan galat, atau null bila QRIS statis yang valid.
  static String? validateStatic(String raw) {
    final emv = _clean(raw);
    if (emv.isEmpty) return 'Teks QRIS kosong.';
    final List<Tlv> tlv;
    try {
      tlv = parse(emv);
    } on QrisException catch (e) {
      return e.message;
    }
    String? get(String tag) =>
        tlv.where((t) => t.tag == tag).map((t) => t.value).firstOrNull;
    if (get('00') != '01') return 'Bukan QR EMV (tag 00 harus 01).';
    final crcTlv = tlv.lastOrNull;
    if (crcTlv == null || crcTlv.tag != '63' || crcTlv.value.length != 4) {
      return 'CRC (tag 63) tidak ditemukan di akhir QRIS.';
    }
    final body = emv.substring(0, emv.length - 4);
    if (crc16(body) != crcTlv.value.toUpperCase()) {
      return 'CRC tidak cocok — QRIS rusak atau terpotong.';
    }
    final method = get('01');
    if (method != '11') {
      return method == '12'
          ? 'Ini QRIS dinamis. Unggah QRIS statis (tag 01 = 11).'
          : 'Jenis QRIS (tag 01) tidak dikenali.';
    }
    if (get('53') != '360') return 'Mata uang bukan IDR (tag 53 harus 360).';
    if (get('58') != 'ID') return 'Negara bukan Indonesia (tag 58 harus ID).';
    if ((get('59') ?? '').isEmpty) return 'Nama merchant (tag 59) kosong.';
    if (tlv.any((t) => t.tag == '54')) {
      return 'QRIS statis tidak boleh memuat nominal (tag 54).';
    }
    return null;
  }

  static QrisInfo info(String raw) {
    final tlv = parse(_clean(raw));
    String? get(String tag) =>
        tlv.where((t) => t.tag == tag).map((t) => t.value).firstOrNull;
    String? nmid;
    for (final t in tlv) {
      final n = int.tryParse(t.tag) ?? -1;
      if (n >= 26 && n <= 51) {
        try {
          final sub = parse(t.value);
          final id = sub.where((s) => s.tag == '02').firstOrNull;
          if (id != null && id.value.toUpperCase().startsWith('ID')) {
            nmid = id.value;
          }
        } on QrisException {
          // abaikan sub-template yang bukan TLV
        }
      }
    }
    return QrisInfo(
      merchantName: get('59') ?? '',
      merchantCity: get('60') ?? '',
      isStatic: get('01') == '11',
      nmid: nmid,
    );
  }

  /// Ubah QRIS statis menjadi dinamis bernominal [amount] (rupiah bulat).
  static String toDynamic(String rawStatic, int amount) {
    if (amount <= 0) throw const QrisException('Nominal harus lebih dari 0.');
    final err = validateStatic(rawStatic);
    if (err != null) throw QrisException(err);
    final tlv = parse(_clean(rawStatic))
        .where((t) => t.tag != '63' && t.tag != '54')
        .map((t) => t.tag == '01' ? const Tlv('01', '12') : t)
        .toList();
    // Tag 54 ditaruh sebelum tag 55–62 (setelah 53), sesuai urutan EMV.
    var at = tlv.indexWhere((t) => (int.tryParse(t.tag) ?? 0) > 54);
    if (at < 0) at = tlv.length;
    tlv.insert(at, Tlv('54', amount.toString()));
    final body = '${tlv.map((t) => t.encode()).join()}6304';
    return '$body${crc16(body)}';
  }

  /// Nominal (tag 54) dari QRIS dinamis, atau null.
  static int? amountOf(String raw) {
    final v = parse(_clean(raw)).where((t) => t.tag == '54').firstOrNull?.value;
    return v == null ? null : int.tryParse(v);
  }

  /// Validasi + info untuk disimpan admin. Melempar [QrisException].
  static ({String emv, String name, String? nmid}) prepareStatic(String raw) {
    final err = validateStatic(raw);
    if (err != null) throw QrisException(err);
    final emv = _clean(raw);
    final i = info(emv);
    return (emv: emv, name: i.merchantName, nmid: i.nmid);
  }

  /// Normalisasi input admin (baris baru dibuang).
  static String normalize(String raw) => _clean(raw);
}

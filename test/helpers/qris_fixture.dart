import 'package:rapatin/core/qris/qris_codec.dart';

/// QRIS statis valid dengan merchant lain (bukan QRIS seed).
String qrisLain() {
  final body = [
    const Tlv('00', '01'),
    const Tlv('01', '11'),
    Tlv(
      '51',
      [
        const Tlv('00', 'ID.CO.QRIS.WWW'),
        const Tlv('02', 'ID2026099999999'),
        const Tlv('03', 'UMI'),
      ].map((t) => t.encode()).join(),
    ),
    const Tlv('52', '5812'),
    const Tlv('53', '360'),
    const Tlv('58', 'ID'),
    const Tlv('59', 'WARUNG BARU'),
    const Tlv('60', 'JAKARTA'),
    const Tlv('61', '10110'),
    const Tlv('62', '0703A01'),
  ].map((t) => t.encode()).join();
  final withTag = '${body}6304';
  return '$withTag${QrisCodec.crc16(withTag)}';
}

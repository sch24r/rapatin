import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:qr/qr.dart';
import 'package:rapatin/core/qris/qris_codec.dart';
import 'package:rapatin/core/qris/qris_image_decoder.dart';

/// QRIS statis contoh (merchant fiktif), CRC dihitung benar.
String sampleStatic() {
  final body = [
    const Tlv('00', '01'),
    const Tlv('01', '11'),
    Tlv(
      '51',
      [
        const Tlv('00', 'ID.CO.QRIS.WWW'),
        const Tlv('02', 'ID1026012345678'),
        const Tlv('03', 'UMI'),
      ].map((t) => t.encode()).join(),
    ),
    const Tlv('52', '5812'),
    const Tlv('53', '360'),
    const Tlv('58', 'ID'),
    const Tlv('59', 'RAPATIN COFFEE'),
    const Tlv('60', 'SURABAYA'),
    const Tlv('61', '60111'),
    const Tlv('62', '0703A01'),
  ].map((t) => t.encode()).join();
  final withCrcTag = '${body}6304';
  return '$withCrcTag${QrisCodec.crc16(withCrcTag)}';
}

void main() {
  test('CRC16-CCITT-FALSE vektor baku', () {
    expect(QrisCodec.crc16('123456789'), '29B1');
  });

  test('QRIS statis contoh valid + info merchant', () {
    final q = sampleStatic();
    expect(QrisCodec.validateStatic(q), isNull);
    final info = QrisCodec.info(q);
    expect(info.merchantName, 'RAPATIN COFFEE');
    expect(info.merchantCity, 'SURABAYA');
    expect(info.nmid, 'ID1026012345678');
    expect(info.isStatic, isTrue);
  });

  test('toDynamic: tag 01=12, tag 54, CRC benar, urutan setelah 53', () {
    final dyn = QrisCodec.toDynamic(sampleStatic(), 870573);
    final tlv = QrisCodec.parse(dyn);
    expect(tlv.firstWhere((t) => t.tag == '01').value, '12');
    expect(QrisCodec.amountOf(dyn), 870573);
    final tags = tlv.map((t) => t.tag).toList();
    expect(tags.indexOf('54'), tags.indexOf('53') + 1);
    expect(tags.last, '63');
    expect(
      QrisCodec.crc16(dyn.substring(0, dyn.length - 4)),
      dyn.substring(dyn.length - 4),
    );
    // QRIS dinamis bukan input yang sah untuk disimpan sebagai statis.
    expect(QrisCodec.validateStatic(dyn), contains('dinamis'));
  });

  test('toDynamic dua kali dengan nominal beda tidak menumpuk tag 54', () {
    final once = QrisCodec.toDynamic(sampleStatic(), 1000);
    expect(
      () => QrisCodec.toDynamic(once, 2000),
      throwsA(isA<QrisException>()),
    );
  });

  test('validasi menolak input rusak', () {
    expect(QrisCodec.validateStatic(''), isNotNull);
    expect(QrisCodec.validateStatic('hello'), isNotNull);
    final q = sampleStatic();
    expect(
      QrisCodec.validateStatic(q.replaceFirst('RAPATIN', 'RAPATAN')),
      contains('CRC'),
    );
    expect(QrisCodec.validateStatic(q.substring(0, q.length - 6)), isNotNull);
  });

  test('baris baru dan spasi tepi diabaikan', () {
    final q = sampleStatic();
    final spaced = '  ${q.substring(0, 20)}\n${q.substring(20)}\n';
    expect(QrisCodec.validateStatic(spaced), isNull);
  });

  test('nominal nol atau negatif ditolak', () {
    expect(
      () => QrisCodec.toDynamic(sampleStatic(), 0),
      throwsA(isA<QrisException>()),
    );
  });

  test('decode QR dari gambar PNG', () {
    final text = sampleStatic();
    final qr = QrImage(
      QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
    );
    const scale = 6, quiet = 4;
    final size = (qr.moduleCount + quiet * 2) * scale;
    final image = img.Image(width: size, height: size);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    for (var y = 0; y < qr.moduleCount; y++) {
      for (var x = 0; x < qr.moduleCount; x++) {
        if (qr.isDark(y, x)) {
          img.fillRect(
            image,
            x1: (x + quiet) * scale,
            y1: (y + quiet) * scale,
            x2: (x + quiet + 1) * scale - 1,
            y2: (y + quiet + 1) * scale - 1,
            color: img.ColorRgb8(0, 0, 0),
          );
        }
      }
    }
    final png = Uint8List.fromList(img.encodePng(image));
    expect(decodeQrFromImage(png), text);
    expect(decodeQrFromImage(Uint8List.fromList([1, 2, 3])), isNull);
  });
}

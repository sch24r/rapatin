import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// Baca teks QR dari bytes gambar (PNG/JPG). Dart murni, jalan di web.
/// Mengembalikan null bila tidak ada QR yang terbaca.
String? decodeQrFromImage(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null) return null;
  const maxSide = 1400;
  if (image.width > maxSide || image.height > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  final rgba = image.convert(numChannels: 4);
  final pixels = rgba
      .getBytes(order: img.ChannelOrder.abgr)
      .buffer
      .asInt32List();
  final source = RGBLuminanceSource(rgba.width, rgba.height, pixels);
  for (final binarizer in <Binarizer Function(LuminanceSource)>[
    HybridBinarizer.new,
    GlobalHistogramBinarizer.new,
  ]) {
    try {
      final result = QRCodeReader().decode(
        BinaryBitmap(binarizer(source)),
        hints: DecodeHints()..put(DecodeHintType.tryHarder),
      );
      return result.text;
    } on ReaderException {
      continue;
    }
  }
  return null;
}

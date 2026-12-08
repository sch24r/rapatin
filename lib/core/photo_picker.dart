import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import 'web_camera_stub.dart'
    if (dart.library.js_interop) 'web_camera_web.dart';

/// Ambil foto dari galeri/kamera. Di browser desktop `image_picker` tak punya
/// kamera (sumber kamera = dialog berkas, sama dengan galeri), jadi kamera web
/// memakai getUserMedia. Di HP dan browser HP tetap lewat `image_picker`.
/// Melempar bila izin kamera ditolak; null bila dibatalkan.
Future<XFile?> pickPhoto(
  BuildContext context,
  ImageSource source, {
  double? maxWidth,
  double? maxHeight,
  int? imageQuality,
  CameraDevice preferredCameraDevice = CameraDevice.rear,
}) async {
  if (kIsWeb && source == ImageSource.camera && webCameraAvailable) {
    final bytes = await captureFromWebCamera(context);
    return bytes == null
        ? null
        : XFile.fromData(
            bytes,
            name: 'kamera.jpg',
            mimeType: 'image/jpeg',
            length: bytes.length,
          );
  }
  return ImagePicker().pickImage(
    source: source,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    imageQuality: imageQuality,
    preferredCameraDevice: preferredCameraDevice,
  );
}

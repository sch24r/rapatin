import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Bukan web: kamera ditangani `image_picker` (aplikasi kamera HP).
bool get webCameraAvailable => false;

Future<Uint8List?> captureFromWebCamera(BuildContext context) async => null;

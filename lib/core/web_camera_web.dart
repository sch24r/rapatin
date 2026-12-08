import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

int _seq = 0;

/// Kamera sungguhan hanya untuk browser desktop. Di browser HP, atribut
/// `capture` pada input berkas sudah membuka aplikasi kamera, jadi dipakai.
bool get webCameraAvailable {
  try {
    final ua = web.window.navigator.userAgent.toLowerCase();
    if (ua.contains('android') ||
        ua.contains('iphone') ||
        ua.contains('ipad') ||
        ua.contains('mobile')) {
      return false;
    }
    final nav = web.window.navigator as JSObject;
    return nav.hasProperty('mediaDevices'.toJS).toDart &&
        (nav['mediaDevices'] != null);
  } catch (_) {
    return false;
  }
}

/// Buka kamera (getUserMedia) dalam dialog pratinjau; kembalikan JPEG hasil
/// jepretan, atau null bila dibatalkan. Melempar bila izin kamera ditolak.
Future<Uint8List?> captureFromWebCamera(BuildContext context) async {
  final stream = await web.window.navigator.mediaDevices
      .getUserMedia(
        web.MediaStreamConstraints(
          video: {'facingMode': 'environment'}.jsify()!,
          audio: false.toJS,
        ),
      )
      .toDart;
  final video = web.document.createElement('video') as web.HTMLVideoElement
    ..autoplay = true
    ..muted = true
    ..srcObject = stream;
  video.setAttribute('playsinline', 'true');
  video.style
    ..width = '100%'
    ..height = '100%'
    ..objectFit = 'cover'
    ..backgroundColor = '#000';
  final viewType = 'rapatin-camera-${_seq++}';
  ui_web.platformViewRegistry.registerViewFactory(viewType, (_) => video);

  void stop() {
    final tracks = stream.getTracks().toDart;
    for (final t in tracks) {
      t.stop();
    }
  }

  if (!context.mounted) {
    stop();
    return null;
  }
  try {
    final ambil = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: const Text('Ambil foto'),
        content: SizedBox(
          width: 420,
          height: 320,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: HtmlElementView(viewType: viewType),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(c, true),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Ambil foto'),
          ),
        ],
      ),
    );
    if (ambil != true) return null;
    final w = video.videoWidth, h = video.videoHeight;
    if (w == 0 || h == 0) return null;
    final skala = math.min(1.0, 1600 / math.max(w, h));
    final canvas = web.document.createElement('canvas') as web.HTMLCanvasElement
      ..width = (w * skala).round()
      ..height = (h * skala).round();
    (canvas.getContext('2d') as web.CanvasRenderingContext2D).drawImage(
      video,
      0,
      0,
      canvas.width.toDouble(),
      canvas.height.toDouble(),
    );
    final done = Completer<web.Blob?>();
    canvas.toBlob(
      (web.Blob? b) {
        done.complete(b);
      }.toJS,
      'image/jpeg',
      0.85.toJS,
    );
    final blob = await done.future;
    if (blob == null) return null;
    final buffer = await blob.arrayBuffer().toDart;
    return buffer.toDart.asUint8List();
  } finally {
    stop();
  }
}

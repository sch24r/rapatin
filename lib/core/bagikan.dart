import 'package:flutter/foundation.dart';

import '../widgets/toast.dart';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/booking.dart';
import '../domain/venue.dart';
import 'format.dart';

/// Teks booking untuk dikirim ke grup panitia.
String teksBooking(BookingView b) => [
  '*Slip reservasi Rapatin · ${b.code}*',
  '',
  '${b.booking.eventName} · ${b.organizationName}',
  '📍 ${b.venue.name} · ${b.room.name}',
  '   ${b.venue.address}',
  '🗓️ ${tanggalPendek(b.booking.startsAt)} · ${jamRentang(b.booking.startsAt, b.booking.endsAt)}',
  '👥 ${b.booking.guestCount} orang',
  '',
  'Sudah lunas ${rupiah(b.booking.totalAmount)} lewat Rapatin. '
      'Tunjukkan kode ${b.code} ke kasir saat datang.',
].join('\n');

/// Teks rekomendasi tempat.
String teksTempat(Venue v) {
  final ruang = v.rooms.where((r) => r.isActive);
  return [
    '*${v.name}* di Rapatin',
    '📍 ${v.address}',
    '🕙 ${v.openLabel}',
    '👥 ${ruang.length} ruang, sampai ${v.maxCapacity} orang',
    v.ratingCount == 0
        ? '⭐ Baru di Rapatin'
        : '⭐ ${ratingText(v.rating)} dari ${v.ratingCount} ulasan panitia',
    '',
    'Cek slot dan booking lewat aplikasi Rapatin.',
  ].join('\n');
}

/// Buka aplikasi WhatsApp dengan teks siap kirim. Bila WhatsApp tidak
/// terpasang, buka lembar bagikan bawaan HP (bukan browser).
Future<void> bagikanKeWhatsApp(BuildContext context, String teks) async {
  // Skema whatsapp:// tidak jalan di browser; pakai tautan wa.me.
  final uri = kIsWeb
      ? Uri.https('wa.me', '/', {'text': teks})
      : Uri(scheme: 'whatsapp', host: 'send', queryParameters: {'text': teks});
  var terbuka = false;
  try {
    terbuka = await launchUrl(
      uri,
      mode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
    );
  } catch (_) {
    terbuka = false;
  }
  if (!terbuka && context.mounted) await bagikanTeks(context, teks);
}

/// Lembar bagikan bawaan HP untuk teks.
Future<void> bagikanTeks(BuildContext context, String teks, {String? subjek}) =>
    _bagikan(context, ShareParams(text: teks, subject: subjek));

/// Lembar bagikan bawaan HP untuk satu berkas (gambar atau PDF).
Future<void> bagikanBerkas(
  BuildContext context, {
  required Uint8List data,
  required String nama,
  required String mimeType,
  String? teks,
}) => _bagikan(
  context,
  ShareParams(
    files: [XFile.fromData(data, name: nama, mimeType: mimeType)],
    fileNameOverrides: [nama],
    text: teks,
  ),
);

Future<void> _bagikan(BuildContext context, ShareParams params) async {
  // iPad butuh titik asal lembar bagikan; di HP diabaikan.
  final box = context.findRenderObject() as RenderBox?;
  final asal = box != null && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: params.text,
        subject: params.subject,
        files: params.files,
        fileNameOverrides: params.fileNameOverrides,
        sharePositionOrigin: asal,
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    showToast(context, 'Gagal membuka menu bagikan. Coba lagi.');
  }
}

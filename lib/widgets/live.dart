import 'dart:async';

import 'toast.dart';

import 'package:material_ui/material_ui.dart';

import '../core/errors.dart';
import '../core/theme/app_text.dart';
import 'common.dart';

/// Memuat data dari repository dan memuat ulang otomatis saat salah satu
/// stream [changes] berbunyi. Menampilkan indikator memuat dan galat + coba lagi.
class Live<T> extends StatefulWidget {
  const Live({
    super.key,
    required this.load,
    required this.builder,
    this.changes = const [],
  });

  final Future<T> Function() load;
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;
  final List<Stream<void>> changes;

  @override
  State<Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends State<Live<T>> {
  T? _data;
  Object? _error;
  bool _loaded = false;
  final _subs = <StreamSubscription<void>>[];

  @override
  void initState() {
    super.initState();
    for (final s in widget.changes) {
      _subs.add(s.listen((_) => _reload()));
    }
    _reload();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final d = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
        _loaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const _Keadaan();
    if (_data == null && _error != null) {
      return _Keadaan(error: _error, onRetry: _reload);
    }
    return widget.builder(context, _data as T, _reload);
  }
}

/// Gerbang keadaan muat untuk data bersama (`RenterData`/`PartnerData`):
/// spinner saat pertama memuat, galat + "Coba lagi" bila gagal dan belum ada
/// data sama sekali. Setelah ada data, penyegaran/galat latar tidak mengganti
/// layar (data lama tetap tampil).
class DataGate extends StatelessWidget {
  const DataGate({
    super.key,
    required this.loading,
    required this.error,
    required this.hasData,
    required this.onRetry,
    required this.builder,
  });

  final bool loading;
  final Object? error;
  final bool hasData;
  final Future<void> Function() onRetry;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    if (!hasData && loading) return const _Keadaan();
    if (!hasData && error != null) {
      return _Keadaan(error: error, onRetry: onRetry);
    }
    return builder(context);
  }
}

/// Spinner muat atau galat + "Coba lagi". Bila dipakai sebagai halaman penuh
/// (tak ada Scaffold di atasnya), dibungkus Scaffold bertombol kembali supaya
/// pengguna tidak terjebak. Galat "tidak ditemukan" tidak diberi "Coba lagi".
class _Keadaan extends StatelessWidget {
  const _Keadaan({this.error, this.onRetry});
  final Object? error;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final e = error;
    final tidakAda = e is RuleViolation && e.code.endsWith('not_found');
    final isi = e == null
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    errorMessage(e),
                    style: AppText.body,
                    textAlign: TextAlign.center,
                  ),
                  if (!tidakAda && onRetry != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: onRetry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ],
              ),
            ),
          );
    // Bottom sheet dan dialog tak punya Scaffold di atasnya, tapi bukan halaman:
    // Scaffold di dalamnya merusak layout dan ketukan.
    if (Scaffold.maybeOf(context) != null ||
        ModalRoute.of(context) is! PageRoute) {
      return isi;
    }
    return Scaffold(
      appBar: const TopBar(title: ''),
      body: isi,
    );
  }
}

bool _busy = false;

/// Ada aksi lain yang sedang berjalan di balik lapisan "memproses".
bool get aksiSedangBerjalan => _busy;

/// Jalankan [action] di balik lapisan "memproses" yang menahan semua ketukan,
/// supaya tombol tidak bisa terpencet dua kali. Dipakai bersama oleh aplikasi
/// penyewa/mitra ([runAction]) dan admin (`jalankanAksi`). Mengembalikan
/// `false` bila ada aksi lain yang sedang berjalan.
Future<T?> withBusyOverlay<T>(
  BuildContext context,
  Future<T> Function() action,
) async {
  if (_busy) return null;
  _busy = true;
  final nav = Navigator.of(context, rootNavigator: true);
  var shown = true;
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black26,
      useRootNavigator: true,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    ).whenComplete(() => shown = false),
  );
  try {
    return await action();
  } finally {
    _busy = false;
    if (shown && nav.mounted) nav.pop();
  }
}

/// Jalankan aksi repository dengan penanganan galat seragam (snackbar) dan
/// lapisan "memproses" (lihat [withBusyOverlay]).
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  if (_busy) return false;
  try {
    await withBusyOverlay(context, action);
    if (done != null) {
      showToastOn(messenger, done);
    }
    return true;
  } catch (e) {
    showToastOn(messenger, errorMessage(e), error: true);
    return false;
  }
}

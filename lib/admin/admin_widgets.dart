import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';

import '../core/brand.dart';
import '../core/format.dart';
import '../data/models.dart';
import 'admin_data.dart';
import 'admin_theme.dart';
import 'data/admin_repository.dart';

// ───────────────────────── Format waktu ─────────────────────────

/// "baru saja", "12 mnt lalu", "3 jam lalu", "2 hari lalu".
String waktuLalu(DateTime t, [DateTime? now]) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

/// "Sab, 21 Nov · 19.00–21.00"
String jadwalBooking(Booking b) =>
    '${tanggalPendek(b.tanggal)} · ${jam(b.jamMulai)}–${jam(b.jamSelesai)}';

// ───────────────────────── Panel ─────────────────────────

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AdminColors.panel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: AdminRadii.panelAll,
      // Bayangan sangat halus: panel terasa mengambang di kanvas.
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A1F1611),
          blurRadius: 18,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}

class PanelHeader extends StatelessWidget {
  const PanelHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AdminText.panelTitle),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: AdminText.caption),
            ],
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

/// Judul halaman + aksi di kanan.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: 12,
      spacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: AdminText.pageTitle),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AdminText.body.copyWith(color: AdminColors.muted),
            ),
          ],
        ),
        if (actions.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    ),
  );
}

// ───────────────────────── Tombol ─────────────────────────

class InkButton extends StatelessWidget {
  const InkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final bg = danger ? AdminColors.danger : AdminColors.ink;
    return FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon, size: 16),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: AdminColors.onInk,
        disabledBackgroundColor: AdminColors.barSoft,
        disabledForegroundColor: AdminColors.muted,
        textStyle: AdminText.button,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: AdminRadii.pillAll),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AdminColors.danger : AdminColors.text;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        textStyle: AdminText.button,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: BorderSide(
          color: danger ? AdminColors.dangerSoft : AdminColors.line,
          width: 1.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: AdminRadii.pillAll),
      ),
    );
  }
}

/// Tautan kecil "Lihat semua →".
class LinkButton extends StatelessWidget {
  const LinkButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: AdminColors.ink,
      textStyle: AdminText.label.copyWith(fontWeight: FontWeight.w600),
      minimumSize: const Size(0, 36),
      shape: RoundedRectangleBorder(borderRadius: AdminRadii.pillAll),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: 4),
        const Icon(LucideIcons300.arrowRight, size: 14),
      ],
    ),
  );
}

// ───────────────────────── Pil status ─────────────────────────

class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    required this.fg,
    required this.bg,
    this.icon,
    this.maxLines = 1,
  });

  final String text;
  final Color fg;
  final Color bg;
  final IconData? icon;

  /// Naikkan untuk pesan panjang yang tidak boleh terpotong.
  final int maxLines;

  /// Status booking. Pakai `store.labelStatus(b)`, bukan `b.status`, supaya
  /// booking yang dibatalkan tampil sebagai "Refund diproses/selesai".
  factory Pill.label(LabelStatus l) => Pill(l.teks, fg: l.fg, bg: l.bg);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: bg, borderRadius: AdminRadii.pillAll),
    // Text.rich (bukan Row) supaya pil memendek dengan elipsis bila ruangnya
    // sempit, tapi tetap aman dipakai di dalam tabel geser (lebar tak terbatas).
    child: Text.rich(
      TextSpan(
        children: [
          if (icon != null)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(icon, size: 12, color: fg),
              ),
            ),
          TextSpan(text: text),
        ],
      ),
      style: AdminText.label.copyWith(color: fg),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

/// Sisa waktu sebelum tenggat SLA: aman (netral), < 6 jam (kuning), lewat (merah).
class SlaPill extends StatelessWidget {
  const SlaPill({super.key, required this.tenggat});
  final DateTime tenggat;

  @override
  Widget build(BuildContext context) {
    final sisa = tenggat.difference(DateTime.now());
    if (sisa.isNegative) {
      final lewat = -sisa.inHours;
      return Pill(
        lewat < 1 ? 'Lewat tenggat' : 'Lewat $lewat jam',
        fg: AdminColors.danger,
        bg: AdminColors.dangerSoft,
        icon: LucideIcons300.triangleAlert,
      );
    }
    final jamSisa = sisa.inHours;
    final teks = jamSisa < 1
        ? 'Sisa ${sisa.inMinutes} mnt'
        : 'Sisa $jamSisa jam';
    if (jamSisa < 6) {
      return Pill(
        teks,
        fg: AdminColors.warning,
        bg: AdminColors.warningSoft,
        icon: LucideIcons300.clock,
      );
    }
    return Pill(
      teks,
      fg: AdminColors.muted,
      bg: AdminColors.neutralSoft,
      icon: LucideIcons300.clock,
    );
  }
}

// ───────────────────────── Kotak statistik ─────────────────────────

/// Kotak "Quick Stats": ikon bulat, angka, label. Bisa diklik.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
    this.highlight = false,
    this.alert = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;
  final bool highlight;

  /// Tanda titik merah bila ada yang melewati tenggat.
  final bool alert;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminColors.subtle,
      borderRadius: AdminRadii.tileAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AdminRadii.tileAll,
        mouseCursor: onTap == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: highlight ? AdminColors.ink : AdminColors.panel,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: highlight ? AdminColors.onInk : AdminColors.text,
                    ),
                  ),
                  if (alert)
                    Positioned(
                      right: -1,
                      top: -1,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AdminColors.danger,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AdminColors.subtle,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: AdminText.statValue),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AdminText.caption,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Avatar ─────────────────────────

/// Logo Rapatin: tanda putih di kotak cokelat (sama dengan ikon web).
class TandaRapatin extends StatelessWidget {
  const TandaRapatin({super.key, this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: AdminColors.ink,
      borderRadius: BorderRadius.circular(size * 11 / 36),
    ),
    alignment: Alignment.center,
    padding: EdgeInsets.all(size * 0.17),
    child: Image.asset(Brand.logoPutih, semanticLabel: 'Logo Rapatin'),
  );
}

/// Logo + nama produk, dipakai di sidebar dan halaman masuk.
class MerekRapatin extends StatelessWidget {
  const MerekRapatin({super.key, this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TandaRapatin(size: size),
      SizedBox(width: size * 10 / 36),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rapatin', style: AdminText.panelTitle.copyWith(height: 1.1)),
            Text('Panel admin', style: AdminText.caption),
          ],
        ),
      ),
    ],
  );
}

class Inisial extends StatelessWidget {
  const Inisial(this.nama, {super.key, this.size = 36, this.dark = false});
  final String nama;
  final double size;
  final bool dark;

  String get _teks {
    final kata = nama.trim().split(RegExp(r'\s+'));
    if (kata.length >= 2) return '${kata[0][0]}${kata[1][0]}'.toUpperCase();
    return kata.first.substring(0, 2).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: dark ? AdminColors.ink : AdminColors.canvas,
      shape: BoxShape.circle,
    ),
    child: Text(
      _teks,
      style: AdminText.label.copyWith(
        fontSize: size * 0.34,
        color: dark ? AdminColors.onInk : AdminColors.text,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

// ───────────────────────── Baris info & salin ─────────────────────────

/// Label kecil di atas, nilai di bawah.
class InfoItem extends StatelessWidget {
  const InfoItem(this.label, this.value, {super.key, this.mono = false});
  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.toUpperCase(), style: AdminText.monoLabel),
      const SizedBox(height: 4),
      Text(value, style: mono ? AdminText.mono : AdminText.bodyStrong),
    ],
  );
}

/// Baris "label ........ nilai" untuk rincian biaya.
class RincianRow extends StatelessWidget {
  const RincianRow(
    this.label,
    this.value, {
    super.key,
    this.strong = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool strong;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: strong
                ? AdminText.bodyStrong
                : AdminText.body.copyWith(color: AdminColors.muted),
          ),
        ),
        Text(
          value,
          style: (strong ? AdminText.bodyStrong : AdminText.body).copyWith(
            color: valueColor,
          ),
        ),
      ],
    ),
  );
}

Future<void> salin(BuildContext context, String teks, {String? label}) async {
  await Clipboard.setData(ClipboardData(text: teks));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('${label ?? teks} disalin')));
}

/// Nomor rekening + tombol salin.
class RekeningCard extends StatelessWidget {
  const RekeningCard({
    super.key,
    required this.bank,
    required this.nomor,
    required this.atasNama,
  });

  final String bank;
  final String nomor;
  final String atasNama;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
    decoration: BoxDecoration(
      color: AdminColors.subtle,
      borderRadius: AdminRadii.tileAll,
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AdminColors.panel,
            shape: BoxShape.circle,
          ),
          child: const Icon(LucideIcons300.landmark, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$bank · $atasNama', style: AdminText.caption),
              Text(nomor, style: AdminText.mono.copyWith(fontSize: 15)),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Salin nomor rekening',
          onPressed: () => salin(context, nomor, label: 'Nomor rekening'),
          icon: const Icon(LucideIcons300.copy, size: 18),
        ),
      ],
    ),
  );
}

// ───────────────────────── Kosong ─────────────────────────

class KosongState extends StatelessWidget {
  const KosongState({
    super.key,
    required this.icon,
    required this.judul,
    required this.pesan,
  });

  final IconData icon;
  final String judul;
  final String pesan;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AdminColors.subtle,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24, color: AdminColors.muted),
          ),
          const SizedBox(height: 12),
          Text(judul, style: AdminText.bodyStrong, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(pesan, style: AdminText.caption, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

// ───────────────────────── Segmen filter ─────────────────────────

/// Pilihan berbentuk pil (mis. "Menunggu 4 · Selesai").
class SegmenPil<T> extends StatelessWidget {
  const SegmenPil({
    super.key,
    required this.pilihan,
    required this.nilai,
    required this.onChanged,
  });

  final List<(T, String)> pilihan;
  final T nilai;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final (v, label) in pilihan)
        _PilPilihan(label: label, aktif: v == nilai, onTap: () => onChanged(v)),
    ],
  );
}

class _PilPilihan extends StatelessWidget {
  const _PilPilihan({
    required this.label,
    required this.aktif,
    required this.onTap,
  });
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: aktif ? AdminColors.ink : AdminColors.subtle,
    borderRadius: AdminRadii.pillAll,
    child: InkWell(
      onTap: onTap,
      borderRadius: AdminRadii.pillAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          label,
          style: AdminText.label.copyWith(
            color: aktif ? AdminColors.onInk : AdminColors.text,
          ),
        ),
      ),
    ),
  );
}

// ───────────────────────── Tabel ─────────────────────────

/// Kolom tabel: judul + flex lebar.
class Kolom {
  const Kolom(this.judul, {this.flex = 1, this.kanan = false});
  final String judul;
  final int flex;
  final bool kanan;
}

class TabelHeader extends StatelessWidget {
  const TabelHeader({super.key, required this.kolom, this.leading});
  final List<Kolom> kolom;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: AdminColors.subtle,
      borderRadius: AdminRadii.controlAll,
    ),
    child: Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 8)],
        for (final k in kolom)
          Expanded(
            flex: k.flex,
            child: Text(
              k.judul,
              style: AdminText.caption.copyWith(fontWeight: FontWeight.w500),
              textAlign: k.kanan ? TextAlign.right : TextAlign.left,
            ),
          ),
      ],
    ),
  );
}

class TabelBaris extends StatelessWidget {
  const TabelBaris({
    super.key,
    required this.kolom,
    required this.sel,
    this.onTap,
    this.leading,
    this.terpilih = false,
  });

  final List<Kolom> kolom;
  final List<Widget> sel;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool terpilih;

  @override
  Widget build(BuildContext context) => Material(
    color: terpilih ? AdminColors.subtle : Colors.transparent,
    borderRadius: AdminRadii.controlAll,
    child: InkWell(
      onTap: onTap,
      borderRadius: AdminRadii.controlAll,
      hoverColor: AdminColors.subtle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AdminColors.line)),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            for (var i = 0; i < kolom.length; i++)
              Expanded(
                flex: kolom[i].flex,
                child: Align(
                  alignment: kolom[i].kanan
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: sel[i],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Tabel tetap terbaca di layar sempit: lebar minimum + geser horizontal.
class TabelGeser extends StatelessWidget {
  const TabelGeser({super.key, required this.child, this.minimum = 860});
  final Widget child;
  final double minimum;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth >= minimum) return child;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: minimum, child: child),
      );
    },
  );
}

/// Teks sel dua baris: utama tebal + keterangan abu.
class SelDuaBaris extends StatelessWidget {
  const SelDuaBaris(this.utama, this.ket, {super.key, this.monoUtama = false});
  final String utama;
  final String ket;
  final bool monoUtama;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        utama,
        style: monoUtama ? AdminText.mono : AdminText.tableStrong,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      Text(
        ket,
        style: AdminText.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );
}

// ───────────────────────── Daftar + detail ─────────────────────────

/// Layout antrian: daftar di kiri, detail item terpilih di kanan.
/// Di layar sempit keduanya ditumpuk.
class DaftarDetail extends StatelessWidget {
  const DaftarDetail({
    super.key,
    required this.daftar,
    required this.detail,
    this.lebarDaftar = 360,
  });

  final Widget daftar;
  final Widget detail;
  final double lebarDaftar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < 900) {
        return ListView(
          children: [
            SizedBox(height: 360, child: daftar),
            const SizedBox(height: 12),
            detail,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: lebarDaftar, child: daftar),
          const SizedBox(width: 12),
          Expanded(child: SingleChildScrollView(child: detail)),
        ],
      );
    },
  );
}

/// Kartu item di daftar antrian.
class KartuAntrian extends StatelessWidget {
  const KartuAntrian({
    super.key,
    required this.terpilih,
    required this.onTap,
    required this.child,
  });

  final bool terpilih;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Material(
      color: terpilih ? AdminColors.inkSoft : AdminColors.panel,
      borderRadius: AdminRadii.tileAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AdminRadii.tileAll,
        hoverColor: AdminColors.subtle,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: AdminRadii.tileAll,
            border: Border.all(
              color: terpilih ? AdminColors.ink : AdminColors.line,
              width: terpilih ? 1.5 : 1,
            ),
          ),
          child: child,
        ),
      ),
    ),
  );
}

/// Pita hasil di detail item yang sudah diproses.
class PitaHasil extends StatelessWidget {
  const PitaHasil({
    super.key,
    required this.ok,
    required this.judul,
    required this.pesan,
  });

  final bool ok;
  final String judul;
  final String pesan;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: ok ? AdminColors.successSoft : AdminColors.dangerSoft,
      borderRadius: AdminRadii.tileAll,
    ),
    child: Row(
      children: [
        Icon(
          ok ? LucideIcons300.circleCheck : LucideIcons300.circleX,
          color: ok ? AdminColors.success : AdminColors.danger,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: AdminText.bodyStrong),
              Text(
                pesan,
                style: AdminText.caption.copyWith(color: AdminColors.text),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// ───────────────────────── Dialog konfirmasi referensi ─────────────────────────

/// Minta nomor referensi transfer sebelum menandai uang sudah dikirim.
Future<String?> mintaReferensi(
  BuildContext context, {
  required String judul,
  required String ringkasan,
  required String tombol,
}) {
  final ctrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul, style: AdminText.panelTitle),
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ringkasan, style: AdminText.body),
              const SizedBox(height: 16),
              Text('No. referensi transfer', style: AdminText.label),
              const SizedBox(height: 6),
              TextFormField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'mis. TRF-2611-0042',
                ),
                validator: (v) => (v == null || v.trim().length < 4)
                    ? 'Isi no. referensi dari mutasi bank'
                    : null,
                onFieldSubmitted: (_) {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(ctx, ctrl.text.trim());
                  }
                },
              ),
              const SizedBox(height: 6),
              Text(
                'Dipakai untuk menelusuri transfer bila ada komplain.',
                style: AdminText.caption,
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: [
        GhostButton(label: 'Batal', onPressed: () => Navigator.pop(ctx)),
        InkButton(
          label: tombol,
          icon: LucideIcons300.check,
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, ctrl.text.trim());
            }
          },
        ),
      ],
    ),
  );
}

void kabari(BuildContext context, String pesan) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(pesan)));
}

/// Jalankan aksi admin. Bila berhasil tampilkan [sukses]; bila gagal
/// tampilkan pesan galat dari repository. Mengembalikan true bila berhasil.
Future<bool> jalankanAksi(
  BuildContext context,
  Future<void> Function() aksi, {
  String? sukses,
}) async {
  final pesan = ScaffoldMessenger.of(context);
  try {
    await aksi();
  } catch (e) {
    pesan
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AdminColors.danger,
          content: Text('Gagal: ${pesanGalat(e)}'),
        ),
      );
    return false;
  }
  if (sukses != null) {
    pesan
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(sukses)));
  }
  return true;
}

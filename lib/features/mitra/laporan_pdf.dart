import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/format.dart';

/// Data laporan bulanan mitra (dipakai layar Laporan dan berkas PDF).
class LaporanBulanan {
  const LaporanBulanan({
    required this.namaTempat,
    required this.bulan,
    required this.tahun,
    required this.rombongan,
    required this.orangDatang,
    required this.kotor,
    required this.feePerBooking,
    required this.rating,
    required this.ulasan,
    required this.perMinggu,
    required this.organisasi,
  });

  final String namaTempat;
  final String bulan;
  final int tahun;
  final int rombongan;
  final int orangDatang;
  final int kotor;
  final int feePerBooking;
  final double rating;
  final int ulasan;

  /// (rentang tanggal, jumlah rombongan, pendapatan bersih).
  final List<(String, int, int)> perMinggu;

  /// (nama organisasi, berapa kali booking).
  final List<(String, int)> organisasi;

  int get fee => rombongan * feePerBooking;
  int get bersih => kotor - fee;
}

/// Susun laporan bulanan sebagai PDF A4.
///
/// Memakai font bawaan PDF (Helvetica), jadi teks dibatasi ke karakter
/// Latin dasar: tanda minus ditulis "-", bukan "−".
Future<Uint8List> buatLaporanPdf(LaporanBulanan l, {DateTime? dibuat}) {
  const espresso = PdfColor.fromInt(0xFF5B3A29);
  const muted = PdfColor.fromInt(0xFF75685F);
  const garis = PdfColor.fromInt(0xFFE6DDD2);
  const lembut = PdfColor.fromInt(0xFFF6F1EA);
  const merah = PdfColor.fromInt(0xFFB03A27);
  final waktu = dibuat ?? DateTime.now();

  pw.Widget judul(String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
    child: pw.Text(
      t,
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
    ),
  );

  pw.Widget tabel(List<String> kepala, List<List<Object>> isi) =>
      pw.TableHelper.fromTextArray(
        headers: kepala,
        data: isi,
        border: null,
        headerStyle: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        headerDecoration: const pw.BoxDecoration(color: espresso),
        cellStyle: const pw.TextStyle(fontSize: 10),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        oddRowDecoration: const pw.BoxDecoration(color: lembut),
        cellAlignments: {
          for (var i = 1; i < kepala.length; i++) i: pw.Alignment.centerRight,
        },
      );

  final doc = pw.Document(
    title: 'Laporan ${l.bulan} ${l.tahun} - ${l.namaTempat}',
    author: 'Rapatin',
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 36),
      footer: (c) => pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(
              'Dibuat otomatis oleh Rapatin, ${tanggalSingkat(waktu)} '
              '${waktu.year} ${jamMenit(waktu)} WIB',
              style: const pw.TextStyle(fontSize: 8, color: muted),
            ),
          ),
          pw.Text(
            'Hal. ${c.pageNumber}/${c.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: muted),
          ),
        ],
      ),
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'RAPATIN',
                    style: pw.TextStyle(
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: pw.FontWeight.bold,
                      color: espresso,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'Laporan Bulanan Mitra',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    '${l.namaTempat} - ${l.bulan} ${l.tahun}',
                    style: const pw.TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: pw.BoxDecoration(
                color: lembut,
                border: pw.Border.all(color: garis),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Pendapatan bersih',
                    style: const pw.TextStyle(fontSize: 8, color: muted),
                  ),
                  pw.Text(
                    rupiah(l.bersih),
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: espresso,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Divider(color: garis),
        judul('Ringkasan'),
        tabel(
          ['Keterangan', 'Nilai'],
          [
            ['Rombongan', '${l.rombongan}'],
            ['Orang datang', '${l.orangDatang}'],
            ['Omzet kotor dari Rapatin', rupiah(l.kotor)],
            [
              'Fee Rapatin (${l.rombongan} x ${rupiah(l.feePerBooking)})',
              pw.Text(
                '-${rupiah(l.fee)}',
                style: const pw.TextStyle(fontSize: 10, color: merah),
              ),
            ],
            ['Pendapatan bersih', rupiah(l.bersih)],
            [
              'Rating',
              '${l.rating.toStringAsFixed(1).replaceAll('.', ',')} '
                  '(${l.ulasan} ulasan)',
            ],
          ],
        ),
        judul('Pendapatan bersih per minggu'),
        tabel(
          ['Tanggal', 'Rombongan', 'Pendapatan bersih'],
          [
            for (final (tgl, n, nominal) in l.perMinggu)
              [
                '${tgl.replaceAll('–', '-')} ${l.bulan}',
                '$n',
                nominal == 0 ? '-' : rupiah(nominal),
              ],
          ],
        ),
        judul('Organisasi paling sering'),
        tabel(
          ['Organisasi', 'Booking'],
          [
            for (final (org, kali) in l.organisasi) [org, '$kali kali'],
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Pendapatan bersih = omzet kotor - fee Rapatin. Dana tiap booking '
          'diteruskan ke rekening pencairan setelah masa pembatalan berakhir.',
          style: const pw.TextStyle(fontSize: 8, color: muted),
        ),
      ],
    ),
  );
  return doc.save();
}

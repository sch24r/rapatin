import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/features/mitra/laporan_pdf.dart';

const _laporan = LaporanBulanan(
  namaTempat: 'King Kong Resto',
  bulan: 'Desember',
  tahun: 2026,
  rombongan: 4,
  orangDatang: 81,
  kotor: 3570000,
  feePerBooking: 20000,
  rating: 4.8,
  ulasan: 32,
  perMinggu: [
    ('1–7', 1, 900000),
    ('8–14', 2, 1585000),
    ('15–21', 1, 1005000),
    ('22–30', 0, 0),
  ],
  organisasi: [('BEM Fakultas Teknik', 2), ('HIMA Sipil', 1)],
);

void main() {
  test('fee dan pendapatan bersih laporan', () {
    expect(_laporan.fee, 80000);
    expect(_laporan.bersih, 3490000);
    // Total per minggu sama dengan pendapatan bersih bulan itu.
    expect(_laporan.perMinggu.fold(0, (s, w) => s + w.$3), _laporan.bersih);
  });

  test('laporan tersusun sebagai berkas PDF', () async {
    final data = await buatLaporanPdf(_laporan, dibuat: DateTime(2026, 12, 4));
    expect(ascii.decode(data.sublist(0, 5)), '%PDF-');
    expect(data.length, greaterThan(1000));

    // Untuk dicek manual: LAPORAN_PDF_OUT=path flutter test test/laporan_pdf_test.dart
    final keluar = Platform.environment['LAPORAN_PDF_OUT'];
    if (keluar != null) File(keluar).writeAsBytesSync(data);
  });
}

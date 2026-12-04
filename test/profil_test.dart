import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/data/models.dart';

void main() {
  group('inisialDari', () {
    test('dua kata: huruf depan tiap kata', () {
      expect(inisialDari('Alden Pratama'), 'AP');
      expect(inisialDari('mamed hidayat'), 'MH');
    });
    test('satu kata: dua huruf pertama', () {
      expect(inisialDari('Mamed'), 'MA');
      expect(inisialDari('A'), 'A');
    });
    test('kosong atau spasi saja: tanda tanya', () {
      expect(inisialDari(''), '?');
      expect(inisialDari('   '), '?');
    });
  });

  test('copyWith ProfilPengguna mempertahankan foto', () {
    const p = ProfilPengguna(
      nama: 'Alden Pratama',
      email: 'a@b.id',
      hp: '0812',
      kampus: 'ITS',
    );
    expect(p.copyWith(nama: 'Alden').foto, isNull);
    expect(p.copyWith(nama: 'Alden').inisial, 'AL');
  });
}

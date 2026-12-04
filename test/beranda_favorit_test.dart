import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/data/dummy_data.dart';
import 'package:rapatin/features/penyewa/penyewa_shell.dart';

void main() {
  test('ubahFavorit menyimpan lalu menghapus tempat', () {
    tempatFavorit.value = const {};
    ubahFavorit(kingKong);
    expect(tempatFavorit.value, {kingKong.id});
    ubahFavorit(kopiRotan);
    expect(tempatFavorit.value, {kingKong.id, kopiRotan.id});
    ubahFavorit(kingKong);
    expect(tempatFavorit.value, {kopiRotan.id});
    tempatFavorit.value = const {};
  });

  test('ruangPas memilih ruang aktif terkecil yang muat', () {
    // King Kong: Reguler 10–20, VIP 10–40, Privat 6–12.
    expect(ruangPas(kingKong, 25)?.nama, 'VIP');
    expect(ruangPas(kingKong, 15)?.nama, 'Reguler');
    expect(ruangPas(kingKong, 8)?.nama, 'Privat');
    expect(ruangPas(kingKong, 100), isNull);
  });
}

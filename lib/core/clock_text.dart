// Format jam tanpa dependensi Flutter (dipakai domain dan tool Dart murni).

/// Menit sejak tengah malam → "10.00".
String jamDariMenit(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}.${(minute % 60).toString().padLeft(2, '0')}';

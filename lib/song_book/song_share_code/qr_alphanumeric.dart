import 'dart:typed_data';

/// Zamiana bajtów na tekst z alfabetu trybu alfanumerycznego QR i z powrotem.
///
/// QR w trybie bajtowym zużywa 8 bitów na znak, więc base64 (6 bitów treści
/// na znak) marnuje 25% kodu. Tryb alfanumeryczny zużywa 5,5 bita na znak.
/// Z jego 45 znaków pomijamy spację (skanery i schowek lubią obcinać spacje na
/// końcach), więc znak niesie log2(44) ≈ 5,46 bita — strata ok. 0,8%.
/// Dane traktujemy jako jedną dużą liczbę zapisaną w systemie 44-kowym.
class QrAlphanumeric{

  static const String alphabet = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ\$%*+-./:';
  static const int _base = 44;

  // 44^9 < 2^53, więc grupy 9 cyfr mieszczą się w zwykłym int (także w JS).
  static const int _groupDigits = 9;
  static final int _groupBase = (){
    int v = 1;
    for(int i = 0; i < _groupDigits; i++) v *= _base;
    return v;
  }();
  static final BigInt _bigGroupBase = BigInt.from(_groupBase);

  static final Map<int, int> _digitOf = {
    for(int i = 0; i < alphabet.length; i++) alphabet.codeUnitAt(i): i
  };

  /// Przed danymi dokładamy bajt 0x01, żeby zera z przodu nie ginęły przy
  /// zamianie na liczbę (koszt: ok. 1 bit).
  static String encode(Uint8List bytes){
    final hex = StringBuffer('1');
    for(final b in bytes) hex.write(b.toRadixString(16).padLeft(2, '0'));
    BigInt n = BigInt.parse(hex.toString(), radix: 16);

    final groups = <int>[];
    while(n > BigInt.zero){
      groups.add((n % _bigGroupBase).toInt());
      n = n ~/ _bigGroupBase;
    }

    final digits = <int>[];
    for(int g = 0; g < groups.length; g++){
      int v = groups[g];
      final last = g == groups.length - 1;
      for(int i = 0; i < _groupDigits && (!last || v > 0); i++){
        digits.add(v % _base);
        v = v ~/ _base;
      }
    }
    return String.fromCharCodes(digits.reversed.map((d) => alphabet.codeUnitAt(d)));
  }

  /// Rzuca [FormatException] przy znaku spoza alfabetu lub braku znacznika.
  static Uint8List decode(String text){
    BigInt n = BigInt.zero;
    int start = text.length % _groupDigits;
    if(start == 0) start = _groupDigits;
    int pos = 0;
    while(pos < text.length){
      final end = pos == 0 ? start : pos + _groupDigits;
      int v = 0;
      int mul = 1;
      for(int i = pos; i < end; i++){
        final d = _digitOf[text.codeUnitAt(i)];
        if(d == null) throw FormatException('Niedozwolony znak w kodzie.', text, i);
        v = v*_base + d;
        mul *= _base;
      }
      n = n*BigInt.from(mul) + BigInt.from(v);
      pos = end;
    }

    final hex = n.toRadixString(16);
    if(hex.length.isEven || hex[0] != '1')
      throw const FormatException('Uszkodzony kod.');
    final result = Uint8List((hex.length - 1) ~/ 2);
    for(int i = 0; i < result.length; i++)
      result[i] = int.parse(hex.substring(1 + 2*i, 3 + 2*i), radix: 16);
    return result;
  }

}

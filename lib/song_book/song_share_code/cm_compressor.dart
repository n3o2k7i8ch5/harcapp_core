import 'dart:typed_data';

/// Bezstratny kompresor krótkich tekstów: model kontekstowy (mieszanie
/// predykcji bitowych z kilku rzędów kontekstu) + koder arytmetyczny.
///
/// Na krótkich tekstach ogólne kompresory (deflate, gzip) mają mało danych, by
/// się czegoś nauczyć. Tu model przed (de)kompresją „czyta” słownik — typowy
/// tekst tej samej dziedziny — więc od pierwszego bajtu zna polskie słowa,
/// akordy i szkielet JSON-a piosenki.
///
/// WAŻNE: wynik zależy od każdego szczegółu modelu i od słownika. Zmiana
/// czegokolwiek tutaj (stałych, kolejności, słownika) zmienia format: kody
/// zrobione starszą wersją przestaną się dekodować. Wtedy trzeba podbić wersję
/// formatu w [SongShareCode] i zostawić starą ścieżkę dekodowania.
///
/// Cała arytmetyka jest całkowitoliczbowa, mieści się w 32 bitach (i iloczyny
/// w 53), a przesunięcia dotyczą tylko liczb nieujemnych — wynik jest ten sam
/// na Dart VM i w przeglądarce.
class CmCompressor{

  final Uint8List dictionary;
  final int tableBits;

  const CmCompressor(this.dictionary, {this.tableBits = 22});

  Uint8List compress(Uint8List data){
    final model = _Model(tableBits, dictionary.length + data.length)..prime(dictionary);
    final out = BytesBuilder(copy: false);
    _writeVarint(out, data.length);
    final enc = _Encoder(out);
    for(final byte in data)
      for(int i = 7; i >= 0; i--){
        final bit = (byte >> i) & 1;
        enc.encode(bit, model.p());
        model.update(bit);
      }
    enc.flush();
    final result = out.takeBytes();
    // Dekoder za końcem danych czyta zera, więc końcowe zera są zbędne
    // (nagłówka z długością nie ruszamy).
    int end = result.length;
    final headerLength = _readVarint(result).$2;
    while(end > headerLength && result[end - 1] == 0) end--;
    return Uint8List.sublistView(result, 0, end);
  }

  /// Rzuca [FormatException], gdy dane nie są poprawnym wynikiem [compress].
  Uint8List decompress(Uint8List data){
    final (length, offset) = _readVarint(data);
    // Kompresja nie zmniejsza tekstu więcej niż kilkadziesiąt razy — większa
    // długość to śmieci, a nie piosenka.
    if(length > 64*(data.length + 16))
      throw const FormatException('Niepoprawna długość danych.');
    final model = _Model(tableBits, dictionary.length + length)..prime(dictionary);
    final dec = _Decoder(data, offset);
    final result = Uint8List(length);
    for(int j = 0; j < length; j++){
      int c = 0;
      for(int i = 0; i < 8; i++){
        final bit = dec.decode(model.p());
        model.update(bit);
        c = (c << 1) | bit;
      }
      result[j] = c;
    }
    return result;
  }

  static void _writeVarint(BytesBuilder out, int value){
    while(value >= 0x80){
      out.addByte((value & 0x7F) | 0x80);
      value = value >> 7;
    }
    out.addByte(value);
  }

  static (int, int) _readVarint(Uint8List data){
    int value = 0, shift = 0, i = 0;
    while(true){
      if(i >= data.length || shift > 28) throw const FormatException('Uszkodzony nagłówek.');
      final b = data[i++];
      value |= (b & 0x7F) << shift;
      if(b < 0x80) return (value, i);
      shift += 7;
    }
  }

}

// ---------------------------------------------------------------------------
// Funkcje logistyczne (w stałym przecinku, bez liczb zmiennoprzecinkowych).

/// squash(x) = 4096/(1+e^(-x/256)), x ∈ [-2047, 2047], wynik ∈ [1, 4095].
final Int32List _squashTable = (){
  const t = [1,2,3,6,10,16,27,45,73,120,194,310,488,747,1101,1546,2047,2549,
    2994,3348,3607,3785,3901,3975,4022,4050,4068,4079,4085,4089,4092,4093,4094];
  final table = Int32List(4096);
  for(int d = 0; d < 4096; d++){ // d = x + 2048
    final w = d & 127;
    final i = d >> 7;
    int v = (t[i]*(128 - w) + t[i + 1]*w + 64) >> 7;
    table[d] = v < 1 ? 1 : (v > 4095 ? 4095 : v);
  }
  return table;
}();

int _squash(int x){
  if(x > 2047) x = 2047;
  if(x < -2047) x = -2047;
  return _squashTable[x + 2048];
}

/// Odwrotność squash: p ∈ [0, 4095] → x ∈ [-2047, 2047].
final Int32List _stretchTable = (){
  final table = Int32List(4096);
  int pi = 0;
  for(int x = -2047; x <= 2047; x++){
    final v = _squash(x);
    for(int i = pi; i <= v; i++) table[i] = x;
    pi = v + 1;
  }
  for(int i = pi; i < 4096; i++) table[i] = 2047;
  return table;
}();

/// Deterministyczny generator (xorshift32) do tablic mieszających.
Uint32List _randomTable(int length, int seed){
  final table = Uint32List(length);
  int s = seed;
  for(int i = 0; i < length; i++){
    s = (s ^ (s << 13)) & 0xFFFFFFFF;
    s = s ^ (s >>> 17);
    s = (s ^ (s << 5)) & 0xFFFFFFFF;
    table[i] = s;
  }
  return table;
}

// ---------------------------------------------------------------------------
// Model.

class _Model{

  /// Rzędy kontekstu (liczba poprzednich bajtów).
  static const List<int> orders = [1, 2, 3, 4, 5, 6, 8];

  /// Wejścia mieszacza: rząd 0, [orders], bieżące słowo, bieżące + poprzednie
  /// słowo, model dopasowań, stała.
  static const int contexts = 1 + 7 + 2;
  static const int inputs = contexts + 2;

  /// Licznik uczy się w tempie 1/(n+1.5), gdzie n to liczba obserwacji
  /// (ograniczona do [_limit]).
  static const int _limit = 255;
  static final Int32List _rate = (){
    final t = Int32List(_limit + 1);
    for(int n = 0; n <= _limit; n++) t[n] = (65536*2) ~/ (2*n + 3);
    return t;
  }();

  static final Uint32List _byteHash = _randomTable(256*16, 0x2545F491);
  static final Uint32List _bitHash = _randomTable(256, 0x9E3779B9);

  final int mask;
  final Uint16List prob;  // P(1) w 16 bitach
  final Uint8List count;

  final Uint8List history = Uint8List(16); // ostatnie bajty (bufor cykliczny)
  int histPos = 0;
  int c0 = 1;
  int bitPos = 0;
  int wordHash = 0;
  int prevWordHash = 0;
  int lastByte = 0;

  final Uint32List ctxHash = Uint32List(contexts);
  final Int32List idx = Int32List(contexts);
  final Int32List st = Int32List(inputs);

  // Model dopasowań: szuka wcześniejszego wystąpienia ostatnich [_matchMin]
  // bajtów (w słowniku albo już przetworzonych danych) i przewiduje, że dalej
  // będzie tak samo. Piosenki dużo się powtarzają: refreny, ciągi akordów.
  static const int _matchMin = 5;
  static const int _matchHashBits = 18;
  final Uint8List buf;
  int bufLen = 0;
  final Int32List matchTable = Int32List(1 << _matchHashBits);
  int matchPtr = 0;
  int matchLen = 0;
  int expectedBit = 0;
  final Uint16List matchProb = Uint16List(64*2)..fillRange(0, 64*2, 32768);
  final Uint8List matchCount = Uint8List(64*2);
  int matchIdx = -1;

  // Dwa mieszacze, każdy z zestawem wag wybieranym przez inny kontekst.
  final Int32List weights1 = Int32List(256*4*inputs);
  final Int32List weights2 = Int32List(256*4*inputs);
  int wb1 = 0, wb2 = 0;
  int dot1 = 0, dot2 = 0;
  int pr1 = 2048, pr2 = 2048;

  // APM (adaptive probability map): koryguje wynik mieszaczy w kontekście
  // poprzedniego bajtu.
  final Uint16List apm = Uint16List(256*256*33);
  int apmIdx = 0;
  int prMix = 2048;
  int pr = 2048;

  _Model(int tableBits, int bufCapacity):
        mask = (1 << tableBits) - 1,
        prob = Uint16List(1 << tableBits)..fillRange(0, 1 << tableBits, 32768),
        count = Uint8List(1 << tableBits),
        buf = Uint8List(bufCapacity + 1){
    weights1.fillRange(0, weights1.length, 65536 ~/ 4);
    weights2.fillRange(0, weights2.length, 65536 ~/ 4);
    for(int c = 0; c < 256*256; c++)
      for(int j = 0; j < 33; j++)
        apm[c*33 + j] = _squash((j - 16)*128)*16;
    _newByte();
  }

  void prime(Uint8List text){
    for(final byte in text)
      for(int i = 7; i >= 0; i--){
        p();
        update((byte >> i) & 1);
      }
  }

  int _hashBytes(int seed, int n){
    int h = _byteHash[seed];
    for(int k = 1; k <= n; k++){
      final b = history[(histPos - k) & 15];
      h = ((h << 7) & 0xFFFFFFFF) | (h >>> 25);
      h = h ^ _byteHash[(k & 15)*256 + b];
    }
    return h;
  }

  static int _matchBucket(int len) => len == 0 ? 0 : (len < 16 ? 1 : (len < 32 ? 2 : 3));

  void _newByte(){
    ctxHash[0] = _byteHash[0];
    for(int i = 0; i < orders.length; i++)
      ctxHash[i + 1] = _hashBytes(i + 1, orders[i]);
    ctxHash[orders.length + 1] = wordHash ^ _byteHash[256*15 + 1];
    ctxHash[orders.length + 2] = ((wordHash << 3) & 0xFFFFFFFF) ^ prevWordHash ^ _byteHash[256*15 + 2];

    final int cls;
    if(lastByte >= 0x80 || (lastByte >= 0x61 && lastByte <= 0x7A)) cls = 0; // mała litera / znak spoza ASCII
    else if(lastByte >= 0x41 && lastByte <= 0x5A) cls = 1; // wielka litera
    else if(lastByte == 0x20) cls = 2;
    else cls = 3;
    wb2 = cls*256*inputs;
    wb1 = _matchBucket(matchLen)*256*inputs;
  }

  /// P(następny bit = 1), 12 bitów, w przedziale [1, 4095].
  int p(){
    final bh = _bitHash[c0];
    for(int i = 0; i < contexts; i++){
      final j = (ctxHash[i] ^ bh) & mask;
      idx[i] = j;
      st[i] = count[j] == 0 ? 0 : _stretchTable[prob[j] >> 4];
    }

    // Model dopasowań.
    if(matchLen > 0 && ((buf[matchPtr] + 256) >> (8 - bitPos)) == c0){
      expectedBit = (buf[matchPtr] >> (7 - bitPos)) & 1;
      final l = matchLen > 63 ? 63 : matchLen;
      matchIdx = l*2 + expectedBit;
      final s = _stretchTable[matchProb[matchIdx] >> 4];
      st[contexts] = s;
    }
    else{
      if(matchLen > 0) matchLen = 0;
      matchIdx = -1;
      st[contexts] = 0;
    }
    st[contexts + 1] = 256;

    final b1 = wb1 + c0*inputs;
    final b2 = wb2 + c0*inputs;
    int d1 = 0, d2 = 0;
    for(int i = 0; i < inputs; i++){
      d1 += weights1[b1 + i]*st[i];
      d2 += weights2[b2 + i]*st[i];
    }
    dot1 = _clampSt(d1 ~/ 65536);
    dot2 = _clampSt(d2 ~/ 65536);
    pr1 = _squash(dot1);
    pr2 = _squash(dot2);
    final mixSt = (dot1 + dot2) ~/ 2;
    prMix = _squash(mixSt);

    // APM: interpolacja między dwoma przedziałami.
    final pos = (mixSt + 2048)*32; // 0..131040
    final lo = pos ~/ 4096;
    final w = pos - lo*4096;
    final base = ((lastByte << 8) | c0)*33 + lo;
    final hi = lo < 32 ? base + 1 : base;
    final a = (apm[base]*(4096 - w) + apm[hi]*w) ~/ 4096;
    apmIdx = w < 2048 ? base : hi;
    int out = (prMix + 3*(a >> 4)) ~/ 4;
    if(out < 1) out = 1;
    if(out > 4095) out = 4095;
    pr = out;
    return pr;
  }

  static int _clampSt(int x) => x > 2047 ? 2047 : (x < -2047 ? -2047 : x);

  void update(int bit){
    final err1 = ((bit << 12) - pr1)*_mixRate;
    final err2 = ((bit << 12) - pr2)*_mixRate;
    final b1 = wb1 + c0*inputs;
    final b2 = wb2 + c0*inputs;
    for(int i = 0; i < inputs; i++){
      weights1[b1 + i] += (st[i]*err1) ~/ 1024;
      weights2[b2 + i] += (st[i]*err2) ~/ 1024;
    }

    final target = bit == 1 ? 65535 : 0;
    for(int i = 0; i < contexts; i++){
      final j = idx[i];
      final n = count[j];
      prob[j] += ((target - prob[j])*_rate[n]) ~/ 65536;
      if(n < _limit) count[j] = n + 1;
    }

    if(matchIdx >= 0){
      final n = matchCount[matchIdx];
      matchProb[matchIdx] += ((target - matchProb[matchIdx])*_rate[n]) ~/ 65536;
      if(n < _limit) matchCount[matchIdx] = n + 1;
    }

    apm[apmIdx] += (target - apm[apmIdx]) ~/ 64;

    c0 = (c0 << 1) | bit;
    bitPos++;
    if(bitPos == 8){
      final c = c0 & 255;
      c0 = 1;
      bitPos = 0;
      _byteDone(c);
    }
  }

  void _byteDone(int c){
    history[histPos] = c;
    histPos = (histPos + 1) & 15;
    lastByte = c;

    buf[bufLen++] = c;
    // Hash ostatnich _matchMin bajtów: liczony od nowa (krótko), żeby nie
    // zależał od starszych bajtów.
    int h = 0;
    if(bufLen >= _matchMin){
      for(int k = bufLen - _matchMin; k < bufLen; k++)
        h = (((h << 5) & 0xFFFFFFFF) | (h >>> 27)) ^ _byteHash[256*13 + buf[k]];
      h = h & ((1 << _matchHashBits) - 1);
    }

    if(matchLen > 0){
      matchLen++;
      matchPtr++;
    }
    else if(bufLen >= _matchMin){
      final cand = matchTable[h];
      if(cand > 0){
        int len = 0;
        while(len < 64 && cand - len - 1 >= 0 && buf[cand - len - 1] == buf[bufLen - len - 1]) len++;
        if(len >= _matchMin){
          matchLen = len;
          matchPtr = cand;
        }
      }
    }
    if(bufLen >= _matchMin) matchTable[h] = bufLen;
    if(matchPtr >= bufLen) matchLen = 0;

    final isLetter = c >= 0x80 || (c >= 0x61 && c <= 0x7A) || (c >= 0x41 && c <= 0x5A);
    if(isLetter){
      final lc = (c >= 0x41 && c <= 0x5A) ? c + 32 : c;
      wordHash = (((wordHash << 5) & 0xFFFFFFFF) | (wordHash >>> 27)) ^ _byteHash[256*14 + lc];
    }
    else if(wordHash != 0){
      prevWordHash = wordHash;
      wordHash = 0;
    }
    _newByte();
  }

  static const int _mixRate = 1;

}

// ---------------------------------------------------------------------------
// Koder arytmetyczny (binarny, 32-bitowy).

class _Encoder{
  final BytesBuilder out;
  int x1 = 0, x2 = 0xFFFFFFFF;
  _Encoder(this.out);

  void encode(int bit, int p){
    final xmid = x1 + ((x2 - x1) >>> 12)*p;
    if(bit == 1) x2 = xmid; else x1 = xmid + 1;
    while(((x1 ^ x2) & 0xFF000000) == 0){
      out.addByte(x2 >>> 24);
      x1 = (x1 << 8) & 0xFFFFFFFF;
      x2 = ((x2 << 8) & 0xFFFFFFFF) | 255;
    }
  }

  /// Najwyższe bajty x1 i x2 zawsze się różnią, więc liczba „najwyższy bajt
  /// x2, potem zera” leży w [x1, x2] — wystarczy wypisać ten jeden bajt, bo
  /// dekoder dopełnia brakujące bajty zerami.
  void flush() => out.addByte(x2 >>> 24);
}

class _Decoder{
  final Uint8List data;
  int pos;
  int x1 = 0, x2 = 0xFFFFFFFF, x = 0;

  _Decoder(this.data, this.pos){
    for(int i = 0; i < 4; i++) x = ((x << 8) & 0xFFFFFFFF) | _next();
  }

  int _next() => pos < data.length ? data[pos++] : 0;

  int decode(int p){
    final xmid = x1 + ((x2 - x1) >>> 12)*p;
    final int bit;
    if(x <= xmid){ bit = 1; x2 = xmid; }
    else{ bit = 0; x1 = xmid + 1; }
    while(((x1 ^ x2) & 0xFF000000) == 0){
      x1 = (x1 << 8) & 0xFFFFFFFF;
      x2 = ((x2 << 8) & 0xFFFFFFFF) | 255;
      x = ((x << 8) & 0xFFFFFFFF) | _next();
    }
    return bit;
  }
}

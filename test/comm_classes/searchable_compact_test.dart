import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/text_utils.dart';

void main(){

  group('searchableCompact', (){

    test('składa litery jak searchableWords, bez spacji', (){
      expect(searchableCompact('Żółw'), 'zolw');
      expect(searchableCompact('Łódź'), 'lodz');
      expect(searchableCompact('ŁÓDŹ nad Wartą'), 'lodznadwarta');
      expect(searchableCompact("Don't stop"), 'dontstop');
      expect(searchableCompact('Skål Straße Bjørn'), 'skalstrassebjorn');
      expect(searchableCompact(' :- '), '');
    });

    test('ten sam wynik co searchableWords po usunięciu spacji', (){
      for(final text in ['Żółw, ŁZY i ŹRÓDŁO', 'Biało-czerwona/x_y (1944)', 'Ærø Đorđe ŁÓDŹ ﬁn', 'z\u0307o\u0301lw'])
        expect(searchableCompact(text), searchableWords(text).replaceAll(' ', ''));
    });

    test('fraza znajduje się w tekście bez względu na ogonki i wielkość liter', (){
      expect(searchableCompact('Żółw').contains(searchableCompact('zolw')), isTrue);
      expect(searchableCompact('Piosenka o Łodzi').contains(searchableCompact('LODZ')), isTrue);
      expect(searchableCompact('Żółw').contains(searchableCompact('lodz')), isFalse);
    });

  });

}

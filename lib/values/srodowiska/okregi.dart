import 'package:harcapp_core/values/org_base.dart';
import 'package:harcapp_core/values/srodowiska/models.dart';

// ===== Pseudo-okręgi (dummy) =====
// ZHP nie ma okręgów organizacyjnie — chorągwie wskazują na ten pseudo-okręg,
// żeby model był jednolity: Hufiec → Chorągiew → Okręg → Org. UI traktuje
// dummy-okręgi (z `_` w slugu) jako brak okręgu.
const okregZhpRoot = Okreg('_zhp', '', Org.zhp);

// ===== Okręgi ZHR =====
const okregDolnoslaski = Okreg('dolnoslaski', 'Okręg Dolnośląski', Org.zhr);
const okregGornoslaski = Okreg('gornoslaski', 'Okręg Górnośląski', Org.zhr);
const okregKujawskoPomorski = Okreg('kujawsko_pomorski', 'Okręg Kujawsko-Pomorski', Org.zhr);
const okregLubelski = Okreg('lubelski', 'Okręg Lubelski', Org.zhr);
const okregLodzki = Okreg('lodzki', 'Okręg Łódzki', Org.zhr);
const okregMalopolski = Okreg('malopolski', 'Okręg Małopolski', Org.zhr);
const okregMazowiecki = Okreg('mazowiecki', 'Okręg Mazowiecki', Org.zhr);
const okregPodkarpacki = Okreg('podkarpacki', 'Okręg Podkarpacki', Org.zhr);
const okregPomorski = Okreg('pomorski', 'Okręg Pomorski', Org.zhr);
const okregPolnocnoZachodni = Okreg('polnocno_zachodni', 'Okręg Północno-Zachodni', Org.zhr);
const okregStaropolski = Okreg('staropolski', 'Okręg Staropolski', Org.zhr);
const okregWielkopolski = Okreg('wielkopolski', 'Okręg Wielkopolski', Org.zhr);

const List<Okreg> okregi = [
  okregDolnoslaski,
  okregGornoslaski,
  okregKujawskoPomorski,
  okregLubelski,
  okregLodzki,
  okregMalopolski,
  okregMazowiecki,
  okregPodkarpacki,
  okregPomorski,
  okregPolnocnoZachodni,
  okregStaropolski,
  okregWielkopolski,
];

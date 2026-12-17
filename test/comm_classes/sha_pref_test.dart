import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:harcapp_core/comm_classes/sha_pref.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// Pamięć ustawień, której zapisy kończą się dopiero po otwarciu [gate].
class _GatedStore extends InMemorySharedPreferencesStore{
  _GatedStore(): super.empty();

  Completer<void> gate = Completer<void>();
  int removes = 0;
  int clears = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await gate.future;
    return super.setValue(valueType, key, value);
  }

  @override
  Future<bool> remove(String key) async {
    removes++;
    await gate.future;
    return super.remove(key);
  }

  @override
  Future<bool> clear() async {
    clears++;
    await gate.future;
    return super.clear();
  }
}

void _resetCustomMethods() => ShaPref.setCustomMethods(
  customGetBoolOrNull: null, customSetBool: null,
  customGetStringOrNull: null, customSetString: null,
  customGetStringListOrNull: null, customSetStringList: null,
  customGetMapJsonStrOrNull: null, customSetMap: null,
  customGetIntOrNull: null, customSetInt: null,
  customGetDoubleOrNull: null, customSetDouble: null,
  customGetDateTimeStrOrNull: null, customSetDateTime: null,
  customExists: null, customRemove: null, customClear: null,
);

/// Czy [future] skończy się, zanim [store] otworzy bramkę.
Future<bool> _completesBeforeGate(Future<void> future, _GatedStore store) async {
  bool done = false;
  final Future<void> tracked = future.then((_) => done = true);
  await pumpEventQueue();
  final bool before = done;
  store.gate.complete();
  await tracked;
  return before;
}

void main(){

  late _GatedStore store;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.resetStatic();
    store = _GatedStore();
    SharedPreferencesStorePlatform.instance = store;
    store.gate.complete();
    await ShaPref.init();
    store.gate = Completer<void>();
  });

  tearDown(_resetCustomMethods);

  group('zapis czeka na pamięć ustawień', (){
    test('setString', () async =>
        expect(await _completesBeforeGate(ShaPref.setString('k', 'v'), store), isFalse));
    test('setStringList', () async =>
        expect(await _completesBeforeGate(ShaPref.setStringList('k', ['v']), store), isFalse));
    test('setMap', () async =>
        expect(await _completesBeforeGate(ShaPref.setMap('k', {'a': 1}), store), isFalse));
    test('setBool', () async =>
        expect(await _completesBeforeGate(ShaPref.setBool('k', true), store), isFalse));
    test('setInt', () async =>
        expect(await _completesBeforeGate(ShaPref.setInt('k', 1), store), isFalse));
    test('setDouble', () async =>
        expect(await _completesBeforeGate(ShaPref.setDouble('k', 1.5), store), isFalse));
    test('setDateTime', () async =>
        expect(await _completesBeforeGate(ShaPref.setDateTime('k', DateTime(2026)), store), isFalse));
    test('set', () async =>
        expect(await _completesBeforeGate(ShaPref.set('k', 'v'), store), isFalse));
    test('remove', () async =>
        expect(await _completesBeforeGate(ShaPref.remove('k'), store), isFalse));
    test('set z null usuwa', () async {
      expect(await _completesBeforeGate(ShaPref.set('k', null), store), isFalse);
      expect(store.removes, 1);
    });
    test('setDateTime z null usuwa', () async {
      expect(await _completesBeforeGate(ShaPref.setDateTime('k', null), store), isFalse);
      expect(store.removes, 1);
    });
    test('clear', () async {
      expect(await _completesBeforeGate(ShaPref.clear(), store), isFalse);
      expect(store.clears, 1);
    });
  });

  test('set z null usuwa zapisaną wartość', () async {
    store.gate.complete();
    await ShaPref.setString('k', 'v');
    await ShaPref.set('k', null);
    expect(ShaPref.exists('k'), isFalse);
  });

  test('remove z własnymi metodami nie sięga do pamięci ustawień', () async {
    final Map shaPrefMap = {'k': 1};
    ShaPref.setCustomMethodsWithMap(shaPrefMap);

    await ShaPref.remove('k');

    expect(shaPrefMap, isEmpty);
    expect(store.removes, 0);
  });

  test('clear z własnymi metodami nie sięga do pamięci ustawień', () async {
    final Map shaPrefMap = {'k': 1};
    ShaPref.setCustomMethodsWithMap(shaPrefMap);

    await ShaPref.clear();

    expect(shaPrefMap, isEmpty);
    expect(store.clears, 0);
  });

  test('clear czeka na asynchroniczne własne czyszczenie', () async {
    ShaPref.setCustomMethodsWithMap({});
    final Completer<void> customGate = Completer<void>();
    bool cleared = false;
    ShaPref.customClear = () async {
      await customGate.future;
      cleared = true;
    };

    bool done = false;
    final Future<void> tracked = ShaPref.clear().then((_) => done = true);
    await pumpEventQueue();
    expect(done, isFalse);

    customGate.complete();
    await tracked;
    expect(cleared, isTrue);
  });

}

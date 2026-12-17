/// Kolejka operacji asynchronicznych: każda zaczyna się dopiero po końcu
/// poprzedniej. Porządkuje stan w pamięci między kolejnymi `await` (np.
/// `load` i `close` magazynu nie przeplatają się). Błąd jednej operacji
/// trafia do jej wołającego i nie blokuje następnych.
class SerialQueue{

  /// Koniec ostatniej operacji.
  Future<void> _last = Future.value();

  /// Wykonuje [action] po końcu wszystkich wcześniej dodanych.
  Future<T> run<T>(Future<T> Function() action){
    final Future<T> next = _last.then((_) => action());
    _last = next.then((_){}, onError: (_, _){});
    return next;
  }

}

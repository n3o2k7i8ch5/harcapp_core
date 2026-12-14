/// Pula, do której należy piosenka.
enum SongPool{
  /// Oficjalne piosenki śpiewnika (`o!_…`).
  official,
  /// Ukryte (`oc!_…`) — widoczne dopiero po odblokowaniu.
  hidden,
  /// Własne piosenki użytkownika, zapisane na jego urządzeniu.
  own;

  /// Pula po przedrostku id: `o!_` — oficjalna, `oc!_` — ukryta, reszta
  /// to piosenki własne.
  static SongPool ofId(String id) =>
      id.startsWith('oc!_')? hidden:
      id.startsWith('o!_')? official:
      own;
}

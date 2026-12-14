/// Pula, do której należy piosenka.
enum SongPool{
  /// Oficjalne piosenki śpiewnika (`o!_…`).
  official,
  /// Niejawne (`oc!_…`) — widoczne dopiero po odblokowaniu.
  conf,
  /// Własne piosenki użytkownika, zapisane na jego urządzeniu.
  own;

  /// Pula po przedrostku id: `o!_` — oficjalna, `oc!_` — niejawna, reszta
  /// to piosenki własne.
  static SongPool ofId(String id) =>
      id.startsWith('oc!_')? conf:
      id.startsWith('o!_')? official:
      own;
}

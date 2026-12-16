/// Pula, do której należy piosenka. Pula wynika z przedrostka id ([ofId]).
enum SongPool{
  /// Oficjalne piosenki śpiewnika (`o!_…`).
  official('o!_'),
  /// Ukryte (`oc!_…`) — widoczne dopiero po odblokowaniu.
  hidden('oc!_'),
  /// Własne piosenki użytkownika, zapisane na jego urządzeniu. Bez
  /// przedrostka.
  own('');

  const SongPool(this.idPrefix);

  /// Przedrostek id piosenek z tej puli.
  final String idPrefix;

  bool get isOwn => this == own;
  bool get isOfficial => this == official;
  bool get isHidden => this == hidden;

  /// Pula po przedrostku id: `o!_` — oficjalna, `oc!_` — ukryta, reszta
  /// to piosenki własne.
  static SongPool ofId(String id) =>
      id.startsWith(hidden.idPrefix)? hidden:
      id.startsWith(official.idPrefix)? official:
      own;

  /// [id] bez przedrostka tej puli (gdy go ma).
  String withoutIdPrefix(String id) =>
      id.startsWith(idPrefix)? id.substring(idPrefix.length): id;
}

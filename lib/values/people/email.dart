// Bez Fluttera: adresy porównuje też generator śpiewnika.

/// Adres w postaci, w jakiej jest kluczem `allRegisteredPeopleByEmailMap`
/// i w jakiej zapisujemy go w piosence (`ContributorRef.toApiJsonMap`).
String normalizedEmail(String email) => email.trim().toLowerCase();

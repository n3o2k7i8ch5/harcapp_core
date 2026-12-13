/// Kto dodał piosenkę do śpiewnika i na jakich zasadach.
class ContributorData{
  final String email;
  final DateTime contributionDate;
  final String acceptedRulesVersion;

  ContributorData({
    required this.email,
    required this.contributionDate,
    required this.acceptedRulesVersion,
  });

  Map toJsonMap() {
    return {
      'email': email,
      'contribution_date': contributionDate.toIso8601String(),
      'accepted_contribution_rules_version': acceptedRulesVersion,
    };
  }

  static ContributorData fromJsonMap(Map jsonMap) =>
    ContributorData(
      email: jsonMap['email'] as String,
      contributionDate: DateTime.parse(jsonMap['contribution_date'] as String),
      acceptedRulesVersion: jsonMap['accepted_contribution_rules_version'] as String,
    );

}

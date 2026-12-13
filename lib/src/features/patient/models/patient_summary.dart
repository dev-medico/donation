/// One row of a breakdown: how many patients fall under [name].
class PatientSummaryCount {
  const PatientSummaryCount({required this.name, required this.count});

  /// Empty for the "unknown" row.
  final String name;
  final int count;

  bool get isUnknown => name.isEmpty;

  factory PatientSummaryCount.fromJson(Map<String, dynamic> json) {
    return PatientSummaryCount(
      name: (json['name'] ?? '').toString(),
      count: _int(json['count']),
    );
  }
}

/// One month of a yearly summary.
class PatientSummaryMonth {
  const PatientSummaryMonth({
    required this.month,
    required this.patients,
    required this.units,
    required this.unlinkedDonations,
  });

  /// 1 to 12.
  final int month;
  final int patients;
  final int units;
  final int unlinkedDonations;

  factory PatientSummaryMonth.fromJson(Map<String, dynamic> json) {
    return PatientSummaryMonth(
      month: _int(json['month']),
      patients: _int(json['patients']),
      units: _int(json['units']),
      unlinkedDonations: _int(json['unlinkedDonations']),
    );
  }
}

/// The patients who received blood in one month or one year.
///
/// A patient belongs to a period when they received blood in it, so the
/// months of a year do not add up to the year, and a patient treated at two
/// hospitals is counted under both.
class PatientSummary {
  const PatientSummary({
    required this.year,
    required this.month,
    required this.patients,
    required this.linkedPatients,
    required this.namedOnlyPatients,
    required this.units,
    required this.unlinkedDonations,
    required this.genders,
    required this.bloodTypes,
    required this.ageBands,
    required this.diseases,
    required this.hospitals,
    required this.monthly,
    required this.years,
  });

  final int year;

  /// 1 to 12, or null for a yearly summary.
  final int? month;

  /// Patients who received blood in the period.
  final int patients;

  /// Of those, the ones with a patient record.
  final int linkedPatients;

  /// Of those, the ones known only by the name written on a donation.
  final int namedOnlyPatients;

  /// Donations received in the period: one donation is one unit.
  final int units;

  /// Donations of the period not yet linked to a patient record.
  final int unlinkedDonations;

  final List<PatientSummaryCount> genders;
  final List<PatientSummaryCount> bloodTypes;
  final List<PatientSummaryCount> ageBands;
  final List<PatientSummaryCount> diseases;
  final List<PatientSummaryCount> hospitals;

  /// Twelve rows for a yearly summary, null for a monthly one.
  final List<PatientSummaryMonth>? monthly;

  /// Years that have donations, newest first.
  final List<int> years;

  bool get isYearly => month == null;

  factory PatientSummary.fromJson(Map<String, dynamic> json) {
    final period = json['period'] is Map
        ? Map<String, dynamic>.from(json['period'] as Map)
        : const <String, dynamic>{};
    final monthly = json['monthly'];
    return PatientSummary(
      year: _int(period['year']),
      month: period['month'] == null ? null : _int(period['month']),
      patients: _int(json['patients']),
      linkedPatients: _int(json['linkedPatients']),
      namedOnlyPatients: _int(json['namedOnlyPatients']),
      units: _int(json['units']),
      unlinkedDonations: _int(json['unlinkedDonations']),
      genders: _counts(json['genders']),
      bloodTypes: _counts(json['bloodTypes']),
      ageBands: _counts(json['ageBands']),
      diseases: _counts(json['diseases']),
      hospitals: _counts(json['hospitals']),
      monthly: monthly is List
          ? monthly
              .whereType<Map>()
              .map((row) =>
                  PatientSummaryMonth.fromJson(Map<String, dynamic>.from(row)))
              .toList()
          : null,
      years: json['years'] is List
          ? (json['years'] as List).map(_int).where((y) => y > 0).toList()
          : const [],
    );
  }
}

List<PatientSummaryCount> _counts(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((row) => PatientSummaryCount.fromJson(Map<String, dynamic>.from(row)))
      .toList();
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

/// Who gave how much in a month or a year: the ledger's income laid out by
/// money donor. Built by the server (`donar-record/by-donor`).
class MoneyDonorSummary {
  const MoneyDonorSummary({
    required this.year,
    required this.month,
    required this.count,
    required this.amount,
    required this.donors,
    required this.unlinkedCount,
    required this.unlinkedAmount,
    required this.unlinkedNames,
    required this.monthly,
    required this.years,
  });

  final int year;

  /// 1 to 12, or null for a whole year.
  final int? month;

  /// Income records of the period, and what they add up to. Equal to the
  /// ledger's income for the period.
  final int count;
  final int amount;

  /// Largest giver first.
  final List<MoneyDonorSummaryRow> donors;

  /// Income records that belong to no money donor.
  final int unlinkedCount;
  final int unlinkedAmount;
  final List<MoneyDonorSummaryUnlinked> unlinkedNames;

  /// Twelve rows for a year; null for a month.
  final List<MoneyDonorSummaryMonth>? monthly;

  /// Years that have income records, newest first.
  final List<int> years;

  factory MoneyDonorSummary.fromJson(Map<String, dynamic> json) {
    final unlinked = json['unlinked'];
    final monthly = json['monthly'];
    return MoneyDonorSummary(
      year: _int(json['year']),
      month: json['month'] == null ? null : _int(json['month']),
      count: _int(json['count']),
      amount: _int(json['amount']),
      donors: [
        for (final row in _list(json['donors']))
          MoneyDonorSummaryRow.fromJson(row),
      ],
      unlinkedCount: unlinked is Map ? _int(unlinked['count']) : 0,
      unlinkedAmount: unlinked is Map ? _int(unlinked['amount']) : 0,
      unlinkedNames: [
        if (unlinked is Map)
          for (final row in _list(unlinked['names']))
            MoneyDonorSummaryUnlinked(
              name: (row['name'] ?? '').toString(),
              count: _int(row['count']),
              amount: _int(row['amount']),
            ),
      ],
      monthly: monthly is List
          ? [
              for (final row in _list(monthly))
                MoneyDonorSummaryMonth(
                  month: _int(row['month']),
                  donors: _int(row['donors']),
                  count: _int(row['count']),
                  amount: _int(row['amount']),
                ),
            ]
          : null,
      years: [
        for (final year in (json['years'] is List ? json['years'] as List : []))
          _int(year),
      ],
    );
  }
}

class MoneyDonorSummaryRow {
  const MoneyDonorSummaryRow({
    required this.moneyDonorId,
    required this.name,
    required this.isOrganization,
    required this.count,
    required this.amount,
    required this.lastDate,
    required this.months,
  });

  final int moneyDonorId;
  final String name;
  final bool isOrganization;
  final int count;
  final int amount;

  /// yyyy-MM-dd of the latest gift in the period.
  final String? lastDate;

  /// Amount given in each month, January first; null in a monthly summary.
  final List<int>? months;

  factory MoneyDonorSummaryRow.fromJson(Map<String, dynamic> json) {
    final months = json['months'];
    return MoneyDonorSummaryRow(
      moneyDonorId: _int(json['money_donor_id']),
      name: (json['name'] ?? '').toString(),
      isOrganization: json['is_organization'] == true,
      count: _int(json['count']),
      amount: _int(json['amount']),
      lastDate: json['last_date']?.toString(),
      months: months is List && months.length == 12
          ? [for (final value in months) _int(value)]
          : null,
    );
  }
}

class MoneyDonorSummaryUnlinked {
  const MoneyDonorSummaryUnlinked({
    required this.name,
    required this.count,
    required this.amount,
  });

  /// The name as written on the income record.
  final String name;
  final int count;
  final int amount;
}

class MoneyDonorSummaryMonth {
  const MoneyDonorSummaryMonth({
    required this.month,
    required this.donors,
    required this.count,
    required this.amount,
  });

  final int month;
  final int donors;
  final int count;
  final int amount;
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

List<Map<String, dynamic>> _list(dynamic value) => [
      if (value is List)
        for (final row in value)
          if (row is Map) Map<String, dynamic>.from(row),
    ];

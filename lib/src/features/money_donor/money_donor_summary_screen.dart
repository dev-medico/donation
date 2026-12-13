import 'package:donation/src/features/money_donor/models/money_donor_summary.dart';
import 'package:donation/src/features/money_donor/money_donor_detail_screen.dart';
import 'package:donation/src/features/services/donar_record_service.dart';
import 'package:donation/utils/Colors.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';

const _monthNames = <String>[
  'ဇန်နဝါရီ',
  'ဖေဖော်ဝါရီ',
  'မတ်',
  'ဧပြီ',
  'မေ',
  'ဇွန်',
  'ဇူလိုင်',
  'ဩဂုတ်',
  'စက်တင်ဘာ',
  'အောက်တိုဘာ',
  'နိုဝင်ဘာ',
  'ဒီဇင်ဘာ',
];

final _number = NumberFormat('#,###', 'en_US');

String _kyat(int amount) => '${_number.format(amount)} ကျပ်';

/// Who gave how much in a month (လချုပ်) or a year (နှစ်ချုပ်).
///
/// This is where the အလှူရှင်များ page and ရ/သုံး ငွေစာရင်း meet: the ledger's
/// income for the period, laid out by money donor. The total is the ledger's
/// income for the same period, and each donor opens their own page.
class MoneyDonorSummaryScreen extends ConsumerStatefulWidget {
  const MoneyDonorSummaryScreen({
    super.key,
    required this.yearly,
    this.initialYear,
    this.initialMonth,
    this.today,
  });

  final bool yearly;
  final int? initialYear;

  /// 1 to 12; only for the monthly summary.
  final int? initialMonth;

  /// Stands in for the current date in tests.
  final DateTime? today;

  @override
  ConsumerState<MoneyDonorSummaryScreen> createState() =>
      _MoneyDonorSummaryScreenState();
}

class _MoneyDonorSummaryScreenState
    extends ConsumerState<MoneyDonorSummaryScreen> {
  late bool _yearly;
  late int _year;
  late int _month;
  late List<int> _years;
  late Future<MoneyDonorSummary> _summary;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    final today = widget.today ?? DateTime.now();
    _yearly = widget.yearly;
    _year = widget.initialYear ?? today.year;
    _month = widget.initialMonth ?? today.month;
    _years = {today.year, _year}.toList()..sort((a, b) => b.compareTo(a));
    _summary = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<MoneyDonorSummary> _load() async {
    final summary = await ref.read(donarRecordServiceProvider).getDonorSummary(
          year: _year,
          month: _yearly ? null : _month,
        );
    if (mounted) {
      final today = widget.today ?? DateTime.now();
      final years = {...summary.years, today.year, _year}.toList()
        ..sort((a, b) => b.compareTo(a));
      setState(() => _years = years);
    }
    return summary;
  }

  void _show({bool? yearly, int? year, int? month}) {
    setState(() {
      _yearly = yearly ?? _yearly;
      _year = year ?? _year;
      _month = month ?? _month;
      _summary = _load();
    });
  }

  void _openDonor(int donorId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MoneyDonorDetailScreen(donorId: donorId),
      ),
    );
  }

  String get _periodLabel =>
      _yearly ? '$_year ခုနှစ်' : '$_year ခုနှစ် ${_monthNames[_month - 1]}လ';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [primaryColor, primaryDark],
            ),
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text(
          'အလှူရှင်အလိုက် ရငွေ',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          _buildPeriodBar(),
          Expanded(
            child: FutureBuilder<MoneyDonorSummary>(
              future: _summary,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return _buildError();
                }
                return _buildSummary(snapshot.data!);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                key: const ValueKey('donor-summary-mode'),
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  selectedBackgroundColor: primaryColor,
                  selectedForegroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text('လချုပ်')),
                  ButtonSegment(value: true, label: Text('နှစ်ချုပ်')),
                ],
                selected: {_yearly},
                onSelectionChanged: (picked) => _show(yearly: picked.single),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _PeriodDropdown<int>(
                      key: const ValueKey('donor-summary-year'),
                      label: 'ခုနှစ်',
                      value: _year,
                      items: {for (final year in _years) year: '$year'},
                      onChanged: (year) => _show(year: year),
                    ),
                  ),
                  if (!_yearly) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PeriodDropdown<int>(
                        key: const ValueKey('donor-summary-month'),
                        label: 'လ',
                        value: _month,
                        items: {
                          for (var month = 1; month <= 12; month += 1)
                            month: _monthNames[month - 1],
                        },
                        onChanged: (month) => _show(month: month),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 40, color: Colors.grey[500]),
            const SizedBox(height: 12),
            const Text(
              'စာရင်းချုပ် ရယူ၍ မရပါ။ အင်တာနက်ကို စစ်ဆေးပြီး ထပ်ကြိုးစားပါ။',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const ValueKey('donor-summary-retry'),
              style: FilledButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () => _show(),
              icon: const Icon(Icons.refresh),
              label: const Text('ထပ်ကြိုးစားမည်'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(MoneyDonorSummary summary) {
    final wanted = _search.text.replaceAll(RegExp(r'\s+'), '');
    final donors = wanted.isEmpty
        ? summary.donors
        : summary.donors
            .where((donor) =>
                donor.name.replaceAll(RegExp(r'\s+'), '').contains(wanted))
            .toList();

    final sections = <Widget>[
      Text(
        _periodLabel,
        key: const ValueKey('donor-summary-period'),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 10),
      _TotalTile(
        key: const ValueKey('donor-summary-amount'),
        icon: Icons.volunteer_activism_outlined,
        label: 'ရငွေ စုစုပေါင်း (ရ/သုံး ငွေစာရင်းအတိုင်း)',
        value: _kyat(summary.amount),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _TotalTile(
              key: const ValueKey('donor-summary-donors'),
              icon: Icons.groups_outlined,
              label: 'အလှူရှင်',
              value: '${_number.format(summary.donors.length)} ဦး',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _TotalTile(
              key: const ValueKey('donor-summary-count'),
              icon: Icons.receipt_long_outlined,
              label: 'အလှူ အကြိမ်',
              value: '${_number.format(summary.count)} ကြိမ်',
            ),
          ),
        ],
      ),
    ];

    if (summary.count == 0) {
      sections.addAll([
        const SizedBox(height: 28),
        Center(
          child: Text(
            'ဤကာလအတွက် ရငွေမှတ်တမ်း မရှိသေးပါ။',
            style: TextStyle(color: Colors.grey[700]),
          ),
        ),
      ]);
    } else {
      if (summary.unlinkedCount > 0) {
        sections.addAll([
          const SizedBox(height: 10),
          _UnlinkedNotice(summary: summary),
        ]);
      }
      if (summary.monthly != null) {
        sections.addAll([
          const SizedBox(height: 12),
          _MonthlyTable(
            rows: summary.monthly!,
            onOpenMonth: (month) => _show(yearly: false, month: month),
          ),
        ]);
      }
      sections.addAll([
        const SizedBox(height: 12),
        _Card(
          key: const ValueKey('donor-summary-list'),
          title: 'အလှူရှင်အလိုက် (အများဆုံးမှ စ၍)',
          footnote: summary.monthly != null
              ? 'အကွက် ၁၂ ကွက်သည် ဇန်နဝါရီမှ ဒီဇင်ဘာအထိ ဖြစ်သည်။ '
                  'အရောင်ပါသောလတွင် လှူဒါန်းထားသည်။ အမည်ကို နှိပ်လျှင် '
                  'အလှူရှင်၏ စာမျက်နှာ ပွင့်မည်။'
              : 'အမည်ကို နှိပ်လျှင် အလှူရှင်၏ စာမျက်နှာ ပွင့်မည်။',
          children: [
            if (summary.donors.length > 8)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: TextField(
                  key: const ValueKey('donor-summary-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'အလှူရှင်အမည်ဖြင့် ရှာရန်',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            if (donors.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Text(
                  'ဤအမည်ဖြင့် အလှူရှင် မတွေ့ပါ။',
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ),
            for (final donor in donors)
              _DonorRow(
                donor: donor,
                rank: summary.donors.indexOf(donor) + 1,
                onOpen: () => _openDonor(donor.moneyDonorId),
              ),
          ],
        ),
      ]);
    }

    return ListView(
      key: const ValueKey('donor-summary-content'),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 32),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: sections,
            ),
          ),
        ),
      ],
    );
  }
}

class _PeriodDropdown<T> extends StatelessWidget {
  const _PeriodDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: items.containsKey(value) ? value : null,
          isExpanded: true,
          isDense: false,
          items: [
            for (final entry in items.entries)
              DropdownMenuItem<T>(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (picked) {
            if (picked != null && picked != value) onChanged(picked);
          },
        ),
      ),
    );
  }
}

class _TotalTile extends StatelessWidget {
  const _TotalTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: primaryColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey[700]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Income that belongs to no money donor: still part of the total, and listed
/// under the name written in the ledger so it can be found and linked.
class _UnlinkedNotice extends StatelessWidget {
  const _UnlinkedNotice({required this.summary});

  final MoneyDonorSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('donor-summary-unlinked'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.link_off, size: 17, color: Color(0xFF92400E)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'အလှူရှင်စာရင်းနှင့် မချိတ်ရသေးသော ရငွေ '
                  '${_number.format(summary.unlinkedCount)} ကြိမ်၊ '
                  '${_kyat(summary.unlinkedAmount)} ပါဝင်သည်။',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          for (final row in summary.unlinkedNames.take(6))
            Padding(
              padding: const EdgeInsets.only(left: 25, top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.name.isEmpty ? 'အမည်မရေးထား' : row.name,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    _kyat(row.amount),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          if (summary.unlinkedNames.length > 6)
            Padding(
              padding: const EdgeInsets.only(left: 25, top: 4),
              child: Text(
                'နှင့် အခြား ${summary.unlinkedNames.length - 6} မျိုး',
                style: TextStyle(fontSize: 12.5, color: Colors.grey[700]),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthlyTable extends StatelessWidget {
  const _MonthlyTable({required this.rows, required this.onOpenMonth});

  final List<MoneyDonorSummaryMonth> rows;
  final ValueChanged<int> onOpenMonth;

  @override
  Widget build(BuildContext context) {
    const header = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
    return _Card(
      key: const ValueKey('donor-summary-months'),
      title: 'လအလိုက်',
      footnote: 'လကို နှိပ်လျှင် ထိုလ၏ အလှူရှင်များကို ပြမည်။',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: Row(
            children: const [
              Expanded(flex: 5, child: Text('လ', style: header)),
              Expanded(
                flex: 3,
                child: Text('အလှူရှင်',
                    style: header, textAlign: TextAlign.right),
              ),
              Expanded(
                flex: 6,
                child:
                    Text('ရငွေ', style: header, textAlign: TextAlign.right),
              ),
              SizedBox(width: 20),
            ],
          ),
        ),
        for (final row in rows)
          InkWell(
            key: ValueKey('donor-summary-month-${row.month}'),
            onTap: row.count == 0 ? null : () => onOpenMonth(row.month),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        _monthNames[(row.month - 1).clamp(0, 11)],
                        style: TextStyle(
                          fontSize: 13.5,
                          color: row.count == 0 ? Colors.grey[500] : null,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        row.count == 0 ? '-' : _number.format(row.donors),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: Text(
                        row.count == 0 ? '-' : _number.format(row.amount),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 20,
                      child: row.count == 0
                          ? null
                          : Icon(Icons.chevron_right,
                              size: 18, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DonorRow extends StatelessWidget {
  const _DonorRow({
    required this.donor,
    required this.rank,
    required this.onOpen,
  });

  final MoneyDonorSummaryRow donor;
  final int rank;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('donor-summary-row-${donor.moneyDonorId}'),
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '$rank',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      donor.name.isEmpty ? '-' : donor.name,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Color(0xFF1D4ED8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        '${_number.format(donor.count)} ကြိမ်',
                        if (donor.isOrganization) 'အဖွဲ့အစည်း',
                      ].join(' · '),
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    if (donor.months != null) ...[
                      const SizedBox(height: 6),
                      _MonthStrip(months: donor.months!),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _number.format(donor.amount),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: Colors.grey[500]),
            ],
          ),
        ),
      ),
    );
  }
}

/// Twelve cells, January to December: filled where the donor gave that month.
class _MonthStrip extends StatelessWidget {
  const _MonthStrip({required this.months});

  final List<int> months;

  @override
  Widget build(BuildContext context) {
    final given = months.where((amount) => amount > 0).length;
    return Semantics(
      label: '၁၂ လအနက် $given လ လှူဒါန်းထားသည်',
      // Twelve equal cells that narrow with the row, so the strip never
      // pushes the amount off a small phone.
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 192),
        child: Row(
          children: [
            for (var index = 0; index < months.length; index += 1)
              Expanded(
                child: Tooltip(
                  message: months[index] > 0
                      ? '${_monthNames[index]}: ${_kyat(months[index])}'
                      : '${_monthNames[index]}: မလှူ',
                  child: Container(
                    height: 9,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      color: months[index] > 0
                          ? primaryColor
                          : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.title,
    required this.children,
    this.footnote,
  });

  final String title;
  final List<Widget> children;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          ...children,
          if (footnote != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: Text(
                footnote!,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  color: Colors.grey[600],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

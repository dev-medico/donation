import 'package:donation/src/features/patient/models/patient_summary.dart';
import 'package:donation/src/features/patient/providers/patient_provider.dart';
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

const _unknownLabel = 'မသိ';

final _number = NumberFormat('#,###', 'en_US');

/// Monthly (လချုပ်) or yearly (နှစ်ချုပ်) summary of the patients who received
/// blood: how many, how much, and who they were.
class PatientSummaryScreen extends ConsumerStatefulWidget {
  const PatientSummaryScreen({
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
  ConsumerState<PatientSummaryScreen> createState() =>
      _PatientSummaryScreenState();
}

class _PatientSummaryScreenState extends ConsumerState<PatientSummaryScreen> {
  late int _year;
  late int _month;
  late List<int> _years;
  late Future<PatientSummary> _summary;

  @override
  void initState() {
    super.initState();
    final today = widget.today ?? DateTime.now();
    _year = widget.initialYear ?? today.year;
    _month = widget.initialMonth ?? today.month;
    _years = {today.year, _year}.toList()..sort((a, b) => b.compareTo(a));
    _summary = _load();
  }

  Future<PatientSummary> _load() async {
    final summary = await ref.read(patientServiceProvider).getPatientSummary(
          year: _year,
          month: widget.yearly ? null : _month,
        );
    if (mounted) {
      final today = widget.today ?? DateTime.now();
      final years = {...summary.years, today.year, _year}.toList()
        ..sort((a, b) => b.compareTo(a));
      setState(() => _years = years);
    }
    return summary;
  }

  void _show({int? year, int? month}) {
    setState(() {
      _year = year ?? _year;
      _month = month ?? _month;
      _summary = _load();
    });
  }

  void _openMonth(int month) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PatientSummaryScreen(
          yearly: false,
          initialYear: _year,
          initialMonth: month,
          today: widget.today,
        ),
      ),
    );
  }

  String get _periodLabel => widget.yearly
      ? '$_year ခုနှစ်'
      : '$_year ခုနှစ် ${_monthNames[_month - 1]}လ';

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
        title: Text(
          widget.yearly ? 'လူနာမှတ်တမ်း နှစ်ချုပ်' : 'လူနာမှတ်တမ်း လချုပ်',
          style: const TextStyle(fontSize: 16, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          _buildPeriodBar(),
          Expanded(
            child: FutureBuilder<PatientSummary>(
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
          child: Row(
            children: [
              Expanded(
                child: _PeriodDropdown<int>(
                  key: const ValueKey('patient-summary-year'),
                  label: 'ခုနှစ်',
                  value: _year,
                  items: {
                    for (final year in _years) year: '$year',
                  },
                  onChanged: (year) => _show(year: year),
                ),
              ),
              if (!widget.yearly) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _PeriodDropdown<int>(
                    key: const ValueKey('patient-summary-month'),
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
              key: const ValueKey('patient-summary-retry'),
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

  Widget _buildSummary(PatientSummary summary) {
    final sections = <Widget>[
      Text(
        _periodLabel,
        key: const ValueKey('patient-summary-period'),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: _TotalTile(
              key: const ValueKey('patient-summary-patients'),
              icon: Icons.personal_injury_outlined,
              label: 'သွေးရရှိသည့် လူနာ',
              value: '${_number.format(summary.patients)} ယောက်',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _TotalTile(
              key: const ValueKey('patient-summary-units'),
              icon: Icons.bloodtype_outlined,
              label: 'ရရှိသည့် သွေးလှူဒါန်းမှု',
              value: '${_number.format(summary.units)} ကြိမ်',
            ),
          ),
        ],
      ),
    ];

    if (summary.units == 0) {
      sections.addAll([
        const SizedBox(height: 28),
        Center(
          child: Text(
            'ဤကာလအတွက် သွေးလှူမှတ်တမ်း မရှိသေးပါ။',
            style: TextStyle(color: Colors.grey[700]),
          ),
        ),
      ]);
    } else {
      if (summary.unlinkedDonations > 0) {
        sections.addAll([
          const SizedBox(height: 10),
          _UnlinkedNotice(summary: summary),
        ]);
      }
      if (summary.monthly != null) {
        sections.addAll([
          const SizedBox(height: 12),
          _MonthlyTable(rows: summary.monthly!, onOpenMonth: _openMonth),
        ]);
      }
      sections.addAll([
        const SizedBox(height: 12),
        _BreakdownCard(
          id: 'gender',
          title: 'ကျား/မ အလိုက်',
          rows: summary.genders,
          total: summary.patients,
          labelOf: _genderLabel,
        ),
        const SizedBox(height: 12),
        _BreakdownCard(
          id: 'blood',
          title: 'သွေးအုပ်စု အလိုက်',
          rows: summary.bloodTypes,
          total: summary.patients,
          labelOf: (row) => row.isUnknown ? _unknownLabel : row.name,
        ),
        const SizedBox(height: 12),
        _BreakdownCard(
          id: 'age',
          title: 'အသက်အုပ်စု အလိုက်',
          rows: summary.ageBands,
          total: summary.patients,
          labelOf: _ageBandLabel,
          hideEmptyUnknown: true,
        ),
        const SizedBox(height: 12),
        _BreakdownCard(
          id: 'disease',
          title: 'ရောဂါ အလိုက်',
          rows: summary.diseases,
          total: summary.patients,
          labelOf: (row) => row.isUnknown ? 'မဖော်ပြထား' : row.name,
          footnote: 'ရောဂါတစ်မျိုးထက်ပိုသော လူနာကို ရောဂါတိုင်းတွင် ရေတွက်ထားသည်။',
        ),
        const SizedBox(height: 12),
        _BreakdownCard(
          id: 'hospital',
          title: 'ဆေးရုံ/ဆေးခန်း အလိုက်',
          rows: summary.hospitals,
          total: summary.patients,
          labelOf: (row) => row.isUnknown ? 'မဖော်ပြထား' : row.name,
          footnote:
              'ဆေးရုံတစ်ခုထက်ပို၍ သွေးရသော လူနာကို ဆေးရုံတိုင်းတွင် ရေတွက်ထားသည်။',
        ),
      ]);
    }

    return ListView(
      key: const ValueKey('patient-summary-content'),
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

String _genderLabel(PatientSummaryCount row) {
  switch (row.name) {
    case 'male':
      return 'ကျား';
    case 'female':
      return 'မ';
    default:
      return _unknownLabel;
  }
}

String _ageBandLabel(PatientSummaryCount row) {
  switch (row.name) {
    case 'under_1':
      return '1 နှစ်အောက်';
    case '1_14':
      return '1 – 14 နှစ်';
    case '15_29':
      return '15 – 29 နှစ်';
    case '30_44':
      return '30 – 44 နှစ်';
    case '45_59':
      return '45 – 59 နှစ်';
    case '60_plus':
      return '60 နှစ်နှင့်အထက်';
    default:
      return _unknownLabel;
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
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

/// Says how much of the period is still counted by written name only, so
/// nobody reads an unfinished year as a finished one.
class _UnlinkedNotice extends StatelessWidget {
  const _UnlinkedNotice({required this.summary});

  final PatientSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('patient-summary-unlinked'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.link_off, size: 18, color: Color(0xFF854D0E)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'လူနာစာရင်းနှင့် မချိတ်ရသေး '
                  '${_number.format(summary.unlinkedDonations)} ကြိမ်',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF854D0E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ထိုသွေးလှူမှုများ၏ လူနာကို မှတ်တမ်းတွင် ရေးထားသည့် အမည်ဖြင့် '
                  'ရေတွက်ထားသည်'
                  '${summary.namedOnlyPatients > 0 ? ' (${_number.format(summary.namedOnlyPatients)} ယောက်)' : ''}။ '
                  'ကျား/မ၊ သွေးအုပ်စု၊ အသက် မသိသေးသူများကို “$_unknownLabel” တွင် '
                  'ပြထားသည်။',
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: Color(0xFF713F12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyTable extends StatelessWidget {
  const _MonthlyTable({required this.rows, required this.onOpenMonth});

  final List<PatientSummaryMonth> rows;
  final ValueChanged<int> onOpenMonth;

  @override
  Widget build(BuildContext context) {
    const header = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700);
    return _Card(
      key: const ValueKey('patient-summary-monthly'),
      title: 'လအလိုက်',
      footnote: 'လစဉ် သွေးရသော လူနာကို လတိုင်းတွင် ရေတွက်သဖြင့် လအလိုက် '
          'ပေါင်းလဒ်သည် နှစ်ချုပ်ထက် များနိုင်သည်။',
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: Row(
            children: const [
              Expanded(flex: 5, child: Text('လ', style: header)),
              Expanded(
                flex: 3,
                child: Text('လူနာ', textAlign: TextAlign.end, style: header),
              ),
              Expanded(
                flex: 4,
                child: Text('သွေးလှူမှု',
                    textAlign: TextAlign.end, style: header),
              ),
              SizedBox(width: 22),
            ],
          ),
        ),
        for (final row in rows)
          InkWell(
            key: ValueKey('patient-summary-month-${row.month}'),
            onTap: row.units == 0 ? null : () => onOpenMonth(row.month),
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF1F1F3))),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      row.month >= 1 && row.month <= 12
                          ? _monthNames[row.month - 1]
                          : '${row.month}',
                      style: TextStyle(
                        color: row.units == 0 ? Colors.grey[500] : null,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      row.units == 0 ? '—' : _number.format(row.patients),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: row.units == 0 ? Colors.grey[400] : null,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      row.units == 0 ? '—' : _number.format(row.units),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        color: row.units == 0 ? Colors.grey[400] : null,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 22,
                    child: row.units == 0
                        ? null
                        : Icon(Icons.chevron_right,
                            size: 18, color: Colors.grey[400]),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// One breakdown of the patients, largest group first, each with its share of
/// all patients of the period.
class _BreakdownCard extends StatefulWidget {
  const _BreakdownCard({
    required this.id,
    required this.title,
    required this.rows,
    required this.total,
    required this.labelOf,
    this.footnote,
    this.hideEmptyUnknown = false,
  });

  final String id;
  final String title;
  final List<PatientSummaryCount> rows;
  final int total;
  final String Function(PatientSummaryCount row) labelOf;
  final String? footnote;

  /// Drop an "unknown" row that counts nobody.
  final bool hideEmptyUnknown;

  @override
  State<_BreakdownCard> createState() => _BreakdownCardState();
}

class _BreakdownCardState extends State<_BreakdownCard> {
  static const _collapsedRows = 8;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows
        .where((row) =>
            !(widget.hideEmptyUnknown && row.isUnknown && row.count == 0))
        .toList();
    final canCollapse = rows.length > _collapsedRows + 1;
    final shown =
        canCollapse && !_expanded ? rows.take(_collapsedRows).toList() : rows;

    return _Card(
      key: ValueKey('patient-summary-${widget.id}'),
      title: widget.title,
      footnote: widget.footnote,
      children: [
        for (final row in shown)
          _BreakdownRow(
            key: ValueKey('patient-summary-${widget.id}-${row.name}'),
            label: widget.labelOf(row),
            count: row.count,
            total: widget.total,
            muted: row.isUnknown,
          ),
        if (canCollapse)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: ValueKey('patient-summary-${widget.id}-more'),
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded
                    ? 'အနည်းငယ်သာ ပြရန်'
                    : 'ကျန် ${rows.length - _collapsedRows} ခု ပြရန်',
                style: TextStyle(color: primaryColor),
              ),
            ),
          ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    super.key,
    required this.label,
    required this.count,
    required this.total,
    required this.muted,
  });

  final String label;
  final int count;
  final int total;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final share = total <= 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
    final percent = (share * 100).round();
    // A handful of patients is not nobody.
    final percentLabel = count > 0 && percent == 0 ? '<1%' : '$percent%';
    final barColor = muted ? const Color(0xFF9CA3AF) : primaryColor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: muted ? Colors.grey[700] : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_number.format(count)} ယောက်',
                style:
                    const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  percentLabel,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F1F3),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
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

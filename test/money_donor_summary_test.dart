import 'package:donation/src/features/money_donor/models/money_donor_summary.dart';
import 'package:donation/src/features/money_donor/money_donor_summary_screen.dart';
import 'package:donation/src/features/services/donar_record_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Map<String, dynamic> _summaryJson({required int year, int? month}) {
  final yearly = month == null;
  return {
    'year': year,
    'month': month,
    'count': yearly ? 31 : 4,
    'amount': yearly ? 1265000 : 185000,
    'donorCount': 10,
    'donors': [
      {
        'money_donor_id': 2,
        'name': 'ရွှေမြို့တော် ကုမ္ပဏီ',
        'is_organization': true,
        'count': yearly ? 3 : 1,
        'amount': yearly ? 600000 : 100000,
        'last_date': '$year-11-20',
        'months': yearly ? [0, 0, 200000, 0, 0, 0, 200000, 0, 0, 0, 200000, 0] : null,
      },
      for (var i = 1; i <= 9; i += 1)
        {
          'money_donor_id': 10 + i,
          'name': 'အလှူရှင် $i',
          'is_organization': false,
          'count': yearly ? 3 : 1,
          'amount': yearly ? 70000 - i * 1000 : 9000,
          'last_date': '$year-12-0$i',
          'months': yearly ? [for (var m = 0; m < 12; m += 1) m < 3 ? 20000 : 0] : null,
        },
    ],
    'unlinked': {
      'count': 1,
      'amount': 5000,
      'names': [
        {'name': 'အမည်မဖော်လိုသူ', 'count': 1, 'amount': 5000},
      ],
    },
    'monthly': yearly
        ? [
            for (var m = 1; m <= 12; m += 1)
              {
                'month': m,
                'donors': m <= 11 ? 9 : 0,
                'count': m <= 11 ? 10 : 0,
                'amount': m <= 11 ? 115000 : 0,
              },
          ]
        : null,
    'years': [2026, 2025, 2024],
  };
}

class _FakeDonarRecordService extends DonarRecordService {
  final requests = <({int year, int? month})>[];
  int failures = 0;

  @override
  Future<MoneyDonorSummary> getDonorSummary({
    required int year,
    int? month,
  }) async {
    requests.add((year: year, month: month));
    if (failures > 0) {
      failures -= 1;
      throw Exception('offline');
    }
    return MoneyDonorSummary.fromJson(_summaryJson(year: year, month: month));
  }
}

Future<_FakeDonarRecordService> _pump(
  WidgetTester tester, {
  required bool yearly,
  Size size = const Size(390, 844),
  _FakeDonarRecordService? service,
}) async {
  final fake = service ?? _FakeDonarRecordService();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [donarRecordServiceProvider.overrideWithValue(fake)],
      child: MaterialApp(
        home: MoneyDonorSummaryScreen(
          yearly: yearly,
          today: DateTime(2026, 12, 13),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  test('the summary is read from the server reply', () {
    final summary = MoneyDonorSummary.fromJson(_summaryJson(year: 2026));

    expect(summary.amount, 1265000);
    expect(summary.donors.first.name, 'ရွှေမြို့တော် ကုမ္ပဏီ');
    expect(summary.donors.first.isOrganization, isTrue);
    expect(summary.donors.first.months, hasLength(12));
    expect(summary.unlinkedAmount, 5000);
    expect(summary.unlinkedNames.single.name, 'အမည်မဖော်လိုသူ');
    expect(summary.monthly, hasLength(12));
    expect(summary.years, [2026, 2025, 2024]);
  });

  test('a reply with pieces missing still reads', () {
    final summary = MoneyDonorSummary.fromJson({'year': '2026', 'amount': '10'});

    expect(summary.year, 2026);
    expect(summary.amount, 10);
    expect(summary.donors, isEmpty);
    expect(summary.unlinkedCount, 0);
    expect(summary.monthly, isNull);
  });

  testWidgets('the year shows the ledger total, each donor and their months',
      (tester) async {
    final service = await _pump(tester, yearly: true);

    expect(service.requests.single, (year: 2026, month: null));
    expect(find.text('2026 ခုနှစ်'), findsOneWidget);
    expect(find.text('1,265,000 ကျပ်'), findsOneWidget);
    expect(find.text('10 ဦး'), findsOneWidget);
    expect(find.text('31 ကြိမ်'), findsOneWidget);
    expect(find.byKey(const ValueKey('donor-summary-unlinked')), findsOneWidget);
    expect(find.textContaining('မချိတ်ရသေးသော ရငွေ 1 ကြိမ်'), findsOneWidget);
    expect(find.byKey(const ValueKey('donor-summary-months')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('donor-summary-row-2')),
      300,
      // The list's own scrollable; the search box holds another.
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('donor-summary-content')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('ရွှေမြို့တော် ကုမ္ပဏီ'), findsOneWidget);
    expect(find.text('3 ကြိမ် · အဖွဲ့အစည်း'), findsOneWidget);
    expect(find.text('600,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a month of the year opens that month', (tester) async {
    final service = await _pump(tester, yearly: true);

    await tester.ensureVisible(find.byKey(const ValueKey('donor-summary-month-3')));
    await tester.tap(find.byKey(const ValueKey('donor-summary-month-3')));
    await tester.pumpAndSettle();

    expect(service.requests.last, (year: 2026, month: 3));
    expect(find.text('2026 ခုနှစ် မတ်လ'), findsOneWidget);
    expect(find.text('185,000 ကျပ်'), findsOneWidget);
    expect(find.byKey(const ValueKey('donor-summary-months')), findsNothing);
  });

  testWidgets('the month view starts on the current month and can switch',
      (tester) async {
    final service = await _pump(tester, yearly: false);

    expect(service.requests.single, (year: 2026, month: 12));
    expect(find.text('2026 ခုနှစ် ဒီဇင်ဘာလ'), findsOneWidget);

    await tester.tap(find.text('နှစ်ချုပ်'));
    await tester.pumpAndSettle();

    expect(service.requests.last, (year: 2026, month: null));
    expect(find.text('2026 ခုနှစ်'), findsOneWidget);
  });

  testWidgets('donors are found by name', (tester) async {
    await _pump(tester, yearly: true, size: const Size(390, 2400));

    await tester.enterText(
        find.byKey(const ValueKey('donor-summary-search')), 'အလှူရှင် 7');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('donor-summary-row-17')), findsOneWidget);
    expect(find.byKey(const ValueKey('donor-summary-row-2')), findsNothing);
    expect(find.byKey(const ValueKey('donor-summary-row-11')), findsNothing);
  });

  testWidgets('a failed load says so and can be tried again', (tester) async {
    final service = _FakeDonarRecordService()..failures = 1;
    await _pump(tester, yearly: true, service: service);

    expect(find.byKey(const ValueKey('donor-summary-retry')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('donor-summary-retry')));
    await tester.pumpAndSettle();

    expect(find.text('1,265,000 ကျပ်'), findsOneWidget);
  });

  for (final width in [320.0, 390.0, 1440.0]) {
    testWidgets('nothing overflows at $width wide', (tester) async {
      await _pump(tester, yearly: true, size: Size(width, 3200));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('လချုပ်'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

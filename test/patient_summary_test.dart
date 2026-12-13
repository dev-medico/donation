import 'package:donation/src/features/patient/models/patient.dart';
import 'package:donation/src/features/patient/models/patient_summary.dart';
import 'package:donation/src/features/patient/patient_list_screen.dart';
import 'package:donation/src/features/patient/patient_summary_screen.dart';
import 'package:donation/src/features/patient/providers/patient_provider.dart';
import 'package:donation/src/features/services/patient_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Map<String, dynamic> _summaryJson({
  required int year,
  int? month,
  int patients = 40,
  int units = 62,
  int unlinked = 5,
  int namedOnly = 4,
}) {
  return {
    'period': {'year': year, 'month': month, 'isYearly': month == null},
    'patients': patients,
    'linkedPatients': patients - namedOnly,
    'namedOnlyPatients': namedOnly,
    'units': units,
    'unlinkedDonations': unlinked,
    'genders': [
      {'name': 'male', 'count': 20},
      {'name': 'female', 'count': 16},
      {'name': '', 'count': 4},
    ],
    'bloodTypes': [
      {'name': 'B (Rh +)', 'count': 15},
      {'name': 'O (Rh +)', 'count': 12},
      {'name': '', 'count': 13},
    ],
    'ageBands': [
      {'name': 'under_1', 'count': 1},
      {'name': '1_14', 'count': 6},
      {'name': '15_29', 'count': 5},
      {'name': '30_44', 'count': 9},
      {'name': '45_59', 'count': 10},
      {'name': '60_plus', 'count': 9},
      {'name': '', 'count': 0},
    ],
    'diseases': [
      for (var i = 1; i <= 12; i += 1) {'name': 'ရောဂါ $i', 'count': 13 - i},
      {'name': '', 'count': 2},
    ],
    'hospitals': [
      {'name': 'မော်လမြိုင်ပြည်သူ့ဆေးရုံကြီး', 'count': 30},
      {'name': 'ငွေမိုးဆေးရုံ', 'count': 12},
    ],
    'monthly': month != null
        ? null
        : [
            for (var m = 1; m <= 12; m += 1)
              {
                'month': m,
                'patients': m <= 3 ? m * 4 : 0,
                'units': m <= 3 ? m * 6 : 0,
                'unlinkedDonations': m == 2 ? 5 : 0,
              },
          ],
    'years': [2026, 2025, 2024],
  };
}

class _FakePatientService extends PatientService {
  final requests = <({int year, int? month})>[];
  int failures = 0;

  @override
  Future<PatientSummary> getPatientSummary({
    required int year,
    int? month,
  }) async {
    requests.add((year: year, month: month));
    if (failures > 0) {
      failures -= 1;
      throw Exception('offline');
    }
    return PatientSummary.fromJson(_summaryJson(year: year, month: month));
  }

  @override
  Future<Map<String, dynamic>> getPatients({
    int page = 0,
    int limit = 20,
    String q = '',
    String? gender,
  }) async {
    return {
      'patients': <Patient>[Patient(id: 1, name: 'ဦးသန်းစိုး')],
      'total': 1,
      'hasMore': false,
      'page': page,
      'limit': limit,
    };
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakePatientService service,
  Widget home, {
  Size size = const Size(390, 844),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [patientServiceProvider.overrideWithValue(service)],
      child: MaterialApp(home: home),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final today = DateTime(2026, 12, 13);

  test('the summary reads every figure the server sends', () {
    final summary = PatientSummary.fromJson(_summaryJson(year: 2026));

    expect(summary.year, 2026);
    expect(summary.month, isNull);
    expect(summary.isYearly, isTrue);
    expect(summary.patients, 40);
    expect(summary.linkedPatients, 36);
    expect(summary.namedOnlyPatients, 4);
    expect(summary.units, 62);
    expect(summary.unlinkedDonations, 5);
    expect(summary.genders.map((row) => row.name), ['male', 'female', '']);
    expect(summary.genders.last.isUnknown, isTrue);
    expect(summary.ageBands, hasLength(7));
    expect(summary.monthly, hasLength(12));
    expect(summary.monthly![1].unlinkedDonations, 5);
    expect(summary.years, [2026, 2025, 2024]);
  });

  test('a monthly summary has no month table and tolerates text numbers', () {
    final json = _summaryJson(year: 2026, month: 12)
      ..['patients'] = '7'
      ..['units'] = '9';
    final summary = PatientSummary.fromJson(json);

    expect(summary.month, 12);
    expect(summary.isYearly, isFalse);
    expect(summary.monthly, isNull);
    expect(summary.patients, 7);
    expect(summary.units, 9);
  });

  testWidgets('yearly summary shows totals, the unknown rows and every month',
      (tester) async {
    final service = _FakePatientService();
    await _pump(
      tester,
      service,
      PatientSummaryScreen(yearly: true, today: today),
    );

    expect(service.requests.single, (year: 2026, month: null));
    expect(find.text('လူနာမှတ်တမ်း နှစ်ချုပ်'), findsOneWidget);
    expect(find.text('2026 ခုနှစ်'), findsOneWidget);
    expect(find.text('40 ယောက်'), findsOneWidget);
    expect(find.text('62 ကြိမ်'), findsOneWidget);
    expect(find.byKey(const ValueKey('patient-summary-month')), findsNothing);

    // What is still counted by written name only is said up front.
    expect(find.text('လူနာစာရင်းနှင့် မချိတ်ရသေး 5 ကြိမ်'), findsOneWidget);
    expect(find.textContaining('(4 ယောက်)'), findsOneWidget);

    final list = find.byKey(const ValueKey('patient-summary-content'));
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('patient-summary-gender')),
      list,
      const Offset(0, -200),
    );
    for (var month = 1; month <= 12; month += 1) {
      expect(
        find.byKey(ValueKey('patient-summary-month-$month'),
            skipOffstage: false),
        findsOneWidget,
      );
    }

    final gender = find.byKey(const ValueKey('patient-summary-gender'));
    expect(find.descendant(of: gender, matching: find.text('ကျား')),
        findsOneWidget);
    expect(
        find.descendant(of: gender, matching: find.text('မ')), findsOneWidget);
    expect(find.descendant(of: gender, matching: find.text('မသိ')),
        findsOneWidget);
    expect(find.descendant(of: gender, matching: find.text('20 ယောက်')),
        findsOneWidget);
    expect(find.descendant(of: gender, matching: find.text('50%')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('age bands are worded, and an empty unknown band is left out',
      (tester) async {
    final service = _FakePatientService();
    await _pump(
      tester,
      service,
      PatientSummaryScreen(yearly: false, today: today),
    );

    final list = find.byKey(const ValueKey('patient-summary-content'));
    final age = find.byKey(const ValueKey('patient-summary-age'));
    await tester.dragUntilVisible(age, list, const Offset(0, -200));
    await tester.ensureVisible(age);
    await tester.pumpAndSettle();

    for (final label in [
      '1 နှစ်အောက်',
      '1 – 14 နှစ်',
      '15 – 29 နှစ်',
      '30 – 44 နှစ်',
      '45 – 59 နှစ်',
      '60 နှစ်နှင့်အထက်',
    ]) {
      expect(find.descendant(of: age, matching: find.text(label)),
          findsOneWidget,
          reason: label);
    }
    expect(
        find.descendant(of: age, matching: find.text('မသိ')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long disease list opens in full on request', (tester) async {
    final service = _FakePatientService();
    await _pump(
      tester,
      service,
      PatientSummaryScreen(yearly: false, today: today),
    );

    final list = find.byKey(const ValueKey('patient-summary-content'));
    final more = find.byKey(const ValueKey('patient-summary-disease-more'));
    await tester.dragUntilVisible(more, list, const Offset(0, -200));
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();

    expect(find.text('ရောဂါ 8'), findsOneWidget);
    expect(find.text('ရောဂါ 9'), findsNothing);
    expect(find.text('ကျန် 5 ခု ပြရန်'), findsOneWidget);

    await tester.tap(more);
    await tester.pumpAndSettle();

    expect(find.text('ရောဂါ 12', skipOffstage: false), findsOneWidget);
    expect(find.text('မဖော်ပြထား', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('monthly summary starts on this month and follows the pickers',
      (tester) async {
    final service = _FakePatientService();
    await _pump(
      tester,
      service,
      PatientSummaryScreen(yearly: false, today: today),
    );

    expect(service.requests.single, (year: 2026, month: 12));
    expect(find.text('လူနာမှတ်တမ်း လချုပ်'), findsOneWidget);
    expect(find.text('2026 ခုနှစ် ဒီဇင်ဘာလ'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('patient-summary-monthly')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('patient-summary-month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('မတ်').last);
    await tester.pumpAndSettle();

    expect(service.requests.last, (year: 2026, month: 3));
    expect(find.text('2026 ခုနှစ် မတ်လ'), findsOneWidget);

    // Older years come from the server's list.
    await tester.tap(find.byKey(const ValueKey('patient-summary-year')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2024').last);
    await tester.pumpAndSettle();

    expect(service.requests.last, (year: 2024, month: 3));
    expect(find.text('2024 ခုနှစ် မတ်လ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a month of the yearly table opens that month', (tester) async {
    final service = _FakePatientService();
    await _pump(
      tester,
      service,
      PatientSummaryScreen(yearly: true, today: today),
      size: const Size(1280, 900),
    );

    final february = find.byKey(const ValueKey('patient-summary-month-2'));
    await tester.ensureVisible(february);
    await tester.pumpAndSettle();
    await tester.tap(february);
    await tester.pumpAndSettle();

    expect(service.requests.last, (year: 2026, month: 2));
    expect(find.text('လူနာမှတ်တမ်း လချုပ်'), findsOneWidget);
    expect(find.text('2026 ခုနှစ် ဖေဖော်ဝါရီလ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed load says so and can be retried', (tester) async {
    final service = _FakePatientService()..failures = 1;
    await _pump(
      tester,
      service,
      PatientSummaryScreen(yearly: true, today: today),
    );

    expect(find.textContaining('စာရင်းချုပ် ရယူ၍ မရပါ'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('patient-summary-retry')));
    await tester.pumpAndSettle();

    expect(service.requests, hasLength(2));
    expect(find.text('40 ယောက်'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(320, 568), Size(390, 844), Size(1440, 900)]) {
    testWidgets(
        'the patient list offers both summaries at ${size.width.toInt()} wide',
        (tester) async {
      final service = _FakePatientService();
      await _pump(tester, service, const PatientListScreen(), size: size);

      expect(find.text('နှစ်ချုပ် မှတ်တမ်း'), findsOneWidget);
      expect(find.text('လချုပ် မှတ်တမ်း'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester
          .tap(find.byKey(const ValueKey('patient-yearly-summary')));
      await tester.pumpAndSettle();
      expect(find.text('လူနာမှတ်တမ်း နှစ်ချုပ်'), findsOneWidget);
      expect(service.requests.single.month, isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('patient-monthly-summary')));
      await tester.pumpAndSettle();
      expect(find.text('လူနာမှတ်တမ်း လချုပ်'), findsOneWidget);
      expect(service.requests.last.month, isNotNull);
      expect(tester.takeException(), isNull);
    });
  }
}

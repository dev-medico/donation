import 'package:donation/src/features/patient/models/patient.dart';
import 'package:donation/src/features/patient/patient_detail_screen.dart';
import 'package:donation/src/features/patient/patient_form.dart';
import 'package:donation/src/features/patient/providers/patient_provider.dart';
import 'package:donation/src/features/services/patient_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

// Invented people; no real patient is named in this file.
List<PatientMatch> _matches() => [
      PatientMatch(
        patient: Patient(
          id: 71,
          name: 'ဒေါ်ခင်ခင်ထွေး',
          age: '53',
          bloodType: 'B (Rh +)',
          address: 'ရွာသစ်ကျေးရွာ၊ မြို့သစ်မြို့နယ်',
        ),
        donationCount: 6,
        lastDonationDate: '2026-12-12 00:00:00',
        lastHospital: 'ပြည်သူ့ဆေးရုံကြီး',
        lastDisease: 'သွေးအားနည်း',
      ),
      PatientMatch(
        patient: Patient(
          id: 9,
          name: 'ဒေါ် ခင်ခင်ထွေး',
          address: 'ရွာသစ်ကျေးရွာ',
        ),
        donationCount: 0,
      ),
    ];

class _FakePatientService extends PatientService {
  final created = <({Map<String, dynamic> data, bool force})>[];
  final updated = <int, Map<String, dynamic>>{};
  int donationsKept = 0;

  @override
  Future<Patient> createPatient(
    Map<String, dynamic> patientData, {
    bool force = false,
  }) async {
    created.add((data: Map<String, dynamic>.from(patientData), force: force));
    if (!force) {
      final matches = _matches();
      throw DuplicatePatientException(
        matches.first.patient,
        'ရှိနေပါသည်',
        matches: matches,
      );
    }
    return Patient(id: 500, name: patientData['name'] as String?);
  }

  @override
  Future<PatientUpdate> updatePatientAndReport(
    int id,
    Map<String, dynamic> patientData,
  ) async {
    updated[id] = Map<String, dynamic>.from(patientData);
    return PatientUpdate(
      patient: Patient(id: id, name: patientData['name'] as String?),
      donationsSynced: 4,
      donationsKept: donationsKept,
    );
  }

  @override
  Future<Patient> getPatient(int id) async =>
      _matches().firstWhere((match) => match.patient.id == id).patient;
}

Future<_FakePatientService> _pumpForm(
  WidgetTester tester, {
  Patient? patient,
  _FakePatientService? service,
  VoidCallback? onSaved,
}) async {
  final fake = service ?? _FakePatientService();
  await tester.binding.setSurfaceSize(const Size(390, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [patientServiceProvider.overrideWithValue(fake)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        PatientFormScreen(patient: patient, onSaved: onSaved),
                  ),
                ),
                child: const Text('open form'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open form'));
  await tester.pumpAndSettle();
  return fake;
}

Future<void> _saveNewPatient(WidgetTester tester) async {
  await tester.enterText(
      find.widgetWithText(TextFormField, 'အမည် *'), 'ဒေါ်ခင်ခင်ထွေး');
  await tester.tap(find.text('သိမ်းဆည်းမည်'));
  await tester.pumpAndSettle();
}

void main() {
  test('a match reads its donation facts from the server reply', () {
    final match = PatientMatch.fromJson({
      'id': 71,
      'name': 'ဒေါ်ခင်ခင်ထွေး',
      'donation_count': '6',
      'last_donation_date': '2026-12-12 00:00:00',
      'last_hospital': 'ပြည်သူ့ဆေးရုံကြီး',
      'last_disease': null,
    });

    expect(match.patient.id, 71);
    expect(match.donationCount, 6);
    expect(match.lastHospital, 'ပြည်သူ့ဆေးရုံကြီး');
    expect(match.lastDisease, isNull);
  });

  test('an older server reply with one record still gives one match', () {
    final exception =
        DuplicatePatientException(Patient(id: 3, name: 'ဦးသန်းစိုး'), 'ရှိပြီး');

    expect(exception.matches.single.patient.id, 3);
    expect(exception.matches.single.donationCount, 0);
  });

  testWidgets('every possible match is shown with what tells people apart',
      (tester) async {
    final service = await _pumpForm(tester);
    await _saveNewPatient(tester);

    expect(service.created.single.force, isFalse);
    expect(find.byKey(const ValueKey('duplicate-patient-dialog')),
        findsOneWidget);
    expect(find.textContaining('လူနာ 2 ဦး တွေ့သည်'), findsOneWidget);
    expect(find.text('53'), findsOneWidget);
    expect(find.text('B (Rh +)'), findsOneWidget);
    expect(find.text('6 ကြိမ်'), findsOneWidget);
    expect(
      find.text('12-12-2026 · ပြည်သူ့ဆေးရုံကြီး · သွေးအားနည်း'),
      findsOneWidget,
    );
    // The record from the old app: no blood group, no donations yet.
    expect(find.text('မထည့်ရသေး'), findsOneWidget);
    expect(find.text('မှတ်တမ်း မရှိသေး'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('going back keeps the form and adds nothing', (tester) async {
    final service = await _pumpForm(tester);
    await _saveNewPatient(tester);

    await tester.tap(find.byKey(const ValueKey('duplicate-patient-back')));
    await tester.pumpAndSettle();

    expect(service.created, hasLength(1));
    expect(find.byType(PatientFormScreen), findsOneWidget);
    expect(find.text('သိမ်းဆည်းမည်'), findsOneWidget);
  });

  testWidgets('choosing a match opens that record and adds nothing',
      (tester) async {
    final service = await _pumpForm(tester);
    await _saveNewPatient(tester);

    await tester.tap(find.byKey(const ValueKey('duplicate-patient-open-71')));
    await tester.pumpAndSettle();

    expect(service.created, hasLength(1));
    expect(find.byType(PatientFormScreen), findsNothing);
    final detail =
        tester.widget<PatientDetailScreen>(find.byType(PatientDetailScreen));
    expect(detail.patientId, 71);
  });

  testWidgets('a different person of the same name can still be added',
      (tester) async {
    var saved = 0;
    final service = await _pumpForm(tester, onSaved: () => saved += 1);
    await _saveNewPatient(tester);

    await tester.tap(find.byKey(const ValueKey('duplicate-patient-add')));
    await tester.pumpAndSettle();

    expect(service.created, hasLength(2));
    expect(service.created.last.force, isTrue);
    expect(service.created.last.data['name'], 'ဒေါ်ခင်ခင်ထွေး');
    expect(saved, 1);
    expect(find.byType(PatientFormScreen), findsNothing);
  });

  testWidgets('an edit says when donations with another address were left',
      (tester) async {
    final service = _FakePatientService()..donationsKept = 3;
    await _pumpForm(
      tester,
      service: service,
      patient: Patient(id: 71, name: 'ဒေါ်ခင်ခင်ထွေး', age: '53'),
    );

    await tester.tap(find.text('ပြင်ဆင်မည်'));
    await tester.pumpAndSettle();

    expect(service.updated.keys.single, 71);
    expect(find.byKey(const ValueKey('patient-kept-donations')),
        findsOneWidget);
    expect(find.textContaining('သွေးလှူမှတ်တမ်း 3 ခု'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('patient-kept-donations-ok')));
    await tester.pumpAndSettle();

    expect(find.byType(PatientFormScreen), findsNothing);
  });

  testWidgets('an edit that reached every donation shows no notice',
      (tester) async {
    final service = _FakePatientService();
    await _pumpForm(
      tester,
      service: service,
      patient: Patient(id: 71, name: 'ဒေါ်ခင်ခင်ထွေး', age: '53'),
    );

    await tester.tap(find.text('ပြင်ဆင်မည်'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('patient-kept-donations')), findsNothing);
    expect(find.byType(PatientFormScreen), findsNothing);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets('the dialog fits a $width wide phone', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDuplicatePatientDialog(context, _matches()),
                child: const Text('ask'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('duplicate-patient-dialog')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

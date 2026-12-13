import 'package:donation/src/features/donar/donar_list_screen.dart';
import 'package:donation/src/features/donar/money_donor_link_field.dart';
import 'package:donation/src/features/money_donor/models/money_donor.dart';
import 'package:donation/src/features/money_donor/providers/money_donor_provider.dart';
import 'package:donation/src/features/services/donar_record_service.dart';
import 'package:donation/src/features/services/expense_record_service.dart';
import 'package:donation/src/features/services/money_donor_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _FakeMoneyDonorService extends MoneyDonorService {
  _FakeMoneyDonorService(this.donors);

  final List<MoneyDonor> donors;
  final created = <Map<String, dynamic>>[];
  bool offline = false;

  @override
  Future<List<MoneyDonor>> searchMoneyDonors(String query) async {
    if (offline) throw Exception('offline');
    final wanted = query.trim();
    return donors
        .where((donor) => (donor.name ?? '').contains(wanted))
        .toList();
  }

  @override
  Future<MoneyDonor> createMoneyDonor(Map<String, dynamic> donorData) async {
    created.add(Map<String, dynamic>.from(donorData));
    final donor = MoneyDonor(
      id: 900 + created.length,
      name: donorData['name'] as String?,
    );
    donors.add(donor);
    return donor;
  }
}

class _FakeDonarRecordService extends DonarRecordService {
  _FakeDonarRecordService(this.records);

  final List<Map<String, dynamic>> records;
  final created = <Map<String, dynamic>>[];
  final updated = <String, Map<String, dynamic>>{};

  @override
  Future<List<dynamic>> getDonarRecords({
    int page = 0,
    int limit = 50,
    String? startDate,
    String? endDate,
  }) async =>
      List<dynamic>.from(records);

  @override
  Future<List<dynamic>> getMonthlyStats({int? year}) async => [];

  @override
  Future<List<dynamic>> getYearlyStats({int? startYear, int? endYear}) async =>
      [];

  @override
  Future<Map<String, dynamic>> createDonarRecord(
      Map<String, dynamic> data) async {
    created.add(Map<String, dynamic>.from(data));
    return {'id': 700 + created.length, ...data};
  }

  @override
  Future<Map<String, dynamic>> updateDonarRecord(
      String id, Map<String, dynamic> data) async {
    updated[id] = Map<String, dynamic>.from(data);
    return {'id': int.parse(id), ...data};
  }
}

class _FakeExpenseRecordService extends ExpenseRecordService {
  @override
  Future<List<dynamic>> getExpenseRecords({
    int page = 0,
    int limit = 50,
    String? startDate,
    String? endDate,
  }) async =>
      [];

  @override
  Future<List<dynamic>> getMonthlyStats({int? year}) async => [];

  @override
  Future<List<dynamic>> getYearlyStats({int? startYear, int? endYear}) async =>
      [];
}

List<MoneyDonor> _donors() => [
      MoneyDonor(id: 36, name: 'မတင်တင်အေး', phone: '09111'),
      MoneyDonor(id: 41, name: 'မတင်တင်အေး မိသားစု'),
      MoneyDonor(id: 59, name: 'မဇာခြည်ဦး'),
    ];

List<Map<String, dynamic>> _records() {
  final now = DateTime.now();
  final day = '${now.year}-${now.month.toString().padLeft(2, '0')}-01';
  return [
    {
      'id': 1,
      'name': 'မဇာခြည်ဦး (မွေးနေ့အလှူ)',
      'amount': 50000,
      'date': day,
      'money_donor_id': 59,
      'moneyDonor': {'id': 59, 'name': 'မဇာခြည်ဦး', 'phone': null},
    },
    {
      'id': 2,
      'name': 'မေတ္တာ',
      'amount': 30000,
      'date': day,
      'money_donor_id': null,
      'moneyDonor': null,
    },
  ];
}

Future<void> _pumpLedger(
  WidgetTester tester, {
  required _FakeDonarRecordService records,
  required _FakeMoneyDonorService donors,
  Size size = const Size(390, 844),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        donarRecordServiceProvider.overrideWithValue(records),
        expenseRecordServiceProvider
            .overrideWithValue(_FakeExpenseRecordService()),
        moneyDonorServiceProvider.overrideWithValue(donors),
      ],
      child: const MaterialApp(home: DonarListScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _donorBox(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byType(TextField),
    );

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.tap(field);
  await tester.enterText(field, text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  group('linkedMoneyDonorId', () {
    test('reads the link from the id or from the attached donor', () {
      expect(linkedMoneyDonorId({'money_donor_id': 36}), 36);
      expect(linkedMoneyDonorId({'money_donor_id': '36'}), 36);
      expect(
        linkedMoneyDonorId({
          'money_donor_id': null,
          'moneyDonor': {'id': 59},
        }),
        59,
      );
    });

    test('a record with no donor has no link', () {
      expect(linkedMoneyDonorId({'money_donor_id': null}), isNull);
      expect(linkedMoneyDonorId({'money_donor_id': 0}), isNull);
      expect(linkedMoneyDonorId({'moneyDonor': null}), isNull);
      expect(linkedMoneyDonorId(null), isNull);
    });
  });

  group('MoneyDonorLinkController', () {
    test('a picked donor is dropped when the name is typed into another',
        () {
      final link = MoneyDonorLinkController();
      addTearDown(link.dispose);

      link.pick(MoneyDonor(id: 36, name: 'မတင်တင်အေး'));
      expect(link.donor?.id, 36);
      expect(link.text.text, 'မတင်တင်အေး');

      // Spacing alone is not another name.
      link.text.text = 'မတင်တင် အေး';
      expect(link.donor?.id, 36);

      link.text.text = 'မတင်တင်အေး မိသားစု';
      expect(link.donor, isNull);
      expect(link.isResolved, isFalse);
    });

    test('a name that is exactly one donor\'s is linked without being picked',
        () async {
      final service = _FakeMoneyDonorService(_donors());
      final link = MoneyDonorLinkController(text: ' မဇာခြည်ဦး ');
      addTearDown(link.dispose);

      expect(await link.resolve(service), 59);
      expect(link.donor?.id, 59);
      expect(service.created, isEmpty);
    });

    test('an unknown name is not saved until a new donor is asked for',
        () async {
      final service = _FakeMoneyDonorService(_donors());
      final link = MoneyDonorLinkController(text: 'ဦးအောင်မြင့်');
      addTearDown(link.dispose);

      expect(await link.resolve(service), isNull);
      expect(link.showsUnresolved, isTrue);
      expect(service.created, isEmpty);

      link.pickCreateNew();
      expect(link.showsUnresolved, isFalse);
      expect(await link.resolve(service), 901);
      expect(service.created, [
        {'name': 'ဦးအောင်မြင့်'},
      ]);
      expect(link.donor?.id, 901);
    });

    test('asking for a new donor under an existing name links that donor',
        () async {
      final service = _FakeMoneyDonorService(_donors());
      final link = MoneyDonorLinkController(text: 'မဇာခြည်ဦး');
      addTearDown(link.dispose);
      link.pickCreateNew();

      expect(await link.resolve(service), 59);
      expect(service.created, isEmpty);
    });

    test('a partial name with several candidates stays undecided', () async {
      final service = _FakeMoneyDonorService(_donors());
      final link = MoneyDonorLinkController(text: 'မတင်တင်');
      addTearDown(link.dispose);

      expect(await link.resolve(service), isNull);
      expect(link.showsUnresolved, isTrue);
    });
  });

  testWidgets('the ledger marks an income record that has no donor yet',
      (tester) async {
    await _pumpLedger(
      tester,
      records: _FakeDonarRecordService(_records()),
      donors: _FakeMoneyDonorService(_donors()),
    );

    expect(find.text('မဇာခြည်ဦး (မွေးနေ့အလှူ)'), findsOneWidget);
    expect(find.byKey(const ValueKey('ledger-open-donor-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ledger-unlinked-1')), findsNothing);

    expect(find.text('မေတ္တာ'), findsOneWidget);
    expect(find.byKey(const ValueKey('ledger-unlinked-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('ledger-open-donor-2')), findsNothing);
    expect(find.text('မချိတ်ရသေး'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new name becomes a new money donor when the income is saved',
      (tester) async {
    final records = _FakeDonarRecordService([]);
    final donors = _FakeMoneyDonorService(_donors());
    await _pumpLedger(tester, records: records, donors: donors);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'ရှေ့ဆက် (Prefix)'), 'အမှတ်တရ');
    final donorBox = _donorBox('ledger-add-donor');
    await _type(tester, donorBox, 'ဦးအောင်မြင့်');

    final createOption = find.byKey(const ValueKey('money-donor-create-option'));
    expect(createOption, findsOneWidget);
    expect(find.text('အလှူရှင်အသစ်အဖြစ် ထည့်မည်'), findsOneWidget);
    await tester.tap(createOption);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('money-donor-link-new')), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'ငွေပမာဏ'), '20000');
    await tester.tap(find.text('သိမ်းမည်'));
    await tester.pumpAndSettle();

    // The donor is the Name box alone; the prefix is this record's wording.
    expect(donors.created, [
      {'name': 'ဦးအောင်မြင့်'},
    ]);
    expect(records.created.single['name'], 'အမှတ်တရ ဦးအောင်မြင့်');
    expect(records.created.single['money_donor_id'], 901);
    expect(records.created.single['amount'], 20000);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an existing donor is offered and picked, not added again',
      (tester) async {
    final records = _FakeDonarRecordService([]);
    final donors = _FakeMoneyDonorService(_donors());
    await _pumpLedger(tester, records: records, donors: donors);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final donorBox = _donorBox('ledger-add-donor');
    await _type(tester, donorBox, 'မတင်တင်');

    expect(find.widgetWithText(ListTile, 'မတင်တင်အေး'), findsOneWidget);
    expect(
        find.widgetWithText(ListTile, 'မတင်တင်အေး မိသားစု'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'မတင်တင်အေး'));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('money-donor-link-linked')), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'ငွေပမာဏ'), '5000');
    await tester.tap(find.text('သိမ်းမည်'));
    await tester.pumpAndSettle();

    expect(donors.created, isEmpty);
    expect(records.created.single['money_donor_id'], 36);
    expect(records.created.single['name'], 'မတင်တင်အေး');
    expect(tester.takeException(), isNull);
  });

  /// Opens the add dialog and saves an income under a name that is nobody on
  /// the donor list, up to the question that follows.
  Future<void> saveUnlistedName(WidgetTester tester) async {
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    final donorBox = _donorBox('ledger-add-donor');
    await _type(tester, donorBox, 'မတင်တင်အေး');
    await tester.tap(find.widgetWithText(ListTile, 'မတင်တင်အေး'));
    await tester.pumpAndSettle();

    // Retyping after picking must not keep the earlier donor.
    await _type(tester, donorBox, 'အမည်မဖော်လိုသူ');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('money-donor-link-none')), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'ငွေပမာဏ'), '5000');
    await tester.tap(find.text('သိမ်းမည်'));
    await tester.pumpAndSettle();
  }

  testWidgets('a name that is not on the donor list is asked about, not saved',
      (tester) async {
    final records = _FakeDonarRecordService([]);
    final donors = _FakeMoneyDonorService(_donors());
    await _pumpLedger(tester, records: records, donors: donors);

    await saveUnlistedName(tester);

    expect(find.byKey(const ValueKey('ledger-unlisted-donor')), findsOneWidget);
    expect(find.textContaining('“အမည်မဖော်လိုသူ”'), findsOneWidget);
    expect(records.created, isEmpty);
    expect(donors.created, isEmpty);

    await tester.tap(find.byKey(const ValueKey('ledger-unlisted-back')));
    await tester.pumpAndSettle();

    // Back on the form, nothing saved, the typed name still there.
    expect(find.byKey(const ValueKey('ledger-unlisted-donor')), findsNothing);
    expect(find.byKey(const ValueKey('ledger-add-donor')), findsOneWidget);
    expect(records.created, isEmpty);
    expect(donors.created, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an anonymous gift can be saved without a donor', (tester) async {
    final records = _FakeDonarRecordService([]);
    final donors = _FakeMoneyDonorService(_donors());
    await _pumpLedger(tester, records: records, donors: donors);

    await saveUnlistedName(tester);
    await tester.tap(find.byKey(const ValueKey('ledger-unlisted-save')));
    await tester.pumpAndSettle();

    expect(donors.created, isEmpty);
    expect(records.created.single['name'], 'အမည်မဖော်လိုသူ');
    expect(records.created.single['amount'], 5000);
    expect(records.created.single.containsKey('money_donor_id'), isFalse);
    expect(find.byKey(const ValueKey('ledger-add-donor')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the unlisted name can be added as a donor from the question',
      (tester) async {
    final records = _FakeDonarRecordService([]);
    final donors = _FakeMoneyDonorService(_donors());
    await _pumpLedger(tester, records: records, donors: donors);

    await saveUnlistedName(tester);
    await tester.tap(find.byKey(const ValueKey('ledger-unlisted-add')));
    await tester.pumpAndSettle();

    expect(donors.created.single['name'], 'အမည်မဖော်လိုသူ');
    expect(records.created.single['name'], 'အမည်မဖော်လိုသူ');
    expect(records.created.single['money_donor_id'], isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unlinked record is linked from its edit dialog',
      (tester) async {
    final records = _FakeDonarRecordService(_records());
    final donors = _FakeMoneyDonorService([
      ..._donors(),
      MoneyDonor(id: 77, name: 'မေတ္တာရှင်အဖွဲ့'),
      MoneyDonor(id: 78, name: 'မေတ္တာမွန်'),
    ]);
    await _pumpLedger(tester, records: records, donors: donors);

    await tester.tap(find.byKey(const ValueKey('ledger-unlinked-2')));
    await tester.pumpAndSettle();

    // The record keeps its own wording; the donor is chosen separately.
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('ledger-edit-name')))
          .controller!
          .text,
      'မေတ္တာ',
    );
    expect(find.byKey(const ValueKey('money-donor-link-none')), findsOneWidget);

    final donorBox = _donorBox('ledger-edit-donor');
    await _type(tester, donorBox, 'မေတ္တာရှင်');
    await tester.tap(find.widgetWithText(ListTile, 'မေတ္တာရှင်အဖွဲ့'));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('money-donor-link-linked')), findsOneWidget);

    await tester.tap(find.text('သိမ်းမည်'));
    await tester.pumpAndSettle();

    expect(records.updated['2']?['money_donor_id'], 77);
    expect(records.updated['2']?['name'], 'မေတ္တာ');
    expect(donors.created, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rewording a linked record keeps its donor', (tester) async {
    final records = _FakeDonarRecordService(_records());
    final donors = _FakeMoneyDonorService(_donors());
    await _pumpLedger(tester, records: records, donors: donors);

    await tester.tap(find.byTooltip('ပြင်မည်').first);
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey('money-donor-link-linked')), findsOneWidget);
    expect(find.byKey(const ValueKey('money-donor-link-open')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('ledger-edit-name')),
      'မဇာခြည်ဦး (နှစ်ပတ်လည်အလှူ)',
    );
    await tester.tap(find.text('သိမ်းမည်'));
    await tester.pumpAndSettle();

    expect(records.updated['1']?['name'], 'မဇာခြည်ဦး (နှစ်ပတ်လည်အလှူ)');
    expect(records.updated['1']?['money_donor_id'], 59);
    expect(donors.created, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the desktop ledger marks the unlinked record too',
      (tester) async {
    await _pumpLedger(
      tester,
      records: _FakeDonarRecordService(_records()),
      donors: _FakeMoneyDonorService(_donors()),
      size: const Size(1440, 900),
    );

    expect(find.text('မေတ္တာ'), findsOneWidget);
    expect(find.text('မချိတ်ရသေး'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

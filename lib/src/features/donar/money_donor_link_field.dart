import 'package:donation/src/features/money_donor/models/money_donor.dart';
import 'package:donation/src/features/services/money_donor_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

/// A name with its spacing taken out, so "ဦး မောင်မောင်" and "ဦးမောင်မောင်"
/// are the same donor.
String moneyDonorNameKey(String? name) =>
    (name ?? '').replaceAll(RegExp(r'\s+'), '');

/// The money donor an income record is linked to, if any.
int? linkedMoneyDonorId(dynamic record) {
  if (record is! Map) return null;
  int? asId(dynamic value) {
    if (value is int) return value > 0 ? value : null;
    final parsed = int.tryParse(value?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : null;
  }

  final direct = asId(record['money_donor_id']);
  if (direct != null) return direct;
  final donor = record['moneyDonor'];
  return donor is Map ? asId(donor['id']) : null;
}

/// Which money donor an income record belongs to: an existing one, a new one
/// to be added on save, or not decided yet.
///
/// The choice only stands for the name it was made for. As soon as the name
/// is typed into something else the choice is dropped, so a record can never
/// be saved against a donor whose name is no longer in the box.
class MoneyDonorLinkController extends ChangeNotifier {
  MoneyDonorLinkController({String text = '', MoneyDonor? donor})
      : text = TextEditingController(text: text),
        _donor = donor,
        _settledKey = moneyDonorNameKey(text) {
    this.text.addListener(_onTextChanged);
  }

  final TextEditingController text;
  MoneyDonor? _donor;
  bool _createNew = false;
  bool _unresolved = false;
  String _settledKey;

  MoneyDonor? get donor => _donor;
  bool get createNew => _createNew;
  bool get isResolved => _donor != null || _createNew;

  /// True after a save found nobody of this name on the donor list.
  bool get showsUnresolved => _unresolved && !isResolved;

  void pick(MoneyDonor donor) {
    _donor = donor;
    _createNew = false;
    _unresolved = false;
    _settledKey = moneyDonorNameKey(donor.name);
    text.text = donor.name ?? '';
    notifyListeners();
  }

  void pickCreateNew() {
    _donor = null;
    _createNew = true;
    _unresolved = false;
    _settledKey = moneyDonorNameKey(text.text);
    notifyListeners();
  }

  void _onTextChanged() {
    if (!isResolved) return;
    if (moneyDonorNameKey(text.text) == _settledKey) return;
    _donor = null;
    _createNew = false;
    notifyListeners();
  }

  /// The donor id to save the record with, adding the donor first when a new
  /// one was asked for. Returns null, and says so under the box, when the name
  /// is nobody on the donor list; the caller decides whether to save anyway.
  Future<int?> resolve(MoneyDonorService service) async {
    if (_donor?.id != null) return _donor!.id;

    final name = text.text.trim();
    if (name.isEmpty) return null;
    final key = moneyDonorNameKey(name);

    // A name that is exactly one existing donor's is that donor, chosen or
    // not: never add a second donor under the same name by accident.
    List<MoneyDonor> found = const [];
    try {
      found = await service.searchMoneyDonors(name);
    } catch (_) {
      found = const [];
    }
    final exact =
        found.where((donor) => moneyDonorNameKey(donor.name) == key).toList();
    if (exact.length == 1 && exact.single.id != null) {
      pick(exact.single);
      return exact.single.id;
    }

    if (_createNew && exact.isEmpty) {
      final created = await service.createMoneyDonor({'name': name});
      if (created.id == null) return null;
      _donor = created;
      _createNew = false;
      _settledKey = moneyDonorNameKey(text.text);
      notifyListeners();
      return created.id;
    }

    _createNew = false;
    _unresolved = true;
    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    text.removeListener(_onTextChanged);
    text.dispose();
    super.dispose();
  }
}

class _DonorOption {
  const _DonorOption.existing(MoneyDonor this.donor) : newName = null;
  const _DonorOption.create(String this.newName) : donor = null;

  final MoneyDonor? donor;
  final String? newName;
}

/// Type-to-pick field for the money donor of an income record. Typing a name
/// lists the matching donors; a name nobody has yet is offered as a new donor.
class MoneyDonorLinkField extends StatelessWidget {
  const MoneyDonorLinkField({
    super.key,
    required this.controller,
    required this.service,
    this.label = 'အလှူရှင် အမည်',
    this.isMobile = false,
    this.borderRadius = 4,
    this.onOpenDonor,
  });

  final MoneyDonorLinkController controller;
  final MoneyDonorService service;
  final String label;
  final bool isMobile;
  final double borderRadius;

  /// Opens the linked donor's page; the link is offered only when given.
  final ValueChanged<int>? onOpenDonor;

  Future<List<_DonorOption>> _options(String pattern) async {
    final typed = pattern.trim();
    if (typed.isEmpty) return const [];
    List<MoneyDonor> found;
    try {
      found = await service.searchMoneyDonors(typed);
    } catch (_) {
      // Without the list there is no telling whether the name is new.
      return const [];
    }
    final key = moneyDonorNameKey(typed);
    final hasExact =
        found.any((donor) => moneyDonorNameKey(donor.name) == key);
    return [
      for (final donor in found) _DonorOption.existing(donor),
      if (!hasExact) _DonorOption.create(typed),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TypeAheadFormField<_DonorOption>(
              direction: isMobile ? AxisDirection.up : AxisDirection.down,
              autoFlipDirection: isMobile,
              autoFlipMinHeight: 180,
              hideOnEmpty: true,
              hideOnError: true,
              suggestionsBoxDecoration: isMobile
                  ? SuggestionsBoxDecoration(
                      constraints: const BoxConstraints(maxHeight: 240),
                      borderRadius: BorderRadius.circular(12),
                    )
                  : const SuggestionsBoxDecoration(),
              textFieldConfiguration: TextFieldConfiguration(
                controller: controller.text,
                decoration: InputDecoration(
                  labelText: label,
                  hintText: 'အမည်ရိုက်၍ စာရင်းမှ ရွေးပါ',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(borderRadius),
                  ),
                  suffixIcon: const Icon(Icons.search),
                ),
              ),
              suggestionsCallback: _options,
              itemBuilder: (context, option) {
                final donor = option.donor;
                if (donor == null) {
                  return ListTile(
                    key: const ValueKey('money-donor-create-option'),
                    dense: true,
                    leading: const Icon(Icons.person_add_alt_1,
                        color: Color(0xFF1D4ED8)),
                    title: const Text(
                      'အလှူရှင်အသစ်အဖြစ် ထည့်မည်',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    subtitle: Text(option.newName ?? ''),
                  );
                }
                return ListTile(
                  dense: true,
                  title: Row(
                    children: [
                      Expanded(child: Text(donor.name ?? '')),
                      if (donor.isOrganization == true)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x1A2196F3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'အဖွဲ့အစည်း',
                            style: TextStyle(fontSize: 10, color: Colors.blue),
                          ),
                        ),
                    ],
                  ),
                  subtitle: (donor.phone ?? '').trim().isEmpty
                      ? null
                      : Text(donor.phone!),
                );
              },
              onSuggestionSelected: (option) {
                final donor = option.donor;
                if (donor == null) {
                  controller.pickCreateNew();
                } else {
                  controller.pick(donor);
                }
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'ဖြည့်သွင်းရန် လိုအပ်ပါသည်';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            _status(),
          ],
        );
      },
    );
  }

  Widget _status() {
    final donor = controller.donor;
    if (donor != null) {
      final id = donor.id;
      return Row(
        key: const ValueKey('money-donor-link-linked'),
        children: [
          const Icon(Icons.link, size: 15, color: Color(0xFF15803D)),
          const SizedBox(width: 5),
          const Expanded(
            child: Text(
              'အလှူရှင်စာရင်းနှင့် ချိတ်ထားသည်',
              style: TextStyle(fontSize: 12, color: Color(0xFF15803D)),
            ),
          ),
          if (onOpenDonor != null && id != null)
            InkWell(
              key: const ValueKey('money-donor-link-open'),
              borderRadius: BorderRadius.circular(6),
              onTap: () => onOpenDonor!(id),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'အလှူရှင်စာမျက်နှာ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                    Icon(Icons.chevron_right,
                        size: 16, color: Color(0xFF1D4ED8)),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    if (controller.createNew) {
      return const Row(
        key: ValueKey('money-donor-link-new'),
        children: [
          Icon(Icons.person_add_alt_1, size: 15, color: Color(0xFF1D4ED8)),
          SizedBox(width: 5),
          Expanded(
            child: Text(
              'သိမ်းသည့်အခါ အလှူရှင်အသစ်အဖြစ် ထည့်မည်',
              style: TextStyle(fontSize: 12, color: Color(0xFF1D4ED8)),
            ),
          ),
        ],
      );
    }
    final unresolved = controller.showsUnresolved;
    final color = unresolved ? const Color(0xFFB91C1C) : const Color(0xFF92400E);
    return Row(
      key: const ValueKey('money-donor-link-none'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            unresolved ? Icons.error_outline : Icons.link_off,
            size: 15,
            color: color,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            unresolved
                ? 'အလှူရှင်စာရင်းမှ ရွေးပါ၊ သို့မဟုတ် '
                    '“အလှူရှင်အသစ်အဖြစ် ထည့်မည်” ကို ရွေးပါ'
                : 'အလှူရှင်စာရင်းနှင့် မချိတ်ရသေး',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: color,
              fontWeight: unresolved ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}

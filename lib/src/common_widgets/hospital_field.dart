import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

/// The hospitals and clinics the group works with, by the one full name each
/// is recorded under. Donation records and Special Events both pick from this
/// list, so the same hospital is never spelled two ways.
const hospitalNames = <String>[
  'ငွေမိုးဆေးရုံ',
  'မော်လမြိုင်ပြည်သူ့ဆေးရုံကြီး',
  'ဇာနည်ဘွားဆေးရုံ',
  'ရတနာမွန်ဆေးရုံ',
  'တော်ဝင်ဆေးရုံ',
  'ရွှေလမင်းဆေးရုံ',
  'ခရစ်ယာန်အရေပြားဆေးရုံ',
  'အေးသန္တာဆေးရုံ',
  'မေတ္တာရိပ်ဆေးခန်း',
  'ဇာနည်အောင်ဆေးရုံ',
  'ဇာသပြင်တိုက်နယ်ဆေးရုံ',
  'လွမ်းသာဆေးခန်း',
  'ချမ်းသာသုခဆေးခန်း',
  'ချမ်းမြေ့ဂုဏ်ဆေးခန်း',
  'အေဝမ်းဆေးခန်း',
  'ကျိုက်မရောမြို့နယ်ဆေးရုံ',
  'ကောင်းဆေးခန်း',
  'မုတ္တမတိုက်နယ်ဆေးရုံ',
  'အမေရိကန်ဆေးရုံ',
];

/// Type-to-pick hospital field: typing narrows [hospitalNames] and tapping a
/// suggestion fills it in. A hospital that is not on the list can still be
/// typed in full.
class HospitalField extends StatelessWidget {
  const HospitalField({
    super.key,
    required this.controller,
    this.label = 'ဆေးရုံ/ဆေးခန်း',
    this.isMobile = false,
    this.decoration,
    this.validator,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String label;

  /// On a phone the suggestions open above the field, clear of the keyboard.
  final bool isMobile;

  /// Replaces the default outlined decoration; [label] is then ignored.
  final InputDecoration? decoration;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;

  static List<String> matching(String pattern) {
    final wanted = pattern.trim().toLowerCase();
    return hospitalNames
        .where((name) => name.toLowerCase().contains(wanted))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return TypeAheadFormField<String>(
      direction: isMobile ? AxisDirection.up : AxisDirection.down,
      autoFlipDirection: isMobile,
      autoFlipMinHeight: 160,
      // Nothing to offer for a hospital that is not on the list: let it be
      // typed without a "no items" box in the way.
      hideOnEmpty: true,
      suggestionsBoxDecoration: isMobile
          ? const SuggestionsBoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              constraints: BoxConstraints(maxHeight: 240),
            )
          : const SuggestionsBoxDecoration(),
      textFieldConfiguration: TextFieldConfiguration(
        controller: controller,
        textInputAction: textInputAction,
        scrollPadding: EdgeInsets.fromLTRB(20, 20, 20, isMobile ? 260 : 20),
        decoration: decoration ??
            InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
      ),
      suggestionsCallback: matching,
      itemBuilder: (context, String name) => ListTile(title: Text(name)),
      onSuggestionSelected: (String name) => controller.text = name,
      validator: validator,
    );
  }
}

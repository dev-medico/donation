import 'package:donation/src/common_widgets/hospital_field.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every hospital is listed once, under its full name', () {
    expect(hospitalNames, hasLength(19));
    expect(hospitalNames.toSet(), hasLength(hospitalNames.length));
    for (final name in hospitalNames) {
      expect(name.trim(), name);
      expect(name, isNotEmpty);
    }
  });

  test('the short spellings staff used to type each find one full name', () {
    const shortToFull = {
      'ငွေမိုး': 'ငွေမိုးဆေးရုံ',
      'ဆေးရုံကြီး': 'မော်လမြိုင်ပြည်သူ့ဆေးရုံကြီး',
      'ဇာနည်ဘွား': 'ဇာနည်ဘွားဆေးရုံ',
      'တော်ဝင်': 'တော်ဝင်ဆေးရုံ',
      'ရတနာမွန်': 'ရတနာမွန်ဆေးရုံ',
      'ရွှေလမင်း': 'ရွှေလမင်းဆေးရုံ',
      'အေးသန္တာ': 'အေးသန္တာဆေးရုံ',
    };
    shortToFull.forEach((short, full) {
      expect(HospitalField.matching(short), [full], reason: short);
    });
  });

  test('an empty box offers the whole list; an unknown name offers nothing',
      () {
    expect(HospitalField.matching(''), hospitalNames);
    expect(HospitalField.matching('  '), hospitalNames);
    expect(HospitalField.matching('ဘားအံ'), isEmpty);
  });
}

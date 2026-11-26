String arabicYemeniRiyalAmountWords(num amount) {
  final roundedAmount = amount.round();
  if (roundedAmount == 1) return 'ريال يمني واحد';
  if (roundedAmount == 2) return 'ريالان يمنيان';
  if (roundedAmount < 0) {
    return 'سالب ${_arabicIntegerWords(-roundedAmount)} ريال يمني';
  }
  return '${_arabicIntegerWords(roundedAmount)} ريال يمني';
}

String _arabicIntegerWords(int value) {
  if (value == 0) return 'صفر';

  final parts = <String>[];
  var remainder = value;

  final billions = remainder ~/ 1000000000;
  if (billions > 0) {
    parts.add(_arabicScaleWords(
      billions,
      singular: 'مليار',
      dual: 'ملياران',
      plural: 'مليارات',
    ));
    remainder %= 1000000000;
  }

  final millions = remainder ~/ 1000000;
  if (millions > 0) {
    parts.add(_arabicScaleWords(
      millions,
      singular: 'مليون',
      dual: 'مليونان',
      plural: 'ملايين',
    ));
    remainder %= 1000000;
  }

  final thousands = remainder ~/ 1000;
  if (thousands > 0) {
    parts.add(_arabicScaleWords(
      thousands,
      singular: 'ألف',
      dual: 'ألفان',
      plural: 'آلاف',
    ));
    remainder %= 1000;
  }

  if (remainder > 0) parts.add(_arabicUnder1000(remainder));
  return parts.join(' و ');
}

String _arabicScaleWords(
  int value, {
  required String singular,
  required String dual,
  required String plural,
}) {
  if (value == 1) return singular;
  if (value == 2) return dual;
  if (value <= 10) return '${_arabicUnder1000(value)} $plural';
  return '${_arabicIntegerWords(value)} $singular';
}

String _arabicUnder1000(int value) {
  const units = [
    '',
    'واحد',
    'اثنان',
    'ثلاثة',
    'أربعة',
    'خمسة',
    'ستة',
    'سبعة',
    'ثمانية',
    'تسعة',
  ];
  const teens = [
    'عشرة',
    'أحد عشر',
    'اثنا عشر',
    'ثلاثة عشر',
    'أربعة عشر',
    'خمسة عشر',
    'ستة عشر',
    'سبعة عشر',
    'ثمانية عشر',
    'تسعة عشر',
  ];
  const tens = {
    2: 'عشرون',
    3: 'ثلاثون',
    4: 'أربعون',
    5: 'خمسون',
    6: 'ستون',
    7: 'سبعون',
    8: 'ثمانون',
    9: 'تسعون',
  };
  const hundreds = {
    1: 'مائة',
    2: 'مائتان',
    3: 'ثلاثمائة',
    4: 'أربعمائة',
    5: 'خمسمائة',
    6: 'ستمائة',
    7: 'سبعمائة',
    8: 'ثمانمائة',
    9: 'تسعمائة',
  };

  final parts = <String>[];
  final hundredCount = value ~/ 100;
  var remainder = value % 100;
  if (hundredCount > 0) parts.add(hundreds[hundredCount]!);

  if (remainder >= 10 && remainder < 20) {
    parts.add(teens[remainder - 10]);
  } else if (remainder >= 20) {
    final unit = remainder % 10;
    final ten = remainder ~/ 10;
    if (unit > 0) parts.add(units[unit]);
    parts.add(tens[ten]!);
  } else if (remainder > 0) {
    parts.add(units[remainder]);
  }

  return parts.join(' و ');
}

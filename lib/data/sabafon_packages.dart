class SabafonInstantOffer {
  final String num;
  final String category;
  final int price;
  final String days;
  final String unit;
  final String validity;

  const SabafonInstantOffer({
    required this.num,
    required this.category,
    required this.price,
    required this.days,
    required this.unit,
    required this.validity,
  });
}

const List<SabafonInstantOffer> kSabafonNorthInstantOffers = [
  SabafonInstantOffer(num: '22.5', category: '22.5', price: 273, days: '5', unit: 'أيام', validity: '5 أيام'),
  SabafonInstantOffer(num: '40', category: '40', price: 484, days: '8', unit: 'أيام', validity: '8 أيام'),
  SabafonInstantOffer(num: '45', category: '45', price: 545, days: '8', unit: 'أيام', validity: '8 أيام'),
  SabafonInstantOffer(num: '60', category: '60', price: 726, days: '14', unit: 'يوم', validity: '14 يوم'),
  SabafonInstantOffer(num: '85', category: '85', price: 1029, days: '40', unit: 'يوم', validity: '40 يوم'),
  SabafonInstantOffer(num: '100', category: '100', price: 1210, days: '50', unit: 'يوم', validity: '50 يوم'),
  SabafonInstantOffer(num: '125', category: '125', price: 1513, days: '60', unit: 'يوم', validity: '60 يوم'),
  SabafonInstantOffer(num: '150', category: '150', price: 1815, days: '60', unit: 'يوم', validity: '60 يوم'),
  SabafonInstantOffer(num: '209', category: '209', price: 2529, days: '180', unit: 'يوم', validity: '180 يوم'),
  SabafonInstantOffer(num: '300', category: '300', price: 3630, days: '365', unit: 'يوم', validity: '365 يوم'),
  SabafonInstantOffer(num: '505', category: '505', price: 6111, days: '365', unit: 'يوم', validity: '365 يوم'),
  SabafonInstantOffer(num: '1270', category: '1270', price: 15367, days: '365', unit: 'يوم', validity: '365 يوم'),
];

const List<SabafonInstantOffer> kSabafonSouthInstantOffers = [
  SabafonInstantOffer(num: '600', category: '600', price: 960, days: '7', unit: 'أيام', validity: '7 أيام'),
  SabafonInstantOffer(num: '1000', category: '1000', price: 1600, days: '15', unit: 'يوم', validity: '15 يوم'),
  SabafonInstantOffer(num: '1650', category: '1650', price: 2640, days: '30', unit: 'يوم', validity: '30 يوم'),
  SabafonInstantOffer(num: '2500', category: '2500', price: 4000, days: '45', unit: 'يوم', validity: '45 يوم'),
  SabafonInstantOffer(num: '5000', category: '5000', price: 8000, days: '100', unit: 'يوم', validity: '100 يوم'),
  SabafonInstantOffer(num: '10000', category: '10000', price: 16000, days: '220', unit: 'يوم', validity: '220 يوم'),
];

class SabafonPackageOffer {
  final String offerId;
  final String offerName;
  final int price;
  final String data;
  final String minutes;
  final String sms;
  final String validity;
  final String packageCode;

  const SabafonPackageOffer({
    required this.offerId,
    required this.offerName,
    required this.price,
    this.data = '-',
    this.minutes = '-',
    this.sms = '-',
    this.validity = '',
    required this.packageCode,
  });

  Map<String, dynamic> toMap(String badge, {bool isPostpaid = false}) {
    return {
      'code': packageCode,
      'title': offerName,
      'subtitle': isPostpaid ? 'فاتورة - سبأفون' : 'دفع مسبق - سبأفون',
      'price': price,
      'minutes': (minutes != '-' && !minutes.contains('دقيقة'))
          ? '$minutes دقيقة'
          : minutes,
      'sms': (sms != '-' && !sms.contains('رسالة')) ? '$sms رسالة' : sms,
      'data': data,
      'validity': validity,
      'networkGen': badge,
      'packageid': packageCode,
      'num': packageCode,
    };
  }
}

class SabafonPackageCategory {
  final String id;
  final String title;
  final String badge;
  final String imageAsset;
  final List<SabafonPackageOffer> offers;

  const SabafonPackageCategory({
    required this.id,
    required this.title,
    required this.badge,
    required this.imageAsset,
    required this.offers,
  });
}

const List<SabafonPackageCategory> kSabafonCategories = [
  SabafonPackageCategory(
    id: 'south_internet',
    title: 'قريباً باقات سبأفون',
    badge: 'سبأفون',
    imageAsset: 'assets/images/spfoon.png',
    offers: [
  
    ],
  ),

  SabafonPackageCategory(
    id: 'south_aman',
    title: 'امان جنوب',
    badge: 'سبأفون',
    imageAsset: 'assets/images/spfoon.png',
    offers: [
      SabafonPackageOffer(
        offerId: 'saba_aman_weekly',
        offerName: 'باقة امان الاسبوعية',
        price: 960,
        data: '-',
        minutes: '400 دقيقة',
        sms: '1000 رسالة',
        validity: '30 يوم',
        packageCode: '',
      ),
    ],
  ),
];

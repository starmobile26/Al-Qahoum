class WhyPackageOffer {
  final String offerName;
  final int price;
  final String data;
  final String validity;
  final String packageid;
  final String num;
  final String sms;
  final String minutes;

  const WhyPackageOffer({
    required this.offerName,
    required this.price,
    required this.data,
    required this.validity,
    required this.packageid,
    required this.num,
    required this.sms,
    required this.minutes,
  });

  Map<String, dynamic> toMap(String badge) {
    return {
      'code': packageid,
      'title': offerName,
      'subtitle': 'باقات كرم - واي',
      'price': price,
      'minutes': (minutes != '-' && !minutes.contains('دقيقة'))
          ? '$minutes دقيقة'
          : minutes,
      'sms': (sms != '-' && !sms.contains('رسالة')) ? '$sms رسالة' : sms,
      'data': data,
      'validity': validity,
      'networkGen': badge,
      'packageid': packageid,
      'num': num,
    };
  }
}

class WhyPackageCategory {
  final String id;
  final String title;
  final String badge;
  final String imageAsset;
  final List<WhyPackageOffer> offers;

  const WhyPackageCategory({
    required this.id,
    required this.title,
    required this.badge,
    required this.imageAsset,
    required this.offers,
  });
}

class WhyVoucherItem {
  final int denomination;
  final int price;
  final String duration;
  final String? numParam;

  const WhyVoucherItem({
    required this.denomination,
    required this.price,
    required this.duration,
    this.numParam,
  });
}

const List<WhyVoucherItem> kWhyVouchers = [
  WhyVoucherItem(
    denomination: 180,
    price: 218,
    duration: 'صلاحية 3 أيام',
    numParam: '180',
  ),
  WhyVoucherItem(
    denomination: 500,
    price: 605,
    duration: 'صلاحية 14 يوم',
    numParam: '500',
  ),
  WhyVoucherItem(
    denomination: 900,
    price: 1089,
    duration: 'صلاحية 30 يوم',
    numParam: '900',
  ),
  WhyVoucherItem(
    denomination: 2000,
    price: 2420,
    duration: 'صلاحية 4 أشهر',
    numParam: '2000',
  ),
  WhyVoucherItem(
    denomination: 6000,
    price: 7260,
    duration: 'غير محدد',
    numParam: '6000',
  ),
  WhyVoucherItem(
    denomination: 10000,
    price: 12100,
    duration: 'غير محدد',
    numParam: '10000',
  ),
  WhyVoucherItem(
    denomination: 12000,
    price: 14520,
    duration: 'غير محدد',
    numParam: '12000',
  ),
];

const List<WhyPackageOffer> kWhyKaramOffers = [
  WhyPackageOffer(
    offerName: 'باقة كرم 250',
    price: 250,
    data: '100MB',
    validity: '7 أيام',
    packageid: '91',
    num: '250',
    sms: '10',
    minutes: '20',
  ),
  WhyPackageOffer(
    offerName: 'باقة كرم 500',
    price: 500,
    data: '250MB',
    validity: '30 يوم',
    packageid: '92',
    num: '500',
    sms: '50',
    minutes: '50',
  ),
  WhyPackageOffer(
    offerName: 'باقة كرم 900',
    price: 900,
    data: '500MB',
    validity: '45 يوم',
    packageid: '93',
    num: '900',
    sms: '100',
    minutes: '100',
  ),
  WhyPackageOffer(
    offerName: 'باقة كرم 2000',
    price: 2000,
    data: '1GB',
    validity: '60 يوم',
    packageid: '94',
    num: '2000',
    sms: '500',
    minutes: '200',
  ),
];

const List<WhyPackageCategory> kWhyCategories = [
  WhyPackageCategory(
    id: 'karam',
    title: 'باقات كرم',
    badge: 'واي',
    imageAsset: 'assets/images/Wahi.png',
    offers: kWhyKaramOffers,
  ),
];

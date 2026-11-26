class YouPackageOffer {
  final String offerId;
  final String offerName;
  final int price;
  final String data;
  final String minutes;
  final String sms;
  final String validity;
  final String offertype;

  const YouPackageOffer({
    required this.offerId,
    required this.offerName,
    required this.price,
    this.data = '-',
    this.minutes = '-',
    this.sms = '-',
    this.validity = '',
    required this.offertype,
  });

  Map<String, dynamic> toMap(String badge, {bool isPostpaid = false}) {
    return {
      'code': offertype,
      'title': offerName,
      'subtitle': isPostpaid ? 'فاتورة - شريحة' : 'دفع مسبق - شريحة',
      'price': price,
      'minutes': (minutes != '-' && !minutes.contains('دقيقة'))
          ? '$minutes دقيقة'
          : minutes,
      'sms': (sms != '-' && !sms.contains('رسالة')) ? '$sms رسالة' : sms,
      'data': data,
      'validity': validity,
      'networkGen': badge,
    };
  }
}

class YouPackageCategory {
  final String id;
  final String title;
  final String badge;
  final String imageAsset;
  final List<YouPackageOffer> offers;

  const YouPackageCategory({
    required this.id,
    required this.title,
    required this.badge,
    required this.imageAsset,
    required this.offers,
  });
}

class YouVoucherItem {
  final int denomination;
  final int price;
  final String duration;
  final String numCode;

  const YouVoucherItem({
    required this.denomination,
    required this.price,
    required this.duration,
    required this.numCode,
  });
}

const List<YouVoucherItem> kYouVouchers = [
  YouVoucherItem(denomination: 410, price: 496, duration: '7 ايام', numCode: '4'),
  YouVoucherItem(denomination: 830, price: 1004, duration: '30 يوم', numCode: '6'),
  YouVoucherItem(denomination: 1000, price: 1210, duration: '30 يوم', numCode: '11'),
  YouVoucherItem(denomination: 1250, price: 1513, duration: '40 يوم', numCode: '7'),
  YouVoucherItem(denomination: 2500, price: 3025, duration: '60 يوم', numCode: '8'),
  YouVoucherItem(denomination: 5000, price: 6050, duration: '90 يوم', numCode: '9'),
  YouVoucherItem(denomination: 7500, price: 9075, duration: '90 يوم', numCode: '10'),
];

const List<YouPackageCategory> kYouCategories = [
  YouPackageCategory(
    id: 'unified',
    title: 'باقات الربط الموحد',
    badge: 'YOU',
    imageAsset: 'assets/images/you.png',
    offers: [
      YouPackageOffer(
        offerId: 'unified_300',
        offerName: 'باقة السعر الموحد 300',
        price: 2904,
        data: '500MB',
        minutes: '300',
        sms: '300',
        validity: 'شهر',
        offertype: 'Sawa_300_PRE',
      ),
      YouPackageOffer(
        offerId: 'unified_4gb',
        offerName: 'باقة السعر الموحد 4 جيجا فورجي',
        price: 2904,
        data: '4GB',
        minutes: '300',
        sms: '200',
        validity: 'شهر',
        offertype: 'Mix_4GB_4G_PRE',
      ),
      YouPackageOffer(
        offerId: '4g_5gb',
        offerName: 'باقة فورجي 5 قيقا',
        price: 5445,
        data: '5GB',
        validity: 'شهر',
        offertype: 'Mix_5Giga_4G_PRE',
      ),
      YouPackageOffer(
        offerId: 'smart_4g_weekly',
        offerName: 'باقة سمارت فورجي الاسبوعية',
        price: 2251,
        data: '4GB',
        validity: 'اسبوع',
        offertype: 'Smart4Giga_4G_PRE',
      ),
      YouPackageOffer(
        offerId: 'waffer_plus_10gb',
        offerName: 'باقة وفر بلس 10 جيجا',
        price: 2500,
        data: '10GB',
        validity: 'شهر',
        offertype: 'WafferPlus10_4G_PRE',
      ),
      YouPackageOffer(
        offerId: 'sawa_mix',
        offerName: 'سوا مكس 1200',
        price: 4901,
        data: '1GB',
        minutes: '1200',
        sms: '800',
        validity: 'شهر',
        offertype: 'Mix_5000_PRE',
      ),
      YouPackageOffer(
        offerId: '4g_mix_12gb',
        offerName: 'فورجي مكس 12جيجا',
        price: 9874,
        data: '12GB',
        minutes: '600',
        sms: '200',
        validity: 'شهر',
        offertype: 'Mix_12Giga_4G_PRE',
      ),
      YouPackageOffer(
        offerId: 'smart_4g_15gb',
        offerName: 'سمارت فورجي 15 جيجا',
        price: 12705,
        data: '15GB',
        minutes: '-',
        sms: '-',
        validity: 'شهر',
        offertype: 'Smart15Giga_4G_PRE',
      ),
      YouPackageOffer(
        offerId: 'smart_daily',
        offerName: 'باقة سمارت اليومية',
        price: 1815,
        data: '3GB',
        validity: 'شهر',
        offertype: 'Smart3Giga_3G_PRE',
      ),
    ],
  ),
];

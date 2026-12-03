import 'package:myapp/services/app_config_service.dart';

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

const List<WhyVoucherItem> kWhyVouchers = [];
const List<WhyPackageOffer> kWhyKaramOffers = [];
const List<WhyPackageCategory> kWhyCategories = [];

List<WhyPackageCategory> getDynamicWhyCategories() {
  final raw = AppConfigService.instance.getCatalogSection('why', 'categories');
  final out = <WhyPackageCategory>[];
  for (final cat in raw) {
    final rawOffers = cat['offers'];
    final offers = <WhyPackageOffer>[];
    if (rawOffers is List) {
      for (final o in rawOffers) {
        if (o is Map) {
          final code =
              (o['packageid'] ?? o['code'] ?? o['offerId'] ?? '').toString();
          offers.add(WhyPackageOffer(
            offerName: (o['offerName'] ?? o['name'] ?? '').toString(),
            price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
            data: (o['data'] ?? '-').toString(),
            validity: (o['validity'] ?? '').toString(),
            packageid: code,
            num: (o['num'] ?? code).toString(),
            sms: (o['sms'] ?? '-').toString(),
            minutes: (o['minutes'] ?? '-').toString(),
          ));
        }
      }
    }
    final rawIcon = (cat['iconUrl'] ?? '').toString().trim();
    final rawAsset = (cat['imageAsset'] ?? '').toString().trim();
    final resolvedIcon = rawIcon.isNotEmpty
        ? rawIcon
        : (rawAsset.isNotEmpty ? rawAsset : 'assets/images/Wahi.png');
    out.add(WhyPackageCategory(
      id: (cat['id'] ?? cat['title'] ?? '').toString(),
      title: (cat['title'] ?? '').toString(),
      badge: (cat['badge'] ?? 'واي').toString(),
      imageAsset: resolvedIcon,
      offers: offers,
    ));
  }
  return out;
}

import 'package:myapp/services/app_config_service.dart';

class YmPackageOffer {
  final String offerId;
  final String offerName;
  final int price;
  final String data;
  final String minutes;
  final String sms;
  final String validity;
  final String offertype;

  const YmPackageOffer({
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

class YmPackageCategory {
  final String id;
  final String title;
  final String badge;
  final String imageAsset;
  final List<YmPackageOffer> offers;

  const YmPackageCategory({
    required this.id,
    required this.title,
    required this.badge,
    required this.imageAsset,
    required this.offers,
  });
}

const List<YmPackageCategory> kYmPrepaidCategories = [];
const List<YmPackageCategory> kYmPostpaidCategories = [];

List<YmPackageCategory> _parseYmCategories(List<Map<String, dynamic>> raw) {
  final out = <YmPackageCategory>[];
  for (final cat in raw) {
    final rawOffers = cat['offers'];
    final offers = <YmPackageOffer>[];
    if (rawOffers is List) {
      for (final o in rawOffers) {
        if (o is Map) {
          offers.add(YmPackageOffer(
            offerId: (o['offerId'] ?? o['code'] ?? '').toString(),
            offerName: (o['offerName'] ?? o['name'] ?? '').toString(),
            price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
            data: (o['data'] ?? '-').toString(),
            minutes: (o['minutes'] ?? '-').toString(),
            sms: (o['sms'] ?? '-').toString(),
            validity: (o['validity'] ?? '').toString(),
            offertype:
                (o['offertype'] ?? o['code'] ?? o['offerId'] ?? '').toString(),
          ));
        }
      }
    }
    final rawIcon = (cat['iconUrl'] ?? '').toString().trim();
    final rawAsset = (cat['imageAsset'] ?? '').toString().trim();
    final resolvedIcon = rawIcon.isNotEmpty
        ? rawIcon
        : (rawAsset.isNotEmpty ? rawAsset : 'assets/images/mobel.png');
    out.add(YmPackageCategory(
      id: (cat['id'] ?? cat['title'] ?? '').toString(),
      title: (cat['title'] ?? '').toString(),
      badge: (cat['badge'] ?? 'يمن موبايل').toString(),
      imageAsset: resolvedIcon,
      offers: offers,
    ));
  }
  return out;
}

List<YmPackageCategory> getDynamicYmPrepaidCategories() {
  final raw =
      AppConfigService.instance.getCatalogSection('yemen_mobile', 'categories');
  return _parseYmCategories(raw);
}

List<YmPackageCategory> getDynamicYmPostpaidCategories() {
  final raw = AppConfigService.instance
      .getCatalogSection('yemen_mobile', 'postpaid_categories');
  return _parseYmCategories(raw);
}

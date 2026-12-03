import 'package:myapp/services/app_config_service.dart';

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

const List<SabafonInstantOffer> kSabafonNorthInstantOffers = [];
const List<SabafonInstantOffer> kSabafonSouthInstantOffers = [];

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

const List<SabafonPackageCategory> kSabafonCategories = [];

List<SabafonInstantOffer> _parseSabafonInstant(List<Map<String, dynamic>> raw) {
  return raw.map((o) {
    final days = (o['days'] ?? o['validity'] ?? '').toString();
    return SabafonInstantOffer(
      num: (o['num'] ?? o['code'] ?? '').toString(),
      category: (o['category'] ?? o['name'] ?? o['num'] ?? '').toString(),
      price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
      days: days,
      unit: (o['unit'] ?? 'يوم').toString(),
      validity: (o['validity'] ?? days).toString(),
    );
  }).toList();
}

List<SabafonInstantOffer> getDynamicSabafonNorthInstantOffers() {
  final raw =
      AppConfigService.instance.getCatalogSection('sabafon', 'north_fawry');
  return _parseSabafonInstant(raw);
}

List<SabafonInstantOffer> getDynamicSabafonSouthInstantOffers() {
  final raw =
      AppConfigService.instance.getCatalogSection('sabafon', 'south_fawry');
  return _parseSabafonInstant(raw);
}

List<SabafonPackageCategory> getDynamicSabafonCategories() {
  final raw =
      AppConfigService.instance.getCatalogSection('sabafon', 'categories');
  final out = <SabafonPackageCategory>[];
  for (final cat in raw) {
    final rawOffers = cat['offers'];
    final offers = <SabafonPackageOffer>[];
    if (rawOffers is List) {
      for (final o in rawOffers) {
        if (o is Map) {
          offers.add(SabafonPackageOffer(
            offerId: (o['offerId'] ?? o['code'] ?? '').toString(),
            offerName: (o['offerName'] ?? o['name'] ?? '').toString(),
            price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
            data: (o['data'] ?? '-').toString(),
            minutes: (o['minutes'] ?? '-').toString(),
            sms: (o['sms'] ?? '-').toString(),
            validity: (o['validity'] ?? '').toString(),
            packageCode: (o['packageCode'] ?? o['code'] ?? '').toString(),
          ));
        }
      }
    }
    final rawIcon = (cat['iconUrl'] ?? '').toString().trim();
    final rawAsset = (cat['imageAsset'] ?? '').toString().trim();
    final resolvedIcon = rawIcon.isNotEmpty
        ? rawIcon
        : (rawAsset.isNotEmpty ? rawAsset : 'assets/images/spfoon.png');
    out.add(SabafonPackageCategory(
      id: (cat['id'] ?? cat['title'] ?? '').toString(),
      title: (cat['title'] ?? '').toString(),
      badge: (cat['badge'] ?? 'سبأفون').toString(),
      imageAsset: resolvedIcon,
      offers: offers,
    ));
  }
  return out;
}

import 'package:myapp/services/app_config_service.dart';

class AdenNetOffer {
  final String offerId;
  final String offerName;
  final int price;
  final String data;
  final String validity;
  final String num;

  const AdenNetOffer({
    required this.offerId,
    required this.offerName,
    required this.price,
    required this.data,
    required this.validity,
    required this.num,
  });
}

const List<AdenNetOffer> kAdenNetOffers = [];

List<AdenNetOffer> getDynamicAdenNetOffers() {
  final raw = AppConfigService.instance.getCatalogSection('aden_net', 'offers');
  return raw.map((o) {
    final code = (o['offerId'] ?? o['code'] ?? '').toString();
    return AdenNetOffer(
      offerId: code,
      offerName: (o['offerName'] ?? o['name'] ?? '').toString(),
      price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
      data: (o['data'] ?? '-').toString(),
      validity: (o['validity'] ?? 'شهر').toString(),
      num: (o['num'] ?? o['price'] ?? code).toString(),
    );
  }).toList();
}

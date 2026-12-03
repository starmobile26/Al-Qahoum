import 'package:myapp/services/app_config_service.dart';

class Yemen4GOffer {
  final String offerId;
  final String offerName;
  final int price;
  final String data;
  final String validity;
  final String offertype;

  const Yemen4GOffer({
    required this.offerId,
    required this.offerName,
    required this.price,
    required this.data,
    required this.validity,
    required this.offertype,
  });
}

const List<Yemen4GOffer> kYemen4GOffers = [];

List<Yemen4GOffer> getDynamicYemen4GOffers() {
  final raw = AppConfigService.instance.getCatalogSection('yemen_4g', 'offers');
  return raw.map((o) {
    final code = (o['offerId'] ?? o['code'] ?? '').toString();
    return Yemen4GOffer(
      offerId: code,
      offerName: (o['offerName'] ?? o['name'] ?? '').toString(),
      price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
      data: (o['data'] ?? '-').toString(),
      validity: (o['validity'] ?? 'شهر').toString(),
      offertype: (o['offertype'] ?? code).toString(),
    );
  }).toList();
}

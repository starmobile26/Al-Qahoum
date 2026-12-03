import 'package:myapp/services/app_config_service.dart';

class InternetPackageCategory {
  final String title;
  final List<InternetPackageItem> items;

  const InternetPackageCategory({
    required this.title,
    required this.items,
  });
}

class InternetPackageItem {
  final String name;
  final int price;

  const InternetPackageItem({
    required this.name,
    required this.price,
  });
}

const List<InternetPackageCategory> kInternetPackageCategories = [];

List<InternetPackageCategory> getDynamicInternetPackageCategories() {
  final raw =
      AppConfigService.instance.getCatalogSection('internet', 'categories');
  final out = <InternetPackageCategory>[];
  for (final cat in raw) {
    final rawItems = cat['offers'] ?? cat['items'];
    final items = <InternetPackageItem>[];
    if (rawItems is List) {
      for (final o in rawItems) {
        if (o is Map) {
          items.add(InternetPackageItem(
            name: (o['name'] ?? o['offerName'] ?? '').toString(),
            price: int.tryParse((o['price'] ?? '0').toString()) ?? 0,
          ));
        }
      }
    }
    out.add(InternetPackageCategory(
      title: (cat['title'] ?? '').toString(),
      items: items,
    ));
  }
  return out;
}

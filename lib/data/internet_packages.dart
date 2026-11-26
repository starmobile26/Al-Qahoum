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

const List<InternetPackageCategory> kInternetPackageCategories = [
  InternetPackageCategory(
    title: "1 ميجا",
    items: [
      InternetPackageItem(name: "10GB", price: 1575),
      InternetPackageItem(name: "24GB", price: 3150),
      InternetPackageItem(name: "100GB", price: 10500),
    ],
  ),
  InternetPackageCategory(
    title: "2 ميجا",
    items: [
      InternetPackageItem(name: "24GB", price: 2520),
      InternetPackageItem(name: "50GB", price: 4725),
      InternetPackageItem(name: "188GB", price: 15750),
    ],
  ),
  InternetPackageCategory(
    title: "4 ميجا",
    items: [
      InternetPackageItem(name: "66GB", price: 6930),
      InternetPackageItem(name: "280GB", price: 26250),
      InternetPackageItem(name: "480GB", price: 39900),
    ],
  ),
  InternetPackageCategory(
    title: "8 ميجا",
    items: [
      InternetPackageItem(name: "120GB", price: 12600),
      InternetPackageItem(name: "420GB", price: 39375),
      InternetPackageItem(name: "720GB", price: 59850),
    ],
  ),
];

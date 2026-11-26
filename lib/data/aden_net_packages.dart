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

const List<AdenNetOffer> kAdenNetOffers = [
  AdenNetOffer(
    offerId: '20gb',
    offerName: 'عدن نت 20 جيجا',
    price: 3000,
    data: '20 GB',
    validity: 'شهر',
    num: '3000',
  ),
  AdenNetOffer(
    offerId: '40gb',
    offerName: 'عدن نت 40 جيجا',
    price: 6000,
    data: '40 GB',
    validity: 'شهر',
    num: '6000',
  ),
  AdenNetOffer(
    offerId: '60gb',
    offerName: 'عدن نت 60 جيجا',
    price: 9000,
    data: '60 GB',
    validity: 'شهر',
    num: '9000',
  ),
  AdenNetOffer(
    offerId: '80gb',
    offerName: 'عدن نت 80 جيجا',
    price: 12000,
    data: '80 GB',
    validity: 'شهر',
    num: '12000',
  ),
  AdenNetOffer(
    offerId: '120gb',
    offerName: 'عدن نت 120 جيجا (تجارية)',
    price: 30000,
    data: '120 GB',
    validity: 'شهر',
    num: '30000',
  ),
];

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

const List<Yemen4GOffer> kYemen4GOffers = [
  Yemen4GOffer(
    offerId: '4g_15gb',
    offerName: 'يمن فورجي 15 جيجا',
    price: 2400,
    data: '15 GB',
    validity: 'شهر',
    offertype: '4G_15GB',
  ),
  Yemen4GOffer(
    offerId: '4g_25gb',
    offerName: 'يمن فورجي 25 جيجا',
    price: 4000,
    data: '25 GB',
    validity: 'شهر',
    offertype: '4G_25GB',
  ),
  Yemen4GOffer(
    offerId: '4g_60gb',
    offerName: 'يمن فورجي 60 جيجا',
    price: 8000,
    data: '60 GB',
    validity: 'شهر',
    offertype: '4G_60GB',
  ),
  Yemen4GOffer(
    offerId: '4g_130gb',
    offerName: 'يمن فورجي 130 جيجا',
    price: 16000,
    data: '130 GB',
    validity: 'شهر',
    offertype: '4G_130GB',
  ),
  Yemen4GOffer(
    offerId: '4g_250gb',
    offerName: 'يمن فورجي 250 جيجا',
    price: 26000,
    data: '250 GB',
    validity: 'شهر',
    offertype: '4G_250GB',
  ),
  Yemen4GOffer(
    offerId: '4g_500gb',
    offerName: 'يمن فورجي 500 جيجا',
    price: 46000,
    data: '500 GB',
    validity: 'شهر',
    offertype: '4G_500GB',
  ),
];

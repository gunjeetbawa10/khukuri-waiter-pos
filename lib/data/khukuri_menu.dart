import 'package:waiter_pos/models/alcohol.dart';
import 'package:waiter_pos/models/menu.dart';

/// Khukuri Bar drinks card, plus Jack Daniel's so a 1L delivery can be sold
/// by the 175ml glass, the 250ml glass, and the bottle.
final List<MenuItem> khukuriMenu = [
  _houseWine('menu-malbec', 'Malbec', 'Red wine', malbecBarcode),
  _houseWine('menu-shiraz', 'Shiraz', 'Red wine', '5011000000002'),
  _houseWine('menu-guvnor-red', 'The Guvnor Red', 'Red wine', '5011000000003'),
  _glass(
    id: 'menu-amarone',
    name: 'Amarone',
    category: 'Red wine',
    barcode: '5011000000004',
    bottle: 2450,
  ),
  _glass(
    id: 'menu-italy-premium',
    name: 'Italy premium bottle selection',
    category: 'Red wine',
    barcode: '5011000000005',
    bottle: 6500,
  ),
  _houseWine(
    'menu-sauvignon',
    'Sauvignon Blanc',
    'White wine',
    '5011000000006',
  ),
  _houseWine('menu-pinot', 'Pinot Grigio', 'White wine', '5011000000007'),
  _houseWine(
    'menu-guvnor-white',
    'The Guvnor White',
    'White wine',
    '5011000000008',
  ),
  _glass(
    id: 'menu-chablis',
    name: 'Chablis',
    category: 'White wine',
    barcode: '5011000000009',
    bottle: 2495,
  ),
  _glass(
    id: 'menu-france-premium',
    name: 'France premium bottle selection',
    category: 'White wine',
    barcode: '5011000000010',
    bottle: 6995,
  ),
  _houseWine('menu-zinfandel', 'White Zinfandel', 'Rosé wine', '5011000000011'),
  _glass(
    id: 'menu-guvnor-rose',
    name: 'The Guvnor Rosé',
    category: 'Rosé wine',
    barcode: '5011000000012',
    ml175: 550,
    bottle: 2450,
  ),
  MenuItem(
    id: 'menu-prosecco',
    name: 'Prosecco 200ml',
    category: 'Champagne & sparkling',
    pricePence: 675,
    pourMl: 200,
    stockBarcode: proseccoCanBarcode,
  ),
  MenuItem(
    id: 'menu-moet',
    name: 'Moët & Chandon',
    category: 'Champagne & sparkling',
    pricePence: 7995,
    pourMl: 750,
    stockBarcode: '5011000000014',
  ),
  _each('menu-cobra', 'Cobra', 'Beers & ciders', 610),
  _each('menu-peroni', 'Peroni', 'Beers & ciders', 610),
  _each('menu-madri', 'Madri', 'Beers & ciders', 610),
  _each('menu-john-smiths', "John Smith's bitter", 'Beers & ciders', 475),
  _each('menu-becks-blue', "Beck's Blue", 'Beers & ciders', 395),
  _each('menu-magners', 'Magners Original', 'Beers & ciders', 595),
  _each('menu-kopparberg', 'Kopparberg', 'Beers & ciders', 610),
  _each('menu-kopparberg-zero', 'Kopparberg 0.0%', 'Beers & ciders', 595),
  _spirit('menu-absolut', 'Absolut Vodka', '5011000000021', 350, 695),
  _spirit('menu-bombay', 'Bombay Sapphire', bombayBarcode, 350, 695),
  _spirit('menu-pink-gin', 'Pink Gin', '5011000000023', 350, 695),
  _spirit('menu-house-whiskey', 'House whiskey', '5011000000024', 350, 695),
  _glass(
    id: 'menu-jack-daniels',
    name: "Jack Daniel's",
    category: 'Spirits',
    barcode: jackDanielsBarcode,
    ml175: 750,
    ml250: 950,
    bottle: 3200,
    bottleMl: 1000,
  ),
  _spirit('menu-glenfiddich', 'Glenfiddich 12', '5011000000025', 450, 895),
  _spirit('menu-baileys', 'Baileys', '5011000000026', 350, 695),
  _spirit('menu-malibu', 'Malibu', '5011000000027', 350, 695),
  _spirit('menu-dark-rum', 'Dark Rum', '5011000000028', 350, 695),
  _spirit('menu-white-rum', 'White Rum', '5011000000029', 350, 695),
  _spirit('menu-old-monk', 'Old Monk Rum', '5011000000030', 350, 695),
  _spirit('menu-khukuri-rum', 'Khukuri Rum', '5011000000031', 350, 695),
  _each('menu-j2o-orange', 'J2O orange & passion fruit', 'Soft drinks', 350),
  _each('menu-j2o-apple', 'J2O apple & mango', 'Soft drinks', 350),
  _each('menu-pepsi', 'Pepsi / Pepsi Max / Fanta', 'Soft drinks', 350),
  _each('menu-7up', '7UP', 'Soft drinks', 350),
  _each('menu-tonic', 'Tonic / slimline tonic', 'Soft drinks', 250),
  _each('menu-soda', 'Soda water', 'Soft drinks', 150),
  _each('menu-juice', 'Fruit juices', 'Soft drinks', 250),
  _each('menu-sparkling', 'Sparkling water', 'Soft drinks', 275),
  _each('menu-still', 'Still water', 'Soft drinks', 275),
  _spirit(
    'menu-courvoisier',
    'Courvoisier VS',
    '5011000000041',
    450,
    895,
    category: 'Brandy',
  ),
  _each('menu-sweet-lassi', 'Sweet lassi', 'Lassi', 550),
  _each('menu-mango-lassi', 'Mango lassi', 'Lassi', 650),
  _each('menu-virgin-mint', 'Virgin mint', 'Mojito — alcohol-free', 650),
  _each('menu-strawberry-mojito', 'Strawberry', 'Mojito — alcohol-free', 650),
  _each('menu-cordial', 'Cordial', 'Additional', 50),
];

MenuItem _houseWine(String id, String name, String category, String barcode) {
  return _glass(
    id: id,
    name: name,
    category: category,
    barcode: barcode,
    ml175: 550,
    ml250: 675,
    bottle: 1795,
  );
}

MenuItem _glass({
  required String id,
  required String name,
  required String category,
  required String barcode,
  int? ml175,
  int? ml250,
  int? bottle,
  int bottleMl = 750,
}) {
  final servings = <MenuServing>[
    if (ml175 != null)
      MenuServing(label: '175ml', pricePence: ml175, pourMl: 175),
    if (ml250 != null)
      MenuServing(label: '250ml', pricePence: ml250, pourMl: 250),
    if (bottle != null)
      MenuServing(label: 'Bottle', pricePence: bottle, pourMl: bottleMl),
  ];
  return MenuItem(
    id: id,
    name: name,
    category: category,
    pricePence: servings.first.pricePence,
    servings: servings,
    stockBarcode: barcode,
  );
}

MenuItem _spirit(
  String id,
  String name,
  String barcode,
  int ml25,
  int ml50, {
  String category = 'Spirits',
}) {
  return MenuItem(
    id: id,
    name: name,
    category: category,
    pricePence: ml25,
    stockBarcode: barcode,
    servings: [
      MenuServing(label: '25ml', pricePence: ml25, pourMl: 25),
      MenuServing(label: '50ml', pricePence: ml50, pourMl: 50),
    ],
  );
}

MenuItem _each(String id, String name, String category, int pricePence) {
  return MenuItem(
    id: id,
    name: name,
    category: category,
    pricePence: pricePence,
  );
}

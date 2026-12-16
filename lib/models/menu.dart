class MenuServing {
  const MenuServing({
    required this.label,
    required this.pricePence,
    this.pourMl = 0,
  });

  final String label;
  final int pricePence;
  final int pourMl;

  MenuServing copyWith({int? pricePence}) {
    return MenuServing(
      label: label,
      pricePence: pricePence ?? this.pricePence,
      pourMl: pourMl,
    );
  }
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.pricePence,
    this.available = true,
    this.servings = const [],
    this.pourMl = 0,
    this.stockBarcode,
  });

  final String id;
  final String name;
  final String category;
  final int pricePence;
  final bool available;
  final List<MenuServing> servings;
  final int pourMl;
  final String? stockBarcode;

  MenuItem copyWith({
    String? name,
    int? pricePence,
    bool? available,
    List<MenuServing>? servings,
  }) {
    return MenuItem(
      id: id,
      name: name ?? this.name,
      category: category,
      pricePence: pricePence ?? this.pricePence,
      available: available ?? this.available,
      servings: servings ?? this.servings,
      pourMl: pourMl,
      stockBarcode: stockBarcode,
    );
  }
}

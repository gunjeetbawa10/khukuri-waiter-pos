import 'package:waiter_pos/models/menu.dart';

class ServeMeasure {
  const ServeMeasure(this.label, this.millilitres);

  final String label;
  final int millilitres;
}

class BottleMath {
  const BottleMath({required this.bottles, required this.totalMillilitres});

  final int bottles;
  final int totalMillilitres;

  int get millilitresPerBottle =>
      bottles <= 0 ? 0 : totalMillilitres ~/ bottles;

  int get remainderMillilitres => bottles <= 0 ? 0 : totalMillilitres % bottles;

  int servesOf(int pourMillilitres) {
    if (pourMillilitres <= 0) return 0;
    return totalMillilitres ~/ pourMillilitres;
  }
}

class AlcoholStock {
  const AlcoholStock({
    required this.id,
    required this.name,
    required this.barcode,
    required this.bottles,
    required this.receivedMillilitres,
    required this.remainingMillilitres,
    required this.lastBatchBottles,
    required this.lastBatchMillilitres,
    required this.lowMillilitres,
  });

  final String id;
  final String name;
  final String barcode;
  final int bottles;
  final int receivedMillilitres;
  final int remainingMillilitres;
  final int lastBatchBottles;
  final int lastBatchMillilitres;
  final int lowMillilitres;

  bool get isLow => remainingMillilitres <= lowMillilitres;

  BottleMath get receivedMath =>
      BottleMath(bottles: bottles, totalMillilitres: receivedMillilitres);

  BottleMath get lastBatchMath => BottleMath(
    bottles: lastBatchBottles,
    totalMillilitres: lastBatchMillilitres,
  );

  bool get mixedBottleSize {
    if (bottles <= 0 || lastBatchBottles <= 0) return false;
    return receivedMillilitres * lastBatchBottles !=
        lastBatchMillilitres * bottles;
  }

  AlcoholStock copyWith({
    String? name,
    int? bottles,
    int? receivedMillilitres,
    int? remainingMillilitres,
    int? lastBatchBottles,
    int? lastBatchMillilitres,
    int? lowMillilitres,
  }) {
    return AlcoholStock(
      id: id,
      name: name ?? this.name,
      barcode: barcode,
      bottles: bottles ?? this.bottles,
      receivedMillilitres: receivedMillilitres ?? this.receivedMillilitres,
      remainingMillilitres: remainingMillilitres ?? this.remainingMillilitres,
      lastBatchBottles: lastBatchBottles ?? this.lastBatchBottles,
      lastBatchMillilitres: lastBatchMillilitres ?? this.lastBatchMillilitres,
      lowMillilitres: lowMillilitres ?? this.lowMillilitres,
    );
  }
}

class BottleCatalogEntry {
  const BottleCatalogEntry({required this.barcode, required this.name});

  final String barcode;
  final String name;
}

const jackDanielsBarcode = '0082184091148';
const bombayBarcode = '5010000000001';
const proseccoCanBarcode = '5010000000002';
const malbecBarcode = '5011000000001';

const sampleBottles = [
  BottleCatalogEntry(barcode: jackDanielsBarcode, name: "Jack Daniel's"),
  BottleCatalogEntry(barcode: malbecBarcode, name: 'Malbec'),
  BottleCatalogEntry(barcode: bombayBarcode, name: 'Bombay Sapphire'),
  BottleCatalogEntry(barcode: proseccoCanBarcode, name: 'Prosecco 200ml'),
];

const _defaultMeasures = [ServeMeasure('25ml', 25), ServeMeasure('50ml', 50)];

String normalizeBarcode(String raw) => raw.replaceAll(RegExp(r'\s'), '');

BottleCatalogEntry? catalogByBarcode(String raw) {
  final barcode = normalizeBarcode(raw);
  for (final entry in sampleBottles) {
    if (entry.barcode == barcode) return entry;
  }
  return null;
}

List<ServeMeasure> measuresForItem(MenuItem item) {
  if (item.servings.isNotEmpty) {
    return [
      for (final serving in item.servings)
        if (serving.pourMl > 0) ServeMeasure(serving.label, serving.pourMl),
    ];
  }
  if (item.pourMl > 0) return [ServeMeasure('${item.pourMl}ml', item.pourMl)];
  return const [];
}

List<ServeMeasure> measuresForBarcode(List<MenuItem> menu, String raw) {
  final barcode = normalizeBarcode(raw);
  if (barcode.isEmpty) return const [];
  for (final item in menu) {
    if (item.stockBarcode == barcode) return measuresForItem(item);
  }
  return const [];
}

int? parseBottles(String raw) {
  final value = int.tryParse(raw.trim());
  if (value == null || value <= 0 || value > 500) return null;
  return value;
}

int? parseLitresToMillilitres(String raw) {
  final normalized = raw.trim().replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  final value = double.tryParse(normalized);
  if (value == null || value <= 0 || value > 500) return null;
  final millilitres = (value * 1000).round();
  if (millilitres <= 0) return null;
  return millilitres;
}

String countLabel(int count) => '$count ${count == 1 ? 'bottle' : 'bottles'}';

String formatLitres(int millilitres) {
  final negative = millilitres < 0;
  final litres = (negative ? -millilitres : millilitres) / 1000;
  var text = litres.toStringAsFixed(3);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return '${negative ? '-' : ''}$text L';
}

String describeEachBottle(BottleMath math, {String label = 'Each bottle'}) {
  if (math.bottles <= 0 || math.totalMillilitres <= 0) return '$label: —';
  if (math.remainderMillilitres == 0) {
    return '$label: ${formatLitres(math.millilitresPerBottle)} (${math.millilitresPerBottle} ml)';
  }
  return '$label: ${math.millilitresPerBottle} ml, with ${math.remainderMillilitres} ml left over';
}

String? menuStockNote(
  String? barcode,
  List<AlcoholStock> alcohol, {
  List<ServeMeasure> measures = const [],
}) {
  if (barcode == null) return null;
  final normalized = normalizeBarcode(barcode);
  AlcoholStock? stock;
  for (final item in alcohol) {
    if (item.barcode == normalized) {
      stock = item;
      break;
    }
  }
  if (stock == null) return 'Not in stock yet';
  final glasses = measures.where((measure) => measure.label != 'Bottle');
  final measure = glasses.isEmpty
      ? const ServeMeasure('25ml', 25)
      : glasses.reduce(
          (best, next) => next.millilitres < best.millilitres ? next : best,
        );
  final serves = stock.remainingMillilitres ~/ measure.millilitres;
  return 'On hand: ${formatLitres(stock.remainingMillilitres)} · $serves × ${measure.label}';
}

String bottlesLeftLabel(AlcoholStock stock) {
  final perBottle = stock.receivedMath.millilitresPerBottle;
  if (perBottle <= 0 || stock.remainingMillilitres <= 0) {
    return 'Bottles left: 0';
  }
  final whole = stock.remainingMillilitres ~/ perBottle;
  final extra = stock.remainingMillilitres % perBottle;
  if (extra == 0) return 'Bottles left: $whole';
  if (whole == 0) return 'Bottles left: ${formatLitres(extra)}';
  return 'Bottles left: $whole + ${formatLitres(extra)}';
}

List<String> describeDelivery(
  BottleMath math, [
  List<ServeMeasure> measures = const [],
]) {
  final pours = measures.isEmpty ? _defaultMeasures : measures;
  return [
    describeEachBottle(math),
    'This delivery: ${countLabel(math.bottles)} · ${formatLitres(math.totalMillilitres)}',
    for (final measure in pours)
      '${measure.label} serves: ${math.servesOf(measure.millilitres)}',
  ];
}

String _servesLeft(int remaining, List<ServeMeasure> measures) {
  final pours = measures.isEmpty ? _defaultMeasures : measures;
  final parts = pours.map((measure) {
    final name = measure.label == 'Bottle' ? 'bottle' : measure.label;
    return '${remaining ~/ measure.millilitres} × $name';
  });
  return 'Serves left: ${parts.join(' · ')}';
}

List<String> stockSummary(
  AlcoholStock stock, [
  List<ServeMeasure> measures = const [],
]) {
  final lines = [
    'On hand: ${formatLitres(stock.remainingMillilitres)}',
    bottlesLeftLabel(stock),
    describeEachBottle(stock.lastBatchMath),
    'Last delivery: ${countLabel(stock.lastBatchBottles)} · ${formatLitres(stock.lastBatchMillilitres)}',
    _servesLeft(stock.remainingMillilitres, measures),
  ];
  if (stock.mixedBottleSize) {
    lines.add(describeEachBottle(stock.receivedMath, label: 'Average bottle'));
  }
  return lines;
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.barcode,
    required this.name,
    required this.kind,
    required this.millilitres,
    this.bottles = 0,
    this.detail = '',
    this.quantity = 1,
  });

  final String id;
  final String barcode;
  final String name;
  final String kind;
  final int millilitres;
  final int bottles;
  final String detail;
  final int quantity;
}

class DaySheet {
  const DaySheet({required this.name, required this.lines});

  final String name;
  final List<String> lines;
}

List<DaySheet> endOfDaySheets(
  List<AlcoholStock> alcohol,
  List<StockMovement> movements,
) {
  final barcodes = <String>[];
  for (final movement in movements) {
    if (!barcodes.contains(movement.barcode)) barcodes.add(movement.barcode);
  }
  return [
    for (final barcode in barcodes)
      DaySheet(
        name: _dayName(barcode, alcohol, movements),
        lines: _dayLines(barcode, alcohol, movements),
      ),
  ];
}

String _dayName(
  String barcode,
  List<AlcoholStock> alcohol,
  List<StockMovement> movements,
) {
  for (final item in alcohol) {
    if (item.barcode == barcode) return item.name;
  }
  for (final movement in movements) {
    if (movement.barcode == barcode) return movement.name;
  }
  return barcode;
}

List<String> _dayLines(
  String barcode,
  List<AlcoholStock> alcohol,
  List<StockMovement> movements,
) {
  var receivedMl = 0;
  var receivedBottles = 0;
  var soldMl = 0;
  final sold = <String, int>{};
  final soldOrder = <String>[];
  for (final movement in movements) {
    if (movement.barcode != barcode) continue;
    if (movement.kind == 'received') {
      receivedMl += movement.millilitres;
      receivedBottles += movement.bottles;
    } else if (movement.kind == 'sold') {
      soldMl += movement.millilitres;
      _addCount(sold, soldOrder, movement.detail, movement.quantity);
    } else if (movement.kind == 'returned') {
      soldMl -= movement.millilitres;
      _addCount(sold, soldOrder, movement.detail, -movement.quantity);
    }
  }
  final parts = [
    for (final label in soldOrder)
      if ((sold[label] ?? 0) != 0) '${sold[label]} × $label',
  ];
  AlcoholStock? stock;
  for (final item in alcohol) {
    if (item.barcode == barcode) {
      stock = item;
      break;
    }
  }
  final left = stock?.remainingMillilitres ?? (receivedMl - soldMl);
  return [
    receivedBottles == 0 && receivedMl == 0
        ? 'In today: nothing yet'
        : 'In today: ${countLabel(receivedBottles)} · ${formatLitres(receivedMl)}',
    parts.isEmpty ? 'Sold: nothing yet' : 'Sold: ${parts.join(' · ')}',
    'Sold in total: ${formatLitres(soldMl)}',
    'Left in the store: ${formatLitres(left)}',
  ];
}

void _addCount(
  Map<String, int> counts,
  List<String> order,
  String label,
  int quantity,
) {
  final key = label.isEmpty ? 'serve' : label;
  if (!counts.containsKey(key)) order.add(key);
  counts[key] = (counts[key] ?? 0) + quantity;
}

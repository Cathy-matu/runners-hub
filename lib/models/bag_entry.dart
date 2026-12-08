import 'gear_item.dart';

/// One item in the shopper's bag: a [gear] product, [quantity], [selectedSize],
/// and timestamp [addedAt].
class BagEntry {
  const BagEntry({
    required this.id,
    required this.gear,
    required this.quantity,
    required this.selectedSize,
    required this.addedAt,
    this.calculatedSubtotal,
  });

  final String id;
  final GearItem gear;
  final int quantity;
  final String selectedSize;
  final DateTime addedAt;
  final int? calculatedSubtotal;

  int get subtotalKes => calculatedSubtotal ?? gear.priceKes * quantity;
  double get totalWeightGrams => gear.weightGrams * quantity;

  factory BagEntry.fromJson(Map<String, dynamic> json) {
    return BagEntry(
      id: json['id'] as String,
      gear: GearItem.fromJson(Map<String, dynamic>.from(json['gear'] as Map)),
      quantity: (json['quantity'] as num).round(),
      selectedSize: (json['selected_size'] as String?) ?? 'One Size',
      addedAt: DateTime.parse(json['added_at'] as String),
      calculatedSubtotal: (json['calculated_subtotal'] as num?)?.round(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'gear': gear.toJson(),
        'quantity': quantity,
        'selected_size': selectedSize,
        'added_at': addedAt.toIso8601String(),
        'calculated_subtotal': subtotalKes,
      };

  BagEntry copyWith({int? quantity, String? selectedSize}) => BagEntry(
        id: id,
        gear: gear,
        quantity: quantity ?? this.quantity,
        selectedSize: selectedSize ?? this.selectedSize,
        addedAt: addedAt,
      );
}

/// Product categories used by store filters.
class GearCategories {
  GearCategories._();

  static const String all = 'All';

  /// Categories a running gear product can belong to.
  static const List<String> available = [
    'Shoes',
    'Shades',
    'Shorts',
    'Vests',
    'Outfits',
    'Medal Hangers',
    'Accessories',
  ];

  /// Categories shown as filter chips ("All" + the real ones).
  static const List<String> filters = [all, ...available];

  /// Default size options presented in the quantity/variant sheet.
  static List<String> sizeOptionsFor(String category) {
    switch (category) {
      case 'Shoes':
        return ['EU 39', 'EU 40', 'EU 41', 'EU 42', 'EU 43', 'EU 44', 'EU 45'];
      case 'Shorts':
      case 'Vests':
      case 'Outfits':
        return ['S', 'M', 'L', 'XL'];
      case 'Medal Hangers':
        return ['Standard 45cm', 'XL 60cm'];
      case 'Shades':
      case 'Accessories':
      default:
        return ['One Size'];
    }
  }
}

/// A running gear item in the Runners Hub store catalog.
class GearItem {
  const GearItem({
    required this.id,
    required this.name,
    required this.category,
    required this.sizeSpec,
    required this.priceKes,
    required this.weightGrams,
    required this.stock,
    required this.rating,
    this.colorway = 'Assorted',
    this.imageUrl,
  });

  final String id;
  final String name;
  final String category;
  final String sizeSpec; // e.g. "EU 39–45 · Carbon Plate"
  final int priceKes;
  final double weightGrams;
  final int stock;
  final double rating;
  final String colorway;
  final String? imageUrl;

  factory GearItem.fromJson(Map<String, dynamic> json) {
    return GearItem(
      id: json['id'].toString(),
      name: json['name'] as String,
      category: json['category'] as String,
      sizeSpec: (json['size_spec'] ?? json['serving_size'] ?? '') as String,
      priceKes: ((json['price_kes'] ?? json['price'] ?? 0) as num).round(),
      weightGrams: ((json['weight_grams'] ?? 0) as num).toDouble(),
      stock: ((json['stock'] ?? 0) as num).round(),
      rating: ((json['rating'] ?? 4.8) as num).toDouble(),
      colorway: json['colorway'] as String? ?? 'Assorted',
      imageUrl: json['image_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'size_spec': sizeSpec,
        'price_kes': priceKes,
        'weight_grams': weightGrams,
        'stock': stock,
        'rating': rating,
        'colorway': colorway,
        'image_url': imageUrl,
      };
}

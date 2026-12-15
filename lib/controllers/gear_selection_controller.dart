import '../models/gear_item.dart';
import 'app_controller.dart';

class GearSelectionController {
  List<GearItem> filterGear(
    List<GearItem> items, {
    required String query,
    required String category,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return items.where((item) {
      final inCategory =
          category == GearCategories.all || item.category == category;
      final matchesQuery = normalizedQuery.isEmpty ||
          item.name.toLowerCase().contains(normalizedQuery) ||
          item.category.toLowerCase().contains(normalizedQuery) ||
          item.sizeSpec.toLowerCase().contains(normalizedQuery);
      return inCategory && matchesQuery;
    }).toList();
  }

  Future<void> addToBag({
    required AppController state,
    required GearItem gear,
    required int quantity,
    required String selectedSize,
  }) {
    return state.addBagEntry(
      gear,
      quantity,
      selectedSize: selectedSize,
    );
  }
}

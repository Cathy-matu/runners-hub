import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/gear_item.dart';
import '../configs/app_theme.dart';
import '../utils/format.dart';
import '../configs/category_style.dart';
import 'gear_image.dart';
import 'gradient_button.dart';
import 'spec_pill.dart';

class QuantitySelection {
  const QuantitySelection({
    required this.quantity,
    required this.selectedSize,
  });

  final int quantity;
  final String selectedSize;
}

/// Opens the quantity + size picker as a modal bottom sheet.
/// Resolves with the chosen [QuantitySelection], or null if dismissed.
Future<QuantitySelection?> showQuantitySheet(
  BuildContext context, {
  required GearItem gear,
  int initialQuantity = 1,
  String? initialSize,
  String confirmLabel = 'Add to Bag',
}) {
  return showModalBottomSheet<QuantitySelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _QuantitySheet(
      gear: gear,
      initialQuantity: initialQuantity,
      initialSize: initialSize,
      confirmLabel: confirmLabel,
    ),
  );
}

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({
    required this.gear,
    required this.initialQuantity,
    required this.initialSize,
    required this.confirmLabel,
  });

  final GearItem gear;
  final int initialQuantity;
  final String? initialSize;
  final String confirmLabel;

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  static const List<int> _quick = [1, 2, 3, 5];
  static const int _min = 1;

  late final List<String> _sizes =
      GearCategories.sizeOptionsFor(widget.gear.category);
  late int _quantity;
  late String _selectedSize;

  int get _max =>
      math.max(1, math.min(20, widget.gear.stock > 0 ? widget.gear.stock : 20));

  @override
  void initState() {
    super.initState();
    _quantity = widget.initialQuantity.clamp(_min, _max);
    final preferred = widget.initialSize;
    _selectedSize = (preferred != null && _sizes.contains(preferred))
        ? preferred
        : _sizes.first;
  }

  void _set(int value) => setState(() => _quantity = value.clamp(_min, _max));

  @override
  Widget build(BuildContext context) {
    final gear = widget.gear;
    final subtotal = gear.priceKes * _quantity;
    final outOfStock = gear.stock <= 0;

    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          child: GearImage(
                            gear: gear,
                            size: 220,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(gear.name, style: AppText.h2),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: gear.colorway
                                  .split('/')
                                  .map((value) => colorwayColor(value))
                                  .first,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.grey300),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              gear.colorway,
                              style: AppText.caption,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _DetailChip(
                            icon: Icons.category_outlined,
                            label: gear.category,
                          ),
                          _DetailChip(
                            icon: Icons.inventory_2_outlined,
                            label: '${gear.stock} in stock',
                          ),
                          _DetailChip(
                            icon: Icons.monitor_weight_outlined,
                            label: '${gear.weightGrams.round()} g',
                          ),
                          _DetailChip(
                            icon: Icons.star_rounded,
                            label: gear.rating.toStringAsFixed(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(gear.sizeSpec, style: AppText.body),
                      const SizedBox(height: 18),
                      const Text('SELECT SIZE / FIT', style: AppText.label),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final size in _sizes)
                            ChoiceChip(
                              label: Text(size),
                              selected: _selectedSize == size,
                              onSelected: (_) =>
                                  setState(() => _selectedSize = size),
                              showCheckmark: false,
                              backgroundColor: AppColors.surfaceAlt,
                              selectedColor: AppColors.neon,
                              side: BorderSide.none,
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _selectedSize == size
                                    ? AppColors.onAccent
                                    : AppColors.textPrimary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _RoundButton(
                            icon: Icons.remove_rounded,
                            onPressed: _quantity > _min
                                ? () => _set(_quantity - 1)
                                : null,
                          ),
                          SizedBox(
                            width: 120,
                            child: Column(
                              children: [
                                Text(
                                  '$_quantity',
                                  style: const TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  _quantity == 1 ? 'item' : 'items',
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                          _RoundButton(
                            icon: Icons.add_rounded,
                            onPressed: _quantity < _max
                                ? () => _set(_quantity + 1)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final q in _quick.where((q) => q <= _max))
                              ChoiceChip(
                                label: Text('$q×'),
                                selected: _quantity == q,
                                onSelected: (_) => _set(q),
                                showCheckmark: false,
                                backgroundColor: AppColors.surfaceAlt,
                                selectedColor: AppColors.neon,
                                side: BorderSide.none,
                                labelStyle: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _quantity == q
                                      ? AppColors.onAccent
                                      : AppColors.textPrimary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            fmtKes(subtotal),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.neon,
                            ),
                          ),
                          Text(
                            '${fmtKes(gear.priceKes)} each',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    SpecPillRow(
                      weightGrams: gear.weightGrams * _quantity,
                      stock: gear.stock,
                      rating: gear.rating,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GradientButton(
                label: outOfStock ? 'Out of Stock' : widget.confirmLabel,
                icon: outOfStock
                    ? Icons.block_rounded
                    : Icons.shopping_bag_rounded,
                onPressed: outOfStock
                    ? null
                    : () => Navigator.of(context).pop(
                          QuantitySelection(
                            quantity: _quantity,
                            selectedSize: _selectedSize,
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceAlt,
        foregroundColor: AppColors.textPrimary,
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.textMuted,
        fixedSize: const Size(48, 48),
      ),
    );
  }
}

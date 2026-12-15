import 'package:flutter/material.dart';

import '../configs/app_theme.dart';
import '../utils/format.dart';

/// Tiny coloured tag used on gear cards and bag rows.
class SpecPill extends StatelessWidget {
  const SpecPill({
    super.key,
    required this.text,
    required this.color,
    this.leading,
  });

  final String text;
  final Color color;
  final IconData? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            Icon(leading, size: 14, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Convenience row of the three running gear spec pills.
class SpecPillRow extends StatelessWidget {
  const SpecPillRow({
    super.key,
    required this.weightGrams,
    required this.stock,
    required this.rating,
    this.sizeLabel,
  });

  final double weightGrams;
  final int stock;
  final double rating;
  final String? sizeLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        if (sizeLabel != null && sizeLabel!.isNotEmpty)
          SpecPill(text: sizeLabel!, color: AppColors.footwear)
        else
          SpecPill(
            text: '${fmtNum(weightGrams)}g',
            color: AppColors.footwear,
          ),
        SpecPill(
          text: stock > 0 ? '$stock left' : 'Out of stock',
          color: stock > 0 ? AppColors.apparel : AppColors.danger,
        ),
        SpecPill(
          text: rating.toStringAsFixed(1),
          color: AppColors.accessories,
          leading: Icons.star_rounded,
        ),
      ],
    );
  }
}

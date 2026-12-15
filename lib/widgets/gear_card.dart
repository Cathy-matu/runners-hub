import 'package:flutter/material.dart';

import '../models/gear_item.dart';
import '../configs/app_theme.dart';
import '../configs/category_style.dart';
import '../utils/format.dart';
import 'app_card.dart';
import 'gear_image.dart';
import 'spec_pill.dart';

/// Card for one running gear product: photo, name, variant/size spec,
/// price in KES and spec pills. Also reused (without [onTap]) as the live
/// presentation for an item in the store catalog.
class GearCard extends StatelessWidget {
  const GearCard({
    super.key,
    required this.gear,
    this.onTap,
    this.imageProvider,
  });

  final GearItem gear;
  final VoidCallback? onTap;
  final ImageProvider<Object>? imageProvider;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          GearImage(gear: gear, size: 72, imageProvider: imageProvider),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gear.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    for (final color in gear.colorway.split('/')) ...[
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colorwayColor(color),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.grey300),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        gear.colorway,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  gear.sizeSpec,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 8),
                SpecPillRow(
                  weightGrams: gear.weightGrams,
                  stock: gear.stock,
                  rating: gear.rating,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmtInt(gear.priceKes),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Text('KES', style: AppText.caption),
              if (onTap != null) ...[
                const SizedBox(height: 6),
                Icon(
                  gear.stock > 0
                      ? Icons.add_circle_rounded
                      : Icons.block_rounded,
                  color: gear.stock > 0 ? AppColors.neon : AppColors.textMuted,
                  size: 24,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

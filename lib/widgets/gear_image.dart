import 'package:flutter/material.dart';

import '../services/api_services.dart';
import '../models/gear_item.dart';
import '../configs/category_style.dart';

class GearImage extends StatelessWidget {
  const GearImage({
    super.key,
    required this.gear,
    this.size = 56,
    this.imageProvider,
  });

  final GearItem gear;
  final double size;
  final ImageProvider<Object>? imageProvider;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(gear.category);
    final imageUrl = gear.imageUrl;
    final image = imageProvider ??
        (imageUrl == null || imageUrl.isEmpty
            ? null
            : imageUrl.startsWith('assets/')
                ? AssetImage(imageUrl)
                : NetworkImage(ApiService.imageUri(imageUrl).toString()));

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: image == null
            ? _fallback(color)
            : Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback(color),
              ),
      ),
    );
  }

  Widget _fallback(Color color) {
    return Container(
      color: color.withValues(alpha: 0.14),
      child: Icon(categoryIcon(gear.category), color: color),
    );
  }
}

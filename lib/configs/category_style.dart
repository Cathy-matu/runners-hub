import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Accent colour for a Runners Hub gear category.
Color categoryColor(String category) {
  switch (category) {
    case 'Shoes':
      return AppColors.ink;
    case 'Shades':
      return AppColors.link;
    case 'Shorts':
      return AppColors.orange;
    case 'Vests':
      return AppColors.success;
    case 'Outfits':
      return AppColors.grey500;
    case 'Medal Hangers':
      return AppColors.gold;
    case 'Accessories':
      return AppColors.link;
    default:
      return AppColors.textMuted;
  }
}

Color colorwayColor(String colorway) {
  return switch (colorway.trim().toLowerCase()) {
    'cloud' || 'white' || 'glacier' || 'ice' => const Color(0xFFE7EEF3),
    'charcoal' || 'graphite' || 'onyx' || 'black' => AppColors.ink,
    'volt' || 'lime' || 'lemon' || 'citrus' => const Color(0xFFC6E82A),
    'forest' || 'moss' => const Color(0xFF23745A),
    'cobalt' || 'sky blue' || 'electric blue' => const Color(0xFF2878C8),
    'coral' || 'rose' || 'crimson' => const Color(0xFFE65363),
    'ember' => const Color(0xFFF17A36),
    'smoke' => const Color(0xFF707A84),
    'alpine' => const Color(0xFF56A28E),
    'gold' || 'bronze' => const Color(0xFFC49A3A),
    'violet' => const Color(0xFF8A65B8),
    _ => AppColors.grey500,
  };
}

/// Icon for a Runners Hub gear category (outlined, lighter than the old
/// rounded-filled set).
IconData categoryIcon(String category) {
  switch (category) {
    case 'Shoes':
      return Icons.directions_run_outlined;
    case 'Shades':
      return Icons.wb_sunny_outlined;
    case 'Shorts':
      return Icons.accessibility_new_outlined;
    case 'Vests':
      return Icons.layers_outlined;
    case 'Outfits':
      return Icons.checkroom_outlined;
    case 'Medal Hangers':
      return Icons.emoji_events_outlined;
    case 'Accessories':
      return Icons.watch_outlined;
    default:
      return Icons.shopping_bag_outlined;
  }
}

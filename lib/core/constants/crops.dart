import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One crop the app knows: API name, listing category, icon, its colour in
/// the fields, and whether the on-device disease check covers it.
class CropInfo {
  final String name; // API value, e.g. 'Wheat'
  final String category; // grains | vegetables | fruits
  final IconData icon;
  final Color color;
  final bool diseaseCheck;
  const CropInfo(this.name, this.category, this.icon, this.color, {this.diseaseCheck = false});
}

/// Grouped by category, most-grown first. Cotton, sugarcane and the pulses
/// sit under 'grains' because the API has no field-crop category.
const crops = <CropInfo>[
  // Grains & field crops
  CropInfo('Wheat', 'grains', LucideIcons.wheat, Color(0xFFC9921A), diseaseCheck: true),
  CropInfo('Rice', 'grains', LucideIcons.wheat, Color(0xFF9C8B4E)),
  CropInfo('Cotton', 'grains', LucideIcons.cloud, Color(0xFF5E7FA3), diseaseCheck: true),
  CropInfo('Sugarcane', 'grains', LucideIcons.sprout, Color(0xFF4F8A2E), diseaseCheck: true),
  CropInfo('Maize', 'grains', LucideIcons.popcorn, Color(0xFFDDA21E), diseaseCheck: true),
  CropInfo('Barley', 'grains', LucideIcons.wheat, Color(0xFFB08A3E)),
  CropInfo('Sorghum', 'grains', LucideIcons.wheat, Color(0xFF9A4F2A)),
  CropInfo('Millet', 'grains', LucideIcons.wheat, Color(0xFF8C7A3A)),
  CropInfo('Gram', 'grains', LucideIcons.bean, Color(0xFFA9773C)),
  CropInfo('Lentil', 'grains', LucideIcons.bean, Color(0xFFB4542C)),
  CropInfo('Mustard', 'grains', LucideIcons.flower, Color(0xFFD6B21A)),
  // Vegetables
  CropInfo('Tomato', 'vegetables', LucideIcons.cherry, Color(0xFFD2412B), diseaseCheck: true),
  CropInfo('Potato', 'vegetables', LucideIcons.nut, Color(0xFFA67C45), diseaseCheck: true),
  CropInfo('Chilli', 'vegetables', LucideIcons.flame, Color(0xFFC0302A), diseaseCheck: true),
  CropInfo('Onion', 'vegetables', LucideIcons.cherry, Color(0xFF9A4A7A)),
  CropInfo('Carrot', 'vegetables', LucideIcons.carrot, Color(0xFFE0711F)),
  CropInfo('Garlic', 'vegetables', LucideIcons.nut, Color(0xFF8F8A78)),
  CropInfo('Okra', 'vegetables', LucideIcons.leaf, Color(0xFF4E8B3A)),
  CropInfo('Cauliflower', 'vegetables', LucideIcons.flower2, Color(0xFF7E8F5A)),
  CropInfo('Spinach', 'vegetables', LucideIcons.leafyGreen, Color(0xFF2F7A3A)),
  CropInfo('Peas', 'vegetables', LucideIcons.bean, Color(0xFF5E9A3A)),
  CropInfo('Cucumber', 'vegetables', LucideIcons.salad, Color(0xFF3E8A4E)),
  CropInfo('Brinjal', 'vegetables', LucideIcons.cherry, Color(0xFF6A3A7E)),
  // Fruits
  CropInfo('Mango', 'fruits', LucideIcons.apple, Color(0xFFE59A1A), diseaseCheck: true),
  CropInfo('Apple', 'fruits', LucideIcons.apple, Color(0xFFC23A34), diseaseCheck: true),
  CropInfo('Banana', 'fruits', LucideIcons.banana, Color(0xFFD9B21F), diseaseCheck: true),
  CropInfo('Kinnow', 'fruits', LucideIcons.citrus, Color(0xFFE5841C)),
  CropInfo('Orange', 'fruits', LucideIcons.citrus, Color(0xFFEA8A1E)),
  CropInfo('Guava', 'fruits', LucideIcons.apple, Color(0xFF6E9E3A)),
  CropInfo('Grapes', 'fruits', LucideIcons.grape, Color(0xFF6A3E8C)),
  CropInfo('Dates', 'fruits', LucideIcons.treePalm, Color(0xFF8A5A2E)),
  CropInfo('Pomegranate', 'fruits', LucideIcons.cherry, Color(0xFFB0283E)),
  CropInfo('Watermelon', 'fruits', LucideIcons.citrus, Color(0xFF3E8A4A)),
];

final _byName = {for (final c in crops) c.name.toLowerCase(): c};

/// The crop's info, or a neutral fallback for names the app doesn't know
/// (older listings, free text). 'Corn' is treated as maize.
CropInfo cropInfo(String name) {
  final k = name.trim().toLowerCase();
  return _byName[k == 'corn' ? 'maize' : k] ??
      CropInfo(name, 'grains', LucideIcons.sprout, const Color(0xFF4E8B3A));
}

List<CropInfo> cropsIn(String category) => crops.where((c) => c.category == category).toList();

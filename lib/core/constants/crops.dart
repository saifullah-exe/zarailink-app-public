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

  /// A real picture of the crop where one exists; Lucide has no mango, onion,
  /// tomato... so these fall back to [icon] only when [emoji] is null.
  final String? emoji;
  const CropInfo(this.name, this.category, this.icon, this.color, {this.diseaseCheck = false, this.emoji});

  /// The crop's emoji (keeps its own colours) or its [icon] tinted [color].
  Widget glyph(double size, {Color? color}) => emoji != null
      ? SizedBox.square(
          dimension: size,
          child: Center(
            child: Text(
              emoji!,
              textAlign: TextAlign.center,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(fontSize: size * 0.8, height: 1.0),
            ),
          ),
        )
      : Icon(icon, size: size, color: color ?? this.color);
}

/// Grouped by category, most-grown first. Cotton, sugarcane and the pulses
/// sit under 'grains' because the API has no field-crop category.
const crops = <CropInfo>[
  // Grains & field crops
  CropInfo('Wheat', 'grains', LucideIcons.wheat, Color(0xFFC9921A), diseaseCheck: true),
  CropInfo('Rice', 'grains', LucideIcons.wheat, Color(0xFF9C8B4E), emoji: '🌾'),
  CropInfo('Cotton', 'grains', LucideIcons.cloud, Color(0xFF5E7FA3), diseaseCheck: true),
  CropInfo('Sugarcane', 'grains', LucideIcons.sprout, Color(0xFF4F8A2E), diseaseCheck: true),
  CropInfo('Maize', 'grains', LucideIcons.popcorn, Color(0xFFDDA21E), diseaseCheck: true, emoji: '🌽'),
  CropInfo('Barley', 'grains', LucideIcons.wheat, Color(0xFFB08A3E)),
  CropInfo('Sorghum', 'grains', LucideIcons.wheat, Color(0xFF9A4F2A)),
  CropInfo('Millet', 'grains', LucideIcons.wheat, Color(0xFF8C7A3A)),
  CropInfo('Gram', 'grains', LucideIcons.bean, Color(0xFFA9773C)),
  CropInfo('Lentil', 'grains', LucideIcons.bean, Color(0xFFB4542C)),
  CropInfo('Mustard', 'grains', LucideIcons.flower, Color(0xFFD6B21A), emoji: '🌼'),
  // Vegetables
  CropInfo('Tomato', 'vegetables', LucideIcons.cherry, Color(0xFFD2412B), diseaseCheck: true, emoji: '🍅'),
  CropInfo('Potato', 'vegetables', LucideIcons.nut, Color(0xFFA67C45), diseaseCheck: true, emoji: '🥔'),
  CropInfo('Chilli', 'vegetables', LucideIcons.flame, Color(0xFFC0302A), diseaseCheck: true, emoji: '🌶️'),
  CropInfo('Onion', 'vegetables', LucideIcons.circleDot, Color(0xFF9A4A7A), emoji: '🧅'),
  CropInfo('Carrot', 'vegetables', LucideIcons.carrot, Color(0xFFE0711F), emoji: '🥕'),
  CropInfo('Garlic', 'vegetables', LucideIcons.nut, Color(0xFF8F8A78), emoji: '🧄'),
  CropInfo('Okra', 'vegetables', LucideIcons.leaf, Color(0xFF4E8B3A)),
  CropInfo('Cauliflower', 'vegetables', LucideIcons.flower2, Color(0xFF7E8F5A)),
  CropInfo('Spinach', 'vegetables', LucideIcons.leafyGreen, Color(0xFF2F7A3A), emoji: '🥬'),
  CropInfo('Peas', 'vegetables', LucideIcons.bean, Color(0xFF5E9A3A)),
  CropInfo('Cucumber', 'vegetables', LucideIcons.salad, Color(0xFF3E8A4E), emoji: '🥒'),
  CropInfo('Brinjal', 'vegetables', LucideIcons.egg, Color(0xFF6A3A7E), emoji: '🍆'),
  // Fruits
  // Lucide has no mango glyph; the teardrop is the closest shape (not an apple).
  CropInfo('Mango', 'fruits', LucideIcons.droplet, Color(0xFFE59A1A), diseaseCheck: true, emoji: '🥭'),
  CropInfo('Apple', 'fruits', LucideIcons.apple, Color(0xFFC23A34), diseaseCheck: true, emoji: '🍎'),
  CropInfo('Banana', 'fruits', LucideIcons.banana, Color(0xFFD9B21F), diseaseCheck: true, emoji: '🍌'),
  CropInfo('Kinnow', 'fruits', LucideIcons.citrus, Color(0xFFE5841C), emoji: '🍊'),
  CropInfo('Orange', 'fruits', LucideIcons.citrus, Color(0xFFEA8A1E), emoji: '🍊'),
  CropInfo('Guava', 'fruits', LucideIcons.shrub, Color(0xFF6E9E3A), emoji: '🍐'),
  CropInfo('Grapes', 'fruits', LucideIcons.grape, Color(0xFF6A3E8C), emoji: '🍇'),
  CropInfo('Dates', 'fruits', LucideIcons.treePalm, Color(0xFF8A5A2E), emoji: '🌴'),
  CropInfo('Pomegranate', 'fruits', LucideIcons.cherry, Color(0xFFB0283E)),
  CropInfo('Watermelon', 'fruits', LucideIcons.citrus, Color(0xFF3E8A4A), emoji: '🍉'),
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

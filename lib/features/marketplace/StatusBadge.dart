import 'package:flutter/widgets.dart';

import '../../shared/widgets/widgets.dart';

/// Older name for a status label. Picks the design-system tone closest to
/// the colour it was given; prefer [ZStatusPill] in new code.
class StatusBadge extends StatelessWidget {
  final Color bg;
  final Color textColor;
  final String label;
  final IconData? icon;

  const StatusBadge({super.key, required this.bg, required this.textColor, required this.label, this.icon});

  ZTone get _tone {
    final hsl = HSLColor.fromColor(textColor);
    if (hsl.saturation < 0.2) return ZTone.neutral;
    final h = hsl.hue;
    if (h < 20 || h >= 340) return ZTone.bad;
    if (h < 60) return ZTone.warn;
    if (h < 170) return ZTone.good;
    return ZTone.info;
  }

  @override
  Widget build(BuildContext context) => ZStatusPill(label: label, tone: _tone, icon: icon);
}

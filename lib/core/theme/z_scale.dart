import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_screenutil/flutter_screenutil.dart';

class ZScale {
  ZScale._();

  static const designSize = Size(393, 873);

  static double fontSize(num size, ScreenUtil u) {
    final shortest = math.min(u.screenWidth, u.screenHeight);
    return size * (shortest / designSize.width).clamp(0.85, 1.2);
  }

  static bool scaleSpacing() {
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) return true;
    final v = views.first;
    final s = v.physicalSize / v.devicePixelRatio;
    return s.height >= s.width && math.min(s.width, s.height) < 600;
  }
}

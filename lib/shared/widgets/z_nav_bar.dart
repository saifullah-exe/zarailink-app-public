import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_theme.dart';

class ZNavItem {
  final IconData icon;
  final String label;
  const ZNavItem(this.icon, this.label);
}

class ZNavBar extends StatelessWidget {
  final List<ZNavItem> items;
  final int current;
  final ValueChanged<int> onTap;
  final Widget? center;

  const ZNavBar({super.key, required this.items, required this.current, required this.onTap, this.center});

  @override
  Widget build(BuildContext context) {
    final half = center == null ? items.length : (items.length / 2).ceil();
    Widget item(int i) => Expanded(
          child: _NavItem(item: items[i], selected: current == i, onTap: () => onTap(i)),
        );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZaraiColors.surface,
        border: Border(top: BorderSide(color: ZaraiColors.rule)),
      ),
      child: SafeArea(
        top: false,
        // Height follows the icon and label sizes (both .sp), so the bar
        // never clips when text scales differently from screen height.
        child: SizedBox(
          height: 22.sp + 6.h + 12.sp * 1.7 + 26,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < half; i++) item(i),
              if (center != null) Expanded(child: center!),
              for (var i = half; i < items.length; i++) item(i),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final ZNavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? ZaraiColors.nehar : AppColors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            // A short canal-coloured mark on the bar's top edge, like a tab
            // pulled up from a ledger.
            const Spacer(),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: selected ? ZaraiColors.neharSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(item.icon, color: color, size: 22.sp),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.sp,
                    height: 1.7,
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/z_type.dart';
import 'z_icons.dart';

/// Width classes, read from the space a widget actually gets (LayoutBuilder),
/// not from the device: a split-screen tablet is still "compact".
enum ZWidth { compact, regular, wide }

class ZBreakpoints {
  ZBreakpoints._();

  /// Small budget phones (e.g. 320–359 dp wide).
  static const double compactMax = 360;

  /// Tablets and landscape phones.
  static const double wideMin = 600;

  /// Reading width for forms and lists on wide screens.
  static const double maxContent = 640;

  static ZWidth of(double width) {
    if (width < compactMax) return ZWidth.compact;
    if (width < wideMin) return ZWidth.regular;
    return ZWidth.wide;
  }

  /// Side margin for a given available width.
  static double gutter(double width) => switch (of(width)) {
        ZWidth.compact => 14,
        ZWidth.regular => 20,
        ZWidth.wide => 32,
      };

  /// Horizontal padding that keeps content at most [maxContent] wide and
  /// centred, with at least the gutter on each side.
  static double sidePadding(double width, {double maxWidth = maxContent}) {
    final g = gutter(width);
    final centred = (width - maxWidth) / 2;
    return centred > g ? centred : g;
  }

  /// Number of grid columns that fit at [minTileWidth].
  static int columns(double width, {double minTileWidth = 160, int max = 4}) {
    final n = (width / minTileWidth).floor();
    return n.clamp(1, max);
  }
}

/// Centres [child] and caps its width, with the screen's gutter on each side.
/// Use for non-scrolling bodies; scrolling bodies use [ZScrollBody].
class ZPage extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;
  const ZPage({super.key, required this.child, this.maxWidth = ZBreakpoints.maxContent, this.padding});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = ZBreakpoints.sidePadding(box.maxWidth, maxWidth: maxWidth);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: side).add(padding ?? EdgeInsets.zero),
          child: child,
        );
      },
    );
  }
}

/// A scrolling page body. The scroll area spans the full width (so a swipe
/// anywhere scrolls) while the content stays centred and capped.
class ZScrollBody extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double maxWidth;
  final EdgeInsets? padding;
  final ScrollController? controller;
  const ZScrollBody({
    super.key,
    required this.children,
    this.onRefresh,
    this.maxWidth = ZBreakpoints.maxContent,
    this.padding,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = ZBreakpoints.sidePadding(box.maxWidth, maxWidth: maxWidth);
        final list = ListView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, padding?.top ?? 12.h, side, padding?.bottom ?? 32.h),
          children: children,
        );
        if (onRefresh == null) return list;
        return RefreshIndicator(onRefresh: onRefresh!, child: list);
      },
    );
  }
}

/// Scaffold with the app's page colour, top bar and an optional sticky
/// action area at the bottom (for the screen's main button).
class ZScaffold extends StatelessWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget body;
  final Widget? bottomBar;
  final Widget? floatingActionButton;
  final bool showBack;
  final Color background;
  final PreferredSizeWidget? appBarBottom;

  const ZScaffold({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    required this.body,
    this.bottomBar,
    this.floatingActionButton,
    this.showBack = true,
    this.background = ZaraiColors.chuna,
    this.appBarBottom,
  });

  @override
  Widget build(BuildContext context) {
    final hasBar = title != null || titleWidget != null || actions != null;
    return Scaffold(
      backgroundColor: background,
      appBar: hasBar
          ? ZAppBar(
              title: title,
              titleWidget: titleWidget,
              actions: actions,
              showBack: showBack,
              bottom: appBarBottom,
            )
          : null,
      body: body,
      bottomNavigationBar: bottomBar,
      floatingActionButton: floatingActionButton,
    );
  }
}

class ZAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool showBack;
  final PreferredSizeWidget? bottom;
  final Color background;
  final Color foreground;

  const ZAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.showBack = true,
    this.bottom,
    this.background = ZaraiColors.chuna,
    this.foreground = ZaraiColors.ink,
  });

  @override
  Size get preferredSize => Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final canPop = showBack && (ModalRoute.of(context)?.canPop ?? false);
    return AppBar(
      backgroundColor: background,
      foregroundColor: foreground,
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: canPop ? 4 : 20.w,
      leading: canPop
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(ZIcons.back(context), size: 22.sp, color: foreground),
            )
          : null,
      title: titleWidget ??
          (title == null
              ? null
              : Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.h2.copyWith(color: foreground),
                )),
      actions: [...?actions, SizedBox(width: 8.w)],
      bottom: bottom,
    );
  }
}

/// The sticky strip at the bottom of a screen that holds its main action(s).
/// Buttons inside are laid out with Expanded, so two buttons split the width.
class ZBottomBar extends StatelessWidget {
  final List<Widget> children;
  final Widget? above;
  const ZBottomBar({super.key, required this.children, this.above});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZaraiColors.surface,
        border: Border(top: BorderSide(color: ZaraiColors.rule)),
      ),
      child: SafeArea(
        top: false,
        child: ZPage(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (above != null) ...[above!, SizedBox(height: 10.h)],
              Row(
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) SizedBox(width: 10.w),
                    Expanded(child: children[i]),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A grid whose column count follows the available width.
class ZGrid extends StatelessWidget {
  final List<Widget> children;
  final double minTileWidth;
  final int maxColumns;
  final double spacing;
  const ZGrid({
    super.key,
    required this.children,
    this.minTileWidth = 150,
    this.maxColumns = 4,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = ZBreakpoints.columns(box.maxWidth, minTileWidth: minTileWidth, max: maxColumns);
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < cols; c++) ...[
                    if (c > 0) SizedBox(width: spacing.w),
                    Expanded(child: i + c < children.length ? children[i + c] : const SizedBox()),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r > 0) SizedBox(height: spacing.h),
              rows[r],
            ],
          ],
        );
      },
    );
  }
}

/// A [GridView] that sits inside a scrolling page (it does not scroll by
/// itself). Columns follow the available width; every tile gets the same
/// height, [tileHeight], which grows with the font scale and the user's text
/// size so Urdu and large text never overflow.
class ZTileGrid extends StatelessWidget {
  final List<Widget> children;
  final double tileHeight;
  final double minTileWidth;
  final int maxColumns;

  /// Fixed column count; overrides [minTileWidth] / [maxColumns].
  final int? columns;
  final double spacing;

  const ZTileGrid({
    super.key,
    required this.children,
    required this.tileHeight,
    this.minTileWidth = 150,
    this.maxColumns = 4,
    this.columns,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8);
    return LayoutBuilder(
      builder: (context, box) {
        var cols = columns ?? ZBreakpoints.columns(box.maxWidth, minTileWidth: minTileWidth, max: maxColumns);
        // Avoid a lone tile on the last row when a smaller even count fits.
        if (columns == null) {
          while (cols > 2 && children.length % cols != 0 && children.length > cols) {
            cols--;
          }
          if (children.length < cols) cols = children.length.clamp(1, cols);
        }
        return GridView.builder(
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: children.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: spacing.h,
            crossAxisSpacing: spacing.w,
            mainAxisExtent: tileHeight.sp * textScale,
          ),
          itemBuilder: (_, i) => children[i],
        );
      },
    );
  }
}

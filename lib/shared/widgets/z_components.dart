import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/z_type.dart';
import 'z_icons.dart';
import 'z_loader.dart';

TextDirection? textDirOf(String? text) {
  if (text == null) return null;
  for (final r in text.runes) {
    if ((r >= 0x0600 && r <= 0x06FF) || (r >= 0x0750 && r <= 0x077F) || (r >= 0xFB50 && r <= 0xFEFF)) {
      return TextDirection.rtl;
    }
    if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A) || (r >= 0xC0 && r <= 0x24F)) {
      return TextDirection.ltr;
    }
  }
  return null;
}

/// A flat panel on the limewash page: hairline border, nearly square corners.
/// The app's only card shape; there are no drop shadows anywhere.
class ZPanel extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final bool elevated;

  const ZPanel({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.color = ZaraiColors.surface,
    this.borderColor = const Color(0xFFEDEFF3),
    this.borderWidth = 1,
    this.elevated = true,
  });

  static const shadow = [
    BoxShadow(color: Color(0x0D101828), blurRadius: 16, offset: Offset(0, 6)),
    BoxShadow(color: Color(0x08101828), blurRadius: 3, offset: Offset(0, 1)),
  ];

  @override
  Widget build(BuildContext context) {
    final content = padding == null ? child : Padding(padding: padding!, child: child);
    final radius = BorderRadius.circular(ZaraiRadius.card);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: elevated ? shadow : null),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: borderColor, width: borderWidth)),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Section title with an optional text action at the end.
class ZSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  const ZSectionHeader({super.key, required this.title, this.subtitle, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ZType.h2),
                if (subtitle != null) Text(subtitle!, style: ZType.caption),
              ],
            ),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

enum ZButtonKind { primary, secondary, tonal, danger, quiet }

/// The app's button. Full width by default; shows a spinner and ignores taps
/// while [loading].
class ZButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ZButtonKind kind;
  final bool loading;
  final bool expand;
  final double? height;

  const ZButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = ZButtonKind.primary,
    this.loading = false,
    this.expand = true,
    this.height,
  });

  const ZButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.height,
  }) : kind = ZButtonKind.secondary;

  const ZButton.tonal({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.height,
  }) : kind = ZButtonKind.tonal;

  const ZButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.height,
  }) : kind = ZButtonKind.danger;

  @override
  Widget build(BuildContext context) {
    final (bg0, fg0, border) = switch (kind) {
      ZButtonKind.primary => (ZaraiColors.nehar, Colors.white, null),
      ZButtonKind.secondary => (Colors.transparent, ZaraiColors.nehar, ZaraiColors.nehar),
      ZButtonKind.tonal => (ZaraiColors.neharSoft, ZaraiColors.neharDeep, null),
      ZButtonKind.danger => (ZaraiColors.blight, Colors.white, null),
      ZButtonKind.quiet => (Colors.transparent, ZaraiColors.nehar, null),
    };
    final disabled = onPressed == null && !loading;
    final (bg, fg) = disabled
        ? (kind == ZButtonKind.secondary || kind == ZButtonKind.quiet ? Colors.transparent : ZaraiColors.chunaDeep,
            const Color(0xFF98A2B3))
        : (bg0, fg0);
    final h = height ?? 54.h;
    final child = loading
        ? ZDots(color: fg, size: 6)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20.sp, color: fg), SizedBox(width: 8.w)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.label.copyWith(fontSize: 16.sp, height: 1.5, color: fg),
                ),
              ),
            ],
          );
    final button = TextButton(
      onPressed: loading ? null : onPressed,
      style: TextButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: kind == ZButtonKind.secondary || kind == ZButtonKind.quiet
            ? Colors.transparent
            : (loading ? bg : ZaraiColors.chunaDeep),
        disabledForegroundColor: AppColors.textHint,
        minimumSize: Size(64, h),
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        shape: StadiumBorder(
          side: border == null
              ? BorderSide.none
              : BorderSide(color: onPressed == null ? ZaraiColors.rule : border, width: 1.5),
        ),
      ),
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Text field with its label above (not floating), so the label stays
/// readable in Nastaliq and never overlaps the value.
class ZField extends StatefulWidget {
  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final Widget? prefix;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscure;
  final bool enabled;
  final bool readOnly;
  final int maxLines;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;
  final String? helper;
  final String? errorText;
  final String? initialValue;
  final VoidCallback? onTap;
  final bool autofocus;

  const ZField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.prefix,
    this.suffix,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.obscure = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.textInputAction,
    this.textDirection,
    this.helper,
    this.errorText,
    this.initialValue,
    this.onTap,
    this.autofocus = false,
  });

  @override
  State<ZField> createState() => _ZFieldState();
}

class _ZFieldState extends State<ZField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: ZType.label),
        SizedBox(height: 6.h),
        TextFormField(
          controller: widget.controller,
          initialValue: widget.controller == null ? widget.initialValue : null,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onSubmitted,
          obscureText: _hidden,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          autofocus: widget.autofocus,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          textInputAction: widget.textInputAction,
          textDirection: widget.textDirection,
          style: ZType.body,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: ZType.body.copyWith(color: AppColors.textHint),
            helperText: widget.helper,
            helperStyle: ZType.caption,
            errorText: widget.errorText,
            errorStyle: ZType.caption.copyWith(color: ZaraiColors.blight),
            errorMaxLines: 3,
            contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            prefixIcon: widget.prefix ??
                (widget.icon == null ? null : Icon(widget.icon, size: 20.sp, color: ZaraiColors.matti)),
            suffixIcon: widget.obscure
                ? IconButton(
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: Icon(_hidden ? ZIcons.eye : ZIcons.eyeOff, size: 20.sp, color: ZaraiColors.matti),
                  )
                : widget.suffix,
          ),
        ),
      ],
    );
  }
}

/// Labelled dropdown matching [ZField].
class ZDropdown<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final IconData? icon;
  final String? Function(T?)? validator;

  const ZDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.hint,
    this.icon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: ZType.label),
        SizedBox(height: 6.h),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          validator: validator,
          onChanged: onChanged,
          style: ZType.body,
          borderRadius: BorderRadius.circular(ZaraiRadius.input),
          dropdownColor: ZaraiColors.surface,
          icon: Icon(ZIcons.chevronDown, size: 20.sp, color: ZaraiColors.matti),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: ZType.body.copyWith(color: AppColors.textHint),
            contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            prefixIcon: icon == null ? null : Icon(icon, size: 20.sp, color: ZaraiColors.matti),
          ),
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Text(itemLabel(item), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ],
    );
  }
}

/// A row of choice chips; wraps onto more lines when space runs out.
class ZChoiceChips<T> extends StatelessWidget {
  final List<T> options;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;
  const ZChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        for (final o in options)
          ChoiceChip(
            label: Text(labelOf(o)),
            selected: o == selected,
            onSelected: (_) => onSelected(o),
            showCheckmark: false,
            labelStyle: ZType.label.copyWith(
              color: o == selected ? Colors.white : ZaraiColors.ink,
              fontWeight: o == selected ? FontWeight.w600 : FontWeight.w500,
            ),
            color: WidgetStatePropertyAll(o == selected ? ZaraiColors.nehar : ZaraiColors.surface),
            side: BorderSide(color: o == selected ? ZaraiColors.nehar : ZaraiColors.rule),
            shape: const StadiumBorder(),
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          ),
      ],
    );
  }
}

enum ZTone { neutral, brand, good, warn, bad, info }

extension ZToneColors on ZTone {
  Color get fill => switch (this) {
        ZTone.neutral => const Color(0xFFF2F4F7),
        ZTone.brand => ZaraiColors.neharSoft,
        ZTone.good => const Color(0xFFDCFAE6),
        ZTone.warn => const Color(0xFFFEF0C7),
        ZTone.bad => ZaraiColors.blightSoft,
        ZTone.info => const Color(0xFFD1E9FF),
      };

  Color get ink => switch (this) {
        ZTone.neutral => const Color(0xFF344054),
        ZTone.brand => ZaraiColors.neharDeep,
        ZTone.good => const Color(0xFF067647),
        ZTone.warn => const Color(0xFFB54708),
        ZTone.bad => const Color(0xFFB42318),
        ZTone.info => const Color(0xFF175CD3),
      };
}

/// Small status label (listing state, bid state, order state).
class ZStatusPill extends StatelessWidget {
  final String label;
  final ZTone tone;
  final IconData? icon;
  const ZStatusPill({super.key, required this.label, this.tone = ZTone.neutral, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
      decoration: BoxDecoration(color: tone.fill, borderRadius: BorderRadius.circular(ZaraiRadius.chip)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13.sp, color: tone.ink), SizedBox(width: 4.w)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ZType.caption.copyWith(height: 1.6, fontWeight: FontWeight.w600, color: tone.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline notice: tinted strip with an icon and a sentence.
class ZBanner extends StatelessWidget {
  final String message;
  final ZTone tone;
  final IconData? icon;
  final Widget? action;
  const ZBanner({super.key, required this.message, this.tone = ZTone.info, this.icon, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(color: tone.fill, borderRadius: BorderRadius.circular(ZaraiRadius.card)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 3.h),
            child: Icon(
              icon ?? (tone == ZTone.bad ? ZIcons.error : tone == ZTone.good ? ZIcons.ok : ZIcons.info),
              size: 18.sp,
              color: tone.ink,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(message, style: ZType.bodySm.copyWith(color: tone.ink, fontWeight: FontWeight.w600)),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// A number set in the condensed figure face with a small unit under it,
/// e.g. a price: "4,200" over "Rs per maund".
class ZFigure extends StatelessWidget {
  final String value;
  final String? unit;
  final double size;
  final Color color;
  final CrossAxisAlignment align;
  final Color? unitColor;
  const ZFigure({
    super.key,
    required this.value,
    this.unit,
    this.size = 24,
    this.color = ZaraiColors.ink,
    this.align = CrossAxisAlignment.start,
    this.unitColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, textDirection: TextDirection.ltr, style: ZType.figure(size, color: color)),
        ),
        if (unit != null)
          Text(
            unit!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ZType.caption.copyWith(fontSize: 11.sp, color: unitColor),
          ),
      ],
    );
  }
}

/// Label / value row for detail screens.
class ZInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  /// Set to ltr for phone numbers, codes and coordinates.
  final TextDirection? valueDirection;

  /// When set, the icon sits in a tinted disc of this colour.
  final Color? iconColor;
  const ZInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.valueDirection,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          if (iconColor != null)
            ZIconDisc(icon: icon, color: iconColor!, size: 36)
          else
            Icon(icon, size: 20.sp, color: ZaraiColors.matti),
          SizedBox(width: 12.w),
          Expanded(child: Text(label, style: ZType.bodySm.copyWith(color: ZaraiColors.matti))),
          SizedBox(width: 12.w),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              textDirection: valueDirection,
              style: ZType.label.copyWith(color: valueColor ?? ZaraiColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact stat: figure on top, label below. Used in rows of two or three.
class ZStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const ZStat({super.key, required this.value, required this.label, this.color = ZaraiColors.ink});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, textDirection: TextDirection.ltr, style: ZType.figure(26, color: color)),
        ),
        Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: ZType.caption),
      ],
    );
  }
}

/// Round initials (or icon) avatar.
class ZAvatar extends StatelessWidget {
  final String? name;
  final double size;
  final IconData icon;
  final Color background;
  final Color foreground;
  const ZAvatar({
    super.key,
    this.name,
    this.size = 44,
    this.icon = ZIcons.profile,
    this.background = ZaraiColors.neharSoft,
    this.foreground = ZaraiColors.neharDeep,
  });

  String get _initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final initials = _initials;
    return Container(
      width: size.w,
      height: size.w,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: initials.isEmpty
          ? Icon(icon, size: (size * 0.48).sp, color: foreground)
          : Text(
              initials,
              style: ZType.label.copyWith(fontSize: (size * 0.36).sp, height: 1.3, fontWeight: FontWeight.w700, color: foreground),
            ),
    );
  }
}

/// Network image with a caching layer and a calm placeholder.
class ZNetImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final IconData placeholderIcon;
  final String? placeholderEmoji;
  final Color placeholderColor;
  const ZNetImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = ZaraiRadius.small,
    this.placeholderIcon = ZIcons.crop,
    this.placeholderEmoji,
    this.placeholderColor = ZaraiColors.leaf,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: Color.lerp(placeholderColor, Colors.white, 0.84),
      alignment: Alignment.center,
      child: placeholderEmoji != null
          ? Text(
              placeholderEmoji!,
              textAlign: TextAlign.center,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(fontSize: 22.sp, height: 1.0),
            )
          : Icon(placeholderIcon, color: placeholderColor, size: 26.sp),
    );
    final u = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (u == null || u.isEmpty)
          ? placeholder
          : CachedNetworkImage(
              imageUrl: u,
              width: width,
              height: height,
              fit: fit,
              fadeInDuration: const Duration(milliseconds: 150),
              placeholder: (_, _) => placeholder,
              errorWidget: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Selectable card (role, crop, option). Selected = canal border and a filled
/// radio mark.
class ZChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  /// The card's own colour (icon, border, tint when chosen).
  final Color color;
  const ZChoiceCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.color = ZaraiColors.nehar,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: ZPanel(
        onTap: onTap,
        borderColor: selected ? color : ZaraiColors.rule,
        borderWidth: selected ? 2 : 1,
        color: selected ? Color.lerp(color, Colors.white, 0.9)! : ZaraiColors.surface,
        padding: EdgeInsets.all(16.w),
        child: Row(
          children: [
            Container(
              width: 48.w,
              height: 48.w,
              decoration: BoxDecoration(
                color: selected ? color : Color.lerp(color, Colors.white, 0.84),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24.sp, color: selected ? Colors.white : color),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ZType.h3),
                  if (subtitle != null) Text(subtitle!, style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
                  if (trailing != null) ...[SizedBox(height: 6.h), trailing!],
                ],
              ),
            ),
            SizedBox(width: 10.w),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 22.w,
              height: 22.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? color : ZaraiColors.rule, width: selected ? 7.w : 2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A row in a settings or profile list.
class ZMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool destructive;
  final Widget? trailing;
  final Color iconColor;
  const ZMenuTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.destructive = false,
    this.trailing,
    this.iconColor = ZaraiColors.nehar,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? ZaraiColors.blight : ZaraiColors.ink;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Row(
          children: [
            ZIconDisc(icon: icon, color: destructive ? ZaraiColors.blight : iconColor, size: 38),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ZType.label.copyWith(color: color)),
                  if (subtitle != null) Text(subtitle!, style: ZType.caption),
                ],
              ),
            ),
            trailing ??
                (onTap == null || destructive
                    ? const SizedBox()
                    : Icon(ZIcons.forward(context), size: 18.sp, color: ZaraiColors.matti)),
          ],
        ),
      ),
    );
  }
}

/// Thin progress segments for multi-step flows.
class ZSteps extends StatelessWidget {
  final int current; // 0-based
  final int total;
  const ZSteps({super.key, required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) SizedBox(width: 6.w),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 4,
              decoration: BoxDecoration(
                color: i <= current ? ZaraiColors.nehar : ZaraiColors.rule,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Greeting card at the top of a dashboard: a field at morning, drawn in
/// code (sun, rolling hills, crop rows). Text inside should be light.
class ZHeroCard extends StatelessWidget {
  final Widget child;
  const ZHeroCard({super.key, required this.child});

  static const onHero = Colors.white;
  static const onHeroMuted = Color(0xD9FFFFFF);

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(ZaraiRadius.modal),
      child: CustomPaint(
        painter: _FieldscapePainter(mirror: rtl),
        child: Padding(padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 40.h), child: child),
      ),
    );
  }
}

class _FieldscapePainter extends CustomPainter {
  final bool mirror;
  const _FieldscapePainter({required this.mirror});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (mirror) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B7A55), Color(0xFF0E8A5F)],
        ).createShader(rect),
    );
    // Sun rising behind the far hill.
    canvas.drawCircle(Offset(w * 0.86, h * 0.62), h * 0.2, Paint()..color = const Color(0x40F5A524));
    canvas.drawCircle(Offset(w * 0.86, h * 0.62), h * 0.13, Paint()..color = const Color(0xFFF5A524));
    Path hill(double startY, double c1y, double c2y, double endY) => Path()
      ..moveTo(0, h * startY)
      ..cubicTo(w * 0.3, h * c1y, w * 0.6, h * c2y, w, h * endY)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill(0.78, 0.62, 0.86, 0.7), Paint()..color = const Color(0xFF12A06C));
    final near = hill(0.9, 0.8, 0.98, 0.84);
    canvas.drawPath(near, Paint()..color = const Color(0xFF16B57A));
    // Crop rows on the near hill.
    canvas.save();
    canvas.clipPath(near);
    final row = Paint()
      ..color = const Color(0x3DFFFFFF)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    for (var k = 0; k < 7; k++) {
      final x = w * (0.05 + k * 0.15);
      canvas.drawLine(Offset(x, h), Offset(x + w * 0.09, h * 0.78), row);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FieldscapePainter old) => old.mirror != mirror;
}

/// A round icon in a soft tint of [color]: the coloured mark used on tools,
/// stats and menu rows.
class ZIconDisc extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool solid;
  const ZIconDisc({super.key, required this.icon, required this.color, this.size = 44, this.solid = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.w,
      height: size.w,
      decoration: BoxDecoration(
        color: solid ? color : Color.lerp(color, Colors.white, 0.84),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: (size * 0.5).sp, color: solid ? Colors.white : color),
    );
  }
}

/// A square-ish tile for a grid of tools: tinted icon, title, one or two
/// lines of detail, and an optional badge in the top corner. Meant for
/// [ZTileGrid], which gives every tile the same height.
class ZFeatureTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? badge;
  final VoidCallback? onTap;

  /// Icon and title only, centred; for small action tiles.
  final bool compact;

  const ZFeatureTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.badge,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tint = Color.lerp(color, Colors.white, 0.93)!;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final glow = Positioned(
      top: -26.w,
      right: rtl ? null : -26.w,
      left: rtl ? -26.w : null,
      child: Container(
        width: 92.w,
        height: 92.w,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color.withValues(alpha: 0.08)),
      ),
    );
    final Widget body;
    if (compact) {
      body = Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 12.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ZIconDisc(icon: icon, color: color, size: 44),
            SizedBox(height: 8.h),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ZType.label.copyWith(height: 1.45),
            ),
          ],
        ),
      );
    } else {
      body = Padding(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ZIconDisc(icon: icon, color: color, size: 46, solid: true),
                const Spacer(),
                badge ?? Icon(ZIcons.chevronForward, color: color, size: 20.sp),
              ],
            ),
            const Spacer(),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ZType.label.copyWith(fontSize: 15.sp, height: 1.45, fontWeight: FontWeight.w700),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ZType.caption.copyWith(
                  height: 1.5,
                  color: subtitleColor ?? ZaraiColors.matti,
                  fontWeight: subtitleColor == null ? FontWeight.w400 : FontWeight.w700,
                ),
              ),
          ],
        ),
      );
    }
    return ZPanel(
      onTap: onTap,
      color: compact ? ZaraiColors.surface : tint,
      borderColor: compact ? const Color(0xFFEDEFF3) : Color.lerp(color, Colors.white, 0.8)!,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        fit: StackFit.expand,
        children: [if (!compact) glow, body],
      ),
    );
  }
}

/// A small figure with a label, for a row of stats in a [ZTileGrid].
class ZStatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  const ZStatTile({super.key, required this.icon, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, size: 16.sp, color: color),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.caption.copyWith(height: 1.5),
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            maxLines: 1,
            textDirection: TextDirection.ltr,
            style: ZType.h2.copyWith(height: 1.3, color: ZaraiColors.ink),
          ),
        ],
      ),
    );
  }
}

/// Emerald gradient card with two soft rings in the corner: the lead card of
/// a section page (sales summary, profile). Text inside should be light.
class ZGradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final List<Color> colors;
  const ZGradientCard({
    super.key,
    required this.child,
    this.padding,
    this.colors = const [ZaraiColors.nehar, ZaraiColors.neharDeep],
  });

  static const onCard = Colors.white;
  static const onCardMuted = Color(0xD9FFFFFF);

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final radius = BorderRadius.circular(ZaraiRadius.modal);
    Widget ring(double size, double offset, double alpha) => PositionedDirectional(
          top: -offset,
          end: -offset,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.28), blurRadius: 22, offset: const Offset(0, 10))],
        gradient: LinearGradient(
          begin: rtl ? Alignment.topRight : Alignment.topLeft,
          end: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            ring(170.w, 60.w, 0.06),
            ring(96.w, 24.w, 0.07),
            Padding(padding: padding ?? EdgeInsets.all(18.w), child: child),
          ],
        ),
      ),
    );
  }
}

/// A row of figures on a [ZGradientCard], in a frosted strip with hairline
/// dividers. Values are set in the condensed figure face.
class ZHeroStats extends StatelessWidget {
  final List<(String value, String label)> stats;
  const ZHeroStats({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 6.w),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(ZaraiRadius.card),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < stats.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, thickness: 1, color: Colors.white.withValues(alpha: 0.18)),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          stats[i].$1,
                          textDirection: TextDirection.ltr,
                          style: ZType.figure(26, color: Colors.white),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        stats[i].$2,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: ZType.caption.copyWith(color: ZGradientCard.onCardMuted, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tabs as a segmented pill: a quiet track with the selected tab raised in
/// white. Needs a [DefaultTabController] (or [controller]) above it. A count
/// after a label shows as a small badge.
class ZSegmentTabs extends StatelessWidget {
  final List<String> labels;
  final List<int?>? counts;
  final TabController? controller;
  const ZSegmentTabs({super.key, required this.labels, this.counts, this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: ZaraiColors.chunaDeep,
        borderRadius: BorderRadius.circular(ZaraiRadius.button),
      ),
      child: TabBar(
        controller: controller,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        splashBorderRadius: BorderRadius.circular(ZaraiRadius.button),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
        indicator: BoxDecoration(
          color: ZaraiColors.surface,
          borderRadius: BorderRadius.circular(ZaraiRadius.button),
          boxShadow: const [
            BoxShadow(color: Color(0x14101828), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        labelColor: ZaraiColors.neharDeep,
        unselectedLabelColor: ZaraiColors.matti,
        labelStyle: ZType.label.copyWith(fontSize: 13.sp, fontWeight: FontWeight.w700),
        unselectedLabelStyle: ZType.label.copyWith(fontSize: 13.sp, fontWeight: FontWeight.w500),
        labelPadding: EdgeInsets.symmetric(horizontal: 4.w),
        tabs: [
          for (var i = 0; i < labels.length; i++)
            Tab(
              height: 40.h,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis)),
                  if ((counts?.elementAtOrNull(i) ?? 0) > 0) ...[
                    SizedBox(width: 5.w),
                    Container(
                      constraints: BoxConstraints(minWidth: 18.w),
                      padding: EdgeInsets.symmetric(horizontal: 5.w),
                      decoration: BoxDecoration(color: ZaraiColors.nehar, borderRadius: BorderRadius.circular(9)),
                      child: Text(
                        '${counts![i]}',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.5, fontSize: 11.sp),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

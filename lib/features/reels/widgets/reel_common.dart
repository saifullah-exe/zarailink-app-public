import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';

/// 1234 -> "1.2K", 2500000 -> "2.5M".
String compactCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(n >= 10000000 ? 0 : 1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(n >= 10000 ? 0 : 1)}K';
  return '$n';
}

/// API timestamps are UTC, usually without a "Z".
DateTime? parseUtc(String s) {
  if (s.isEmpty) return null;
  final hasZone = s.endsWith('Z') || RegExp(r'[+-]\d\d:?\d\d$').hasMatch(s);
  return DateTime.tryParse(hasZone ? s : '${s}Z')?.toLocal();
}

/// "now", "5m", "3h", "2d", or a date.
String timeAgo(BuildContext context, String iso) {
  final t = parseUtc(iso);
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return context.tr('ago_now');
  if (d.inHours < 1) return context.tr('ago_m', {'n': '${d.inMinutes}'});
  if (d.inDays < 1) return context.tr('ago_h', {'n': '${d.inHours}'});
  if (d.inDays < 30) return context.tr('ago_d', {'n': '${d.inDays}'});
  return MaterialLocalizations.of(context).formatShortDate(t);
}

/// Display text for a tag value: "wheat" -> "Wheat" (translated when the
/// app knows the crop), "disease:leaf_rust" -> "Leaf rust".
String tagLabel(BuildContext context, String tag) {
  final raw = tag.contains(':') ? tag.substring(tag.indexOf(':') + 1) : tag;
  final words = raw.replaceAll('_', ' ').replaceAll('-', ' ').trim();
  if (words.isEmpty) return tag;
  final title = words[0].toUpperCase() + words.substring(1);
  return context.trValue(title);
}

/// Round photo of a person, or their initials.
class ReelAvatar extends StatelessWidget {
  final ReelAuthor author;
  final double size;
  const ReelAvatar({super.key, required this.author, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final url = author.photoUrl;
    if (url == null || url.isEmpty) return ZAvatar(name: author.fullName, size: size);
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: url,
        width: size.w,
        height: size.w,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => ZAvatar(name: author.fullName, size: size),
      ),
    );
  }
}

/// Name with a small verified tick.
class AuthorName extends StatelessWidget {
  final ReelAuthor author;
  final TextStyle style;
  const AuthorName({super.key, required this.author, required this.style});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(author.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
        if (author.isVerified) ...[
          Gap(4.w),
          Icon(ZIcons.verified, size: (style.fontSize ?? 14) + 1, color: ZaraiColors.sky),
        ],
      ],
    );
  }
}

/// Square-ish thumbnail tile for grids, with the view count on it.
class ReelTile extends StatelessWidget {
  final Reel reel;
  final VoidCallback onTap;
  final Widget? badge;
  const ReelTile({super.key, required this.reel, required this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZaraiColors.ink,
      borderRadius: BorderRadius.circular(ZaraiRadius.small),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (reel.thumbnailUrl != null)
              CachedNetworkImage(
                imageUrl: reel.thumbnailUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const SizedBox(),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xAA000000)],
                  stops: [0.55, 1],
                ),
              ),
            ),
            PositionedDirectional(
              start: 6.w,
              end: 6.w,
              bottom: 6.h,
              child: Row(
                children: [
                  Icon(ZIcons.play, size: 12.sp, color: Colors.white),
                  Gap(3.w),
                  Text(
                    compactCount(reel.viewCount),
                    textDirection: TextDirection.ltr,
                    style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600, height: 1.4),
                  ),
                ],
              ),
            ),
            if (badge != null) PositionedDirectional(top: 6.h, start: 6.w, end: 6.w, child: Align(alignment: AlignmentDirectional.topStart, child: badge!)),
          ],
        ),
      ),
    );
  }
}

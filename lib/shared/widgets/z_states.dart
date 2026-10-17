import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../core/errors/app_error.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/z_type.dart';
import 'z_components.dart';
import 'z_icons.dart';

class ZAsyncView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final bool Function(T data)? isEmpty;
  final Widget? empty;
  final Widget? loading;
  final String? errorMessage;

  const ZAsyncView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.isEmpty,
    this.empty,
    this.loading,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      // Keep showing the old data while a refresh is running.
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => loading ?? const ZSkeletonList(),
      // Says why (offline, server busy, not found…) in the app's language.
      error: (e, _) => ZErrorState(message: errorMessage ?? describeError(e).message, onRetry: onRetry),
      data: (d) => (isEmpty?.call(d) ?? false) && empty != null ? empty! : data(d),
    );
  }
}

/// Placeholder rows shaped like list panels, shaded while data loads.
class ZSkeletonList extends StatelessWidget {
  final int count;
  final bool withImage;
  const ZSkeletonList({super.key, this.count = 4, this.withImage = true});

  @override
  Widget build(BuildContext context) {
    return ZSkeleton(
      child: Column(
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: ZPanel(
                padding: EdgeInsets.all(12.w),
                child: Row(
                  children: [
                    if (withImage) ...[
                      Container(width: 56.w, height: 56.w, color: ZaraiColors.neharSoft),
                      SizedBox(width: 12.w),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Crop name here', style: ZType.label),
                          Text('120 maunds, A grade', style: ZType.caption),
                        ],
                      ),
                    ),
                    Text('4,200', style: ZType.figure(22)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shades its child while [enabled]. A slow pulse normally; flat when the
/// phone asks for reduced motion.
class ZSkeleton extends StatelessWidget {
  final Widget child;
  final bool enabled;
  const ZSkeleton({super.key, required this.child, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Skeletonizer(
      enabled: enabled,
      effect: still
          ? const SolidColorEffect(color: ZaraiColors.chunaDeep)
          : const PulseEffect(from: ZaraiColors.chunaDeep, to: ZaraiColors.surface),
      child: child,
    );
  }
}

/// Nothing to show yet, and what to do about it.
class ZEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const ZEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 8.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: const BoxDecoration(color: ZaraiColors.neharSoft, shape: BoxShape.circle),
            child: Icon(icon, size: 30.sp, color: ZaraiColors.nehar),
          ),
          SizedBox(height: 14.h),
          Text(title, textAlign: TextAlign.center, style: ZType.h3),
          if (message != null) ...[
            SizedBox(height: 4.h),
            Text(message!, textAlign: TextAlign.center, style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          ],
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 16.h),
            ZButton(label: actionLabel!, onPressed: onAction, icon: ZIcons.add, expand: false),
          ],
        ],
      ),
    );
  }
}

/// Something failed to load; says so plainly and offers Retry.
class ZErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ZErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 8.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ZIcons.offline, size: 32.sp, color: ZaraiColors.matti),
          SizedBox(height: 10.h),
          Text(message, textAlign: TextAlign.center, style: ZType.bodySm),
          if (onRetry != null) ...[
            SizedBox(height: 12.h),
            ZButton.secondary(label: context.tr('retry'), onPressed: onRetry, icon: ZIcons.retry, expand: false),
          ],
        ],
      ),
    );
  }
}

/// Floating message at the bottom of the screen.
void showZSnack(BuildContext context, String message, {ZTone tone = ZTone.neutral}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: tone == ZTone.bad ? ZaraiColors.blight : ZaraiColors.neharDeep,
        content: Text(message, style: ZType.bodySm.copyWith(color: Colors.white)),
      ),
    );
}

/// Yes/no question. Returns true only when [confirmLabel] is pressed.
Future<bool> showZConfirm(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: ZType.h3),
      content: message == null ? null : Text(message, style: ZType.bodySm),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
      actions: [
        Row(
          children: [
            Expanded(
              child: ZButton.secondary(
                label: cancelLabel ?? ctx.tr('cancel'),
                onPressed: () => Navigator.pop(ctx, false),
                height: 46.h,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: ZButton(
                label: confirmLabel,
                kind: destructive ? ZButtonKind.danger : ZButtonKind.primary,
                onPressed: () => Navigator.pop(ctx, true),
                height: 46.h,
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Error alert in the app's language: what went wrong and what to do, the
/// server's own words in small print when they add something, and "Try
/// again" when [onRetry] is given and trying again can help.
Future<void> showZErrorDialog(BuildContext context, Object error, {VoidCallback? onRetry}) {
  final e = describeError(error);
  return showZAlert(
    context,
    title: e.title,
    message: e.message,
    detail: e.detail,
    retryLabel: onRetry != null && e.canRetry ? context.tr('try_again') : null,
    onRetry: onRetry,
  );
}

/// Alert with an icon, a title and a message, closed with OK. [tone] good or
/// info gives a calm icon for notices that are not failures.
Future<void> showZAlert(
  BuildContext context, {
  required String title,
  required String message,
  String? detail,
  String? retryLabel,
  VoidCallback? onRetry,
  ZTone tone = ZTone.bad,
}) async {
  if (!context.mounted) return;
  final retry = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Container(
        width: 52.w,
        height: 52.w,
        decoration: BoxDecoration(color: tone.fill, shape: BoxShape.circle),
        child: Icon(
          tone == ZTone.bad ? ZIcons.error : (tone == ZTone.good ? ZIcons.ok : ZIcons.info),
          size: 26.sp,
          color: tone.ink,
        ),
      ),
      title: Text(title, textAlign: TextAlign.center, style: ZType.h3),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center, style: ZType.body.copyWith(color: ZaraiColors.ink)),
          if (detail != null && detail.isNotEmpty) ...[
            SizedBox(height: 10.h),
            // The server answers in English only; shown small, left to right.
            Text(
              detail,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: ZType.caption.copyWith(color: ZaraiColors.matti),
            ),
          ],
        ],
      ),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
      actions: [
        Row(
          children: [
            if (retryLabel != null) ...[
              Expanded(
                child: ZButton.secondary(label: ctx.tr('ok'), onPressed: () => Navigator.pop(ctx, false), height: 46.h),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: ZButton(label: retryLabel, onPressed: () => Navigator.pop(ctx, true), height: 46.h),
              ),
            ] else
              Expanded(child: ZButton(label: ctx.tr('ok'), onPressed: () => Navigator.pop(ctx, false), height: 46.h)),
          ],
        ),
      ],
    ),
  );
  if (retry == true) onRetry?.call();
}

/// Bottom sheet with a grab handle and the page gutter.
Future<T?> showZSheet<T>(BuildContext context, {required Widget Function(BuildContext) builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: ZaraiColors.surface,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: builder(ctx),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_strings.dart';
import '../engine/crop_engine.dart';
import '../models/crop_models.dart';
import '../providers/crop_providers.dart';
import 'crop_widgets.dart';

/// Wraps a screen and, when it opens, asks the farmer about the most overdue
/// irrigation or fertiliser step they have not logged ("Wheat: did you give
/// the first irrigation?"). "Yes, done" asks for the date and logs it, which
/// moves the rest of the schedule to match (scheduleFor). Each step is asked
/// at most once a day, and only one dialog shows per screen visit.
class ProgressCheckIn extends ConsumerStatefulWidget {
  final Widget child;

  /// Only this crop (its dashboard); null = every active crop.
  final String? cropId;
  const ProgressCheckIn({super.key, required this.child, this.cropId});

  @override
  ConsumerState<ProgressCheckIn> createState() => _ProgressCheckInState();
}

class _ProgressCheckInState extends ConsumerState<ProgressCheckIn> {
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final now = ref.read(activeDashboardsProvider).valueOrNull;
      if (now != null) _maybeAsk(now);
    });
  }

  Future<void> _maybeAsk(List<CropDashboard> dashes) async {
    if (_done || !mounted) return;
    _done = true;
    final now = DateTime.now();
    final today = dateOnly(now);
    final prefs = await SharedPreferences.getInstance();
    final next = pendingCheckIns(dashes, now, cropId: widget.cropId).where((c) => prefs.getString(c.key) != today);
    final c = next.firstOrNull;
    if (c == null || !mounted) return;
    await prefs.setString(c.key, today);
    if (!mounted) return;
    await askCheckIn(context, ref, c);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<CropDashboard>>>(activeDashboardsProvider, (_, next) {
      final v = next.valueOrNull;
      if (v != null) _maybeAsk(v);
    });
    return widget.child;
  }
}

/// The check-in dialog for one step; logs it with the date the farmer picks.
Future<void> askCheckIn(BuildContext context, WidgetRef ref, CheckIn c) async {
  final lang = langOf(context);
  final t = c.task;
  final crop = c.dash.spec?.name.of(lang) ?? context.trValue(c.dash.crop.cropType);
  final late = -t.daysFrom(DateTime.now());
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr('m3_checkin_title', {'crop': crop, 'step': t.step.name.of(lang)})),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ctx.tr('m3_checkin_body', {'date': fmtDate(ctx, t.dueDate), 'n': '$late'})),
          if (t.step.detail != null) ...[
            const SizedBox(height: 8),
            Text(t.step.detail!.of(lang), style: Theme.of(ctx).textTheme.bodySmall),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('m3_checkin_not_yet'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('m3_checkin_yes'))),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  final now = DateTime.now();
  final first = c.dash.crop.sowingDate.isAfter(now) ? now : c.dash.crop.sowingDate;
  final on = await showDatePicker(
    context: context,
    helpText: context.tr('m3_checkin_when'),
    initialDate: now,
    firstDate: first,
    lastDate: now,
  );
  if (on == null || !context.mounted) return;
  await ref
      .read(cropActionsProvider.notifier)
      .log(
        cropId: c.dash.crop.id,
        type: t.kind == TaskKind.irrigation ? 'irrigation' : 'fertilizer',
        stepId: t.step.id,
        scheduledFor: t.dueDate,
        at: DateTime(on.year, on.month, on.day, 12),
      );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('m3_checkin_saved'))));
  }
}

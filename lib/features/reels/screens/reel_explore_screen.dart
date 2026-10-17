import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../providers/reels_providers.dart';
import '../widgets/reel_common.dart';
import 'reel_grid_screen.dart';

/// Find reels: search titles, filter by crop or topic, or open saved and
/// recently watched.
class ReelExploreScreen extends ConsumerStatefulWidget {
  const ReelExploreScreen({super.key});

  @override
  ConsumerState<ReelExploreScreen> createState() => _ReelExploreScreenState();
}

class _ReelExploreScreenState extends ConsumerState<ReelExploreScreen> {
  final _search = TextEditingController();
  String? _crop, _topic, _query;

  ReelFeedKey get _key => ReelFeedKey(ReelFeedKind.browse, crop: _crop, topic: _topic, query: _query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _submit(String text) {
    final q = text.trim();
    // The API searches 2–50 characters.
    if (q.isNotEmpty && q.length < 2) {
      showZSnack(context, context.tr('reels_search_short'));
      return;
    }
    setState(() => _query = q.isEmpty ? null : (q.length > 50 ? q.substring(0, 50) : q));
  }

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final tags = ref.watch(reelTagsProvider).valueOrNull;

    Widget chips(List<String> values, String? selected, ValueChanged<String?> onPick) => SizedBox(
          height: 40.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: values.length,
            separatorBuilder: (_, _) => Gap(6.w),
            itemBuilder: (_, i) {
              final v = values[i];
              final on = v == selected;
              return ChoiceChip(
                label: Text(tagLabel(context, v)),
                selected: on,
                showCheckmark: false,
                onSelected: (_) => onPick(on ? null : v),
                labelStyle: ZType.label.copyWith(color: on ? Colors.white : ZaraiColors.ink, fontSize: 13.sp),
                color: WidgetStatePropertyAll(on ? ZaraiColors.nehar : ZaraiColors.surface),
                side: BorderSide(color: on ? ZaraiColors.nehar : ZaraiColors.rule),
                shape: const StadiumBorder(),
              );
            },
          ),
        );

    final header = ZPage(
      maxWidth: 900,
      padding: EdgeInsets.only(bottom: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: _submit,
            style: ZType.body,
            decoration: InputDecoration(
              hintText: context.tr('reels_search_hint'),
              prefixIcon: Icon(ZIcons.search, size: 20.sp, color: ZaraiColors.matti),
              suffixIcon: _query == null
                  ? null
                  : IconButton(
                      tooltip: context.tr('clear'),
                      onPressed: () {
                        _search.clear();
                        _submit('');
                      },
                      icon: Icon(ZIcons.close, size: 18.sp),
                    ),
            ),
          ),
          Gap(10.h),
          Row(
            children: [
              Expanded(
                child: ZButton.tonal(
                  label: context.tr('reels_saved'),
                  icon: ZIcons.save,
                  height: 42,
                  onPressed: () => _push(ReelGridScreen(
                    title: context.tr('reels_saved'),
                    feed: ReelFeedKey.saved,
                    emptyText: context.tr('reels_saved_empty'),
                  )),
                ),
              ),
              Gap(8.w),
              Expanded(
                child: ZButton.tonal(
                  label: context.tr('reels_recent'),
                  icon: ZIcons.history,
                  height: 42,
                  onPressed: () => _push(ReelGridScreen(
                    title: context.tr('reels_recent'),
                    feed: ReelFeedKey.recent,
                    emptyText: context.tr('reels_recent_empty'),
                  )),
                ),
              ),
            ],
          ),
          if (tags != null && tags.cropTags.isNotEmpty) ...[
            Gap(14.h),
            Text(context.tr('reels_by_crop'), style: ZType.label),
            Gap(6.h),
            chips(tags.cropTags, _crop, (v) => setState(() => _crop = v)),
          ],
          if (tags != null && tags.topicTags.isNotEmpty) ...[
            Gap(10.h),
            Text(context.tr('reels_by_topic'), style: ZType.label),
            Gap(6.h),
            chips(tags.topicTags, _topic, (v) => setState(() => _topic = v)),
          ],
        ],
      ),
    );

    return ZScaffold(
      title: context.tr('reels_explore'),
      body: ReelGrid(
        key: ValueKey(_key),
        feed: _key,
        header: header,
        emptyText: context.tr('reels_no_match'),
      ),
    );
  }
}

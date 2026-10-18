import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../district_coords.dart';
import '../models/insight_models.dart';
import '../providers/insights_providers.dart';
import 'insight_common.dart';

/// Status colours for demand (SDS FR6.2: green low, amber moderate, red
/// high); always shown with the level's name, never colour alone.
(ZTone, Color) demandLook(DemandLevel l) => switch (l) {
      DemandLevel.low => (ZTone.good, const Color(0xFF12B76A)),
      DemandLevel.moderate => (ZTone.warn, const Color(0xFFF79009)),
      DemandLevel.high => (ZTone.bad, const Color(0xFFD92D20)),
    };

/// Where our listings are and how many buyers are negotiating on them, per
/// district (SDS FR6.2, FR7.3). A map of Punjab and Sindh, then the same
/// numbers as a list.
class DemandMapCard extends ConsumerStatefulWidget {
  final String crop; // AMIS crop; the map filters on the listing crop
  /// Off in widget tests, which have no network for map tiles.
  final bool showTiles;
  const DemandMapCard({super.key, required this.crop, this.showTiles = true});

  @override
  ConsumerState<DemandMapCard> createState() => _DemandMapCardState();
}

class _DemandMapCardState extends ConsumerState<DemandMapCard> {
  bool _allCrops = false;

  @override
  Widget build(BuildContext context) {
    final listingCrop = listingCropFor(widget.crop);
    final filter = _allCrops ? null : listingCrop;
    final map = ref.watch(demandMapProvider(filter));
    final cropName = context.trValue(listingCrop);

    return InsightCard(
      icon: ZIcons.field,
      title: context.tr('mi_demand_title'),
      subtitle: context.tr('mi_demand_sub'),
      children: [
        ZChoiceChips<bool>(
          options: const [false, true],
          selected: _allCrops,
          labelOf: (all) => all ? context.tr('mi_all_crops') : cropName,
          onSelected: (all) => setState(() => _allCrops = all),
        ),
        Gap(12.h),
        map.when(
          skipLoadingOnRefresh: true,
          loading: () => const InsightPlaceholder(height: 300),
          error: (e, _) => InsightPlaceholder(
            error: describeError(e).message,
            onRetry: () => ref.invalidate(demandMapProvider(filter)),
          ),
          data: (m) {
            if (m.regions.isEmpty) {
              return InsightPlaceholder(
                empty: _allCrops ? context.tr('mi_demand_empty_all') : context.tr('mi_demand_empty', {'crop': cropName}),
              );
            }
            final placed = [
              for (final r in m.regions)
                if (districtLatLng(r.district) case final p?) (r, p),
            ];
            final most = m.regions.fold<int>(1, (n, r) => math.max(n, r.listings));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(ZaraiRadius.small),
                  child: SizedBox(
                    height: 300,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: punjabSindhCentre,
                        initialZoom: 5.6,
                        minZoom: 4.5,
                        maxZoom: 10,
                        backgroundColor: ZaraiColors.chunaDeep,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
                        ),
                      ),
                      children: [
                        if (widget.showTiles)
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.zarailink.zarailink_app',
                            maxNativeZoom: 19,
                          ),
                        CircleLayer(
                          circles: [
                            for (final (r, p) in placed)
                              CircleMarker(
                                point: p,
                                // area grows with the number of listings
                                radius: 8 + 16 * math.sqrt(r.listings / most),
                                color: demandLook(r.level).$2.withValues(alpha: 0.8),
                                borderColor: Colors.white,
                                borderStrokeWidth: 2,
                              ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            for (final (r, p) in placed)
                              Marker(
                                point: p,
                                width: 110,
                                height: 18,
                                alignment: const Alignment(0, 3.2),
                                child: _MapLabel(text: context.trValue(r.district)),
                              ),
                          ],
                        ),
                        if (widget.showTiles)
                          const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
                      ],
                    ),
                  ),
                ),
                Gap(10.h),
                Wrap(
                  spacing: 14.w,
                  runSpacing: 4.h,
                  children: [for (final l in DemandLevel.values) _LegendDot(level: l)],
                ),
                Gap(14.h),
                Text(context.tr('mi_demand_table'), style: ZType.label),
                Gap(4.h),
                for (final r in m.regions) _DemandRow(region: r),
                if (m.regions.any((r) => r.isOther)) ...[
                  Gap(8.h),
                  Text(context.tr('mi_other_note'), style: ZType.caption),
                ],
                if (m.generatedAt != null) ...[
                  Gap(6.h),
                  Text(context.tr('mi_updated', {'date': dayText(context, m.generatedAt)}), style: ZType.caption),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MapLabel extends StatelessWidget {
  final String text;
  const _MapLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(4)),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: ZaraiColors.ink, height: 1.3),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final DemandLevel level;
  const _LegendDot({required this.level});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: demandLook(level).$2, shape: BoxShape.circle),
        ),
        Gap(6.w),
        Text(context.tr('mi_demand_${level.name}'), style: ZType.caption),
      ],
    );
  }
}

class _DemandRow extends StatelessWidget {
  final DemandRegion region;
  const _DemandRow({required this.region});

  @override
  Widget build(BuildContext context) {
    final (tone, dot) = demandLook(region.level);
    final name = region.isOther ? context.tr('mi_other') : context.trValue(region.district);
    return Container(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: ZaraiColors.rule))),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          Gap(10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.label),
                Text(
                  context.tr('mi_demand_counts', {'listings': '${region.listings}', 'demand': '${region.demand}'}),
                  style: ZType.caption,
                ),
              ],
            ),
          ),
          Gap(8.w),
          ZStatusPill(label: context.tr('mi_demand_${region.level.name}'), tone: tone),
        ],
      ),
    );
  }
}

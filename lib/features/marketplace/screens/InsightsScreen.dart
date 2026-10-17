import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../mandi_rates.dart';
import '../widgets/mandi_board.dart';
import '../widgets/market_widgets.dart';
import '../widgets/rate_range_chart.dart';

class Insightscreen extends ConsumerStatefulWidget {
  final String? spokenCrop;
  const Insightscreen({super.key, this.spokenCrop});

  @override
  ConsumerState<Insightscreen> createState() => InsightState();
}

class InsightState extends ConsumerState<Insightscreen> {
  bool _spoken = false;

  void _speakRate(List<CropRate> rates) {
    final crop = widget.spokenCrop;
    if (_spoken || crop == null) return;
    _spoken = true;
    final name = context.trValue(crop[0].toUpperCase() + crop.substring(1));
    final r = rateFor(rates, crop);
    final text = r == null
        ? context.tr('rate_none', {'crop': name})
        : context.tr('rate_spoken', {'crop': name, 'avg': r.avg.toStringAsFixed(0), 'n': '${r.listings}'});
    unawaited(speakAloud(ref.read(voiceServiceProvider), text));
  }

  @override
  Widget build(BuildContext context) {
    final rates = ref.watch(mandiRatesProvider);
    final list = rates.valueOrNull;
    // Speak once, as soon as the rates are on screen.
    if (list != null && !_spoken && widget.spokenCrop != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _speakRate(list);
      });
    }

    return ZScaffold(
      title: context.tr('screen_insights'),
      body: ZScrollBody(
        onRefresh: () => ref.refresh(mandiRatesProvider.future),
        children: [
          Text(context.tr('rates_sub'), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          Gap(14.h),
          ZAsyncView<List<CropRate>>(
            value: rates,
            onRetry: () => ref.invalidate(mandiRatesProvider),
            isEmpty: (l) => l.isEmpty,
            empty: ZEmptyState(icon: ZIcons.chart, title: context.tr('no_listings_found')),
            loading: const MandiBoard(
              body: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator(color: ZaraiColors.sarson)),
              ),
            ),
            data: (l) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [RateRangeChart(rates: l), Gap(16.h), MandiBoard(rates: l, showRange: true)],
            ),
          ),
          Gap(10.h),
          Text(
            context.tr('rates_total', {
              'n': '${list?.fold<int>(0, (n, r) => n + r.listings) ?? 0}',
              'qty': rs(list?.fold<double>(0, (q, r) => q + r.availableMaund) ?? 0),
            }),
            style: ZType.caption,
          ),
        ],
      ),
    );
  }
}

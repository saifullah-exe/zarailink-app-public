import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/farm_plot_provider.dart';
import 'package:zarailink_app/features/auth/providers/plot_form_provider.dart';
import 'package:zarailink_app/features/auth/providers/profile_form_provider.dart' show LocationResult;
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.6 — Register a field (optional; Skip goes to the dashboard).
class FarmPlotRegistrationScreen extends ConsumerStatefulWidget {
  const FarmPlotRegistrationScreen({super.key});

  @override
  ConsumerState<FarmPlotRegistrationScreen> createState() => _FarmPlotRegistrationScreenState();
}

class _FarmPlotRegistrationScreenState extends ConsumerState<FarmPlotRegistrationScreen> {
  final _name = TextEditingController();
  final _area = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    super.dispose();
  }

  bool get _ready => _name.text.trim().isNotEmpty && (double.tryParse(_area.text.trim()) ?? 0) > 0;

  void _toDashboard() =>
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainPage()), (_) => false);

  Future<void> _register() async {
    if (!_ready) return;
    final form = ref.read(plotFormProvider);
    await ref.read(farmPlotProvider.notifier).createPlot(
          plotName: _name.text.trim(),
          areaAcres: double.tryParse(_area.text.trim()),
          soilType: form.soilType,
          gpsLat: form.lat,
          gpsLng: form.lng,
        );
  }

  Future<void> _detect() async {
    final r = await ref.read(plotFormProvider.notifier).detect();
    if (!mounted || r == LocationResult.ok) return;
    final key = switch (r) {
      LocationResult.serviceOff => 'loc_service_off',
      LocationResult.denied => 'loc_denied',
      LocationResult.deniedForever => 'loc_denied_forever',
      _ => 'loc_failed',
    };
    showZSnack(context, context.tr(key), tone: ZTone.bad);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<FarmPlotState>(farmPlotProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        showZSnack(context, next.error!, tone: ZTone.bad);
        ref.read(farmPlotProvider.notifier).clearError();
      }
      if (!next.isSuccess) return;
      ref.read(farmPlotProvider.notifier).resetSuccess();
      showZSnack(context, context.tr('plot_registered', {'name': _name.text.trim()}), tone: ZTone.good);
      _toDashboard();
    });
    final plots = ref.watch(farmPlotProvider);
    final form = ref.watch(plotFormProvider);
    final fields = Listenable.merge([_name, _area]);

    String coord(double? v) => v == null ? context.tr('not_detected') : v.toStringAsFixed(5);

    return ZScaffold(
      title: '',
      actions: [TextButton(onPressed: _toDashboard, child: Text(context.tr('skip')))],
      body: ZScrollBody(
        children: [
          AuthHeader(title: context.tr('new_field'), subtitle: context.tr('plot_help'), step: 3, totalSteps: 4),
          ZField(
            label: context.tr('plot_name'),
            controller: _name,
            hint: context.tr('plot_name_hint'),
            icon: ZIcons.field,
            textInputAction: TextInputAction.next,
          ),
          Gap(16.h),
          LayoutBuilder(
            builder: (context, box) {
              final area = ZField(
                label: context.tr('area_acres'),
                controller: _area,
                hint: '2.5',
                icon: ZIcons.ruler,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}(\.\d{0,2})?'))],
                textDirection: TextDirection.ltr,
              );
              final soil = ZDropdown<String>(
                label: context.tr('soil_type'),
                value: form.soilType,
                items: plotSoilTypes,
                itemLabel: context.trValue,
                onChanged: ref.read(plotFormProvider.notifier).setSoil,
              );
              if (box.maxWidth < 420) return Column(children: [area, Gap(16.h), soil]);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: area), Gap(12.w), Expanded(child: soil)],
              );
            },
          ),
          Gap(24.h),
          Text(context.tr('gps_coords').replaceAll('\n', ' '), style: ZType.h3),
          Gap(8.h),
          ZPanel(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            child: Column(
              children: [
                ZInfoRow(icon: ZIcons.location, label: context.tr('latitude'), value: coord(form.lat), valueDirection: TextDirection.ltr),
                const Divider(height: 1),
                ZInfoRow(icon: ZIcons.location, label: context.tr('longitude'), value: coord(form.lng), valueDirection: TextDirection.ltr),
              ],
            ),
          ),
          Gap(10.h),
          ZButton.tonal(
            label: context.tr('detect_loc_short'),
            icon: ZIcons.location,
            loading: form.detecting,
            onPressed: _detect,
          ),
          Gap(20.h),
          ZBanner(
            tone: ZTone.warn,
            message: context.tr('plot_limit') +
                switch (plots.plots.length) {
                  0 => '',
                  1 => context.tr('plot_count_one'),
                  final n => context.tr('plot_count_many', {'n': '$n'}),
                },
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ListenableBuilder(
            listenable: fields,
            builder: (context, _) => ZButton(
              label: context.tr('register_plot'),
              loading: plots.isLoading,
              onPressed: _ready ? _register : null,
            ),
          ),
        ],
      ),
    );
  }
}

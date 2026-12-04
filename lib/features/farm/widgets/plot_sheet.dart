import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/farm_plot.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/providers/plot_form_provider.dart';
import '../../auth/providers/profile_form_provider.dart' show LocationResult;
import '../../auth/repositories/user_repository.dart';
import '../providers/plots_provider.dart';

/// Opens the add-plot sheet ([plot] null) or the edit sheet. Returns the
/// saved plot, or null when closed.
Future<FarmPlot?> showPlotSheet(BuildContext context, {FarmPlot? plot}) =>
    showZSheet<FarmPlot>(context, builder: (_) => _PlotSheet(plot: plot));

/// Asks, then deletes [plot]. A plot with a crop still on it cannot go
/// (409 plot_has_active_crop): the farmer is told to harvest it first.
Future<bool> confirmDeletePlot(BuildContext context, WidgetRef ref, FarmPlot plot) async {
  final ok = await showZConfirm(
    context,
    title: context.tr('plot_delete_q', {'name': plot.plotName}),
    message: context.tr('plot_delete_body'),
    confirmLabel: context.tr('delete'),
    destructive: true,
  );
  if (!ok || !context.mounted) return false;
  try {
    await UserRepository.instance.deleteFarmPlot(plot.id);
    refreshPlots(ref.invalidate);
    if (context.mounted) showZSnack(context, context.tr('plot_deleted'), tone: ZTone.good);
    return true;
  } catch (e) {
    if (!context.mounted) return false;
    if (e is ApiException && e.statusCode == 409) {
      final crop = plot.activeCrop == null ? '' : context.trValue(_cap(plot.activeCrop!.cropType));
      await showZAlert(
        context,
        title: context.tr('err_t_cannot'),
        message: context.tr('plot_busy_delete', {'crop': crop}),
        tone: ZTone.warn,
      );
    } else {
      await showZErrorDialog(context, e);
    }
    return false;
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _PlotSheet extends ConsumerStatefulWidget {
  final FarmPlot? plot;
  const _PlotSheet({this.plot});

  @override
  ConsumerState<_PlotSheet> createState() => _PlotSheetState();
}

class _PlotSheetState extends ConsumerState<_PlotSheet> {
  late final _name = TextEditingController(text: widget.plot?.plotName ?? '');
  late final _area = TextEditingController(
    text: widget.plot?.areaAcres == null ? '' : _num(widget.plot!.areaAcres!),
  );
  String? _soil;
  double? _lat, _lng;
  bool _detecting = false;
  bool _saving = false;

  static String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void initState() {
    super.initState();
    final p = widget.plot;
    _soil = p?.soilType != null && plotSoilTypes.contains(p!.soilType) ? p.soilType : (p == null ? 'Loam' : null);
    _lat = p?.gpsLat;
    _lng = p?.gpsLng;
  }

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _detect() async {
    setState(() => _detecting = true);
    final form = ref.read(plotFormProvider.notifier);
    final r = await form.detect();
    if (!mounted) return;
    final s = ref.read(plotFormProvider);
    setState(() {
      _detecting = false;
      if (r == LocationResult.ok) {
        _lat = s.lat;
        _lng = s.lng;
      }
    });
    if (r != LocationResult.ok) {
      final key = switch (r) {
        LocationResult.serviceOff => 'loc_service_off',
        LocationResult.denied => 'loc_denied',
        LocationResult.deniedForever => 'loc_denied_forever',
        _ => 'loc_failed',
      };
      showZSnack(context, context.tr(key), tone: ZTone.bad);
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final area = double.tryParse(_area.text.trim());
    if (name.isEmpty) {
      showZSnack(context, context.tr('plot_err_name'), tone: ZTone.bad);
      return;
    }
    if (area == null || area <= 0) {
      showZSnack(context, context.tr('plot_err_area'), tone: ZTone.bad);
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = UserRepository.instance;
      final p = widget.plot;
      final saved = p == null
          ? await repo.createFarmPlot(plotName: name, areaAcres: area, soilType: _soil, gpsLat: _lat, gpsLng: _lng)
          : await repo.updateFarmPlot(
              p.id,
              plotName: name == p.plotName ? null : name,
              areaAcres: area == p.areaAcres ? null : area,
              soilType: _soil == p.soilType ? null : _soil,
              gpsLat: _lat == p.gpsLat ? null : _lat,
              gpsLng: _lng == p.gpsLng ? null : _lng,
            );
      refreshPlots(ref.invalidate);
      if (!mounted) return;
      Navigator.pop(context, saved);
      showZSnack(context, context.tr(p == null ? 'plot_registered' : 'plot_saved', {'name': name}), tone: ZTone.good);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showZErrorDialog(context, e, onRetry: _save);
    }
  }

  @override
  Widget build(BuildContext context) {
    String coord(double? v) => v == null ? context.tr('not_detected') : v.toStringAsFixed(5);
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr(widget.plot == null ? 'new_field' : 'plot_edit'), style: ZType.h2),
            Gap(14.h),
            ZField(
              label: context.tr('plot_name'),
              controller: _name,
              hint: context.tr('plot_name_hint'),
              icon: ZIcons.field,
              textInputAction: TextInputAction.next,
            ),
            Gap(12.h),
            ZField(
              label: context.tr('area_acres'),
              controller: _area,
              hint: '2.5',
              icon: ZIcons.ruler,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}(\.\d{0,2})?'))],
              textDirection: TextDirection.ltr,
            ),
            Gap(12.h),
            ZDropdown<String>(
              label: context.tr('soil_type'),
              value: _soil,
              items: plotSoilTypes,
              itemLabel: context.trValue,
              onChanged: (v) => setState(() => _soil = v),
            ),
            Gap(12.h),
            ZPanel(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              child: Column(
                children: [
                  ZInfoRow(icon: ZIcons.location, label: context.tr('latitude'), value: coord(_lat), valueDirection: TextDirection.ltr),
                  const Divider(height: 1),
                  ZInfoRow(icon: ZIcons.location, label: context.tr('longitude'), value: coord(_lng), valueDirection: TextDirection.ltr),
                ],
              ),
            ),
            Gap(4.h),
            Text(context.tr('plot_gps_why'), style: ZType.caption),
            Gap(8.h),
            ZButton.tonal(
              label: context.tr('detect_loc_short'),
              icon: ZIcons.location,
              loading: _detecting,
              onPressed: _detect,
            ),
            Gap(16.h),
            ZButton(label: context.tr('save'), icon: ZIcons.check, loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

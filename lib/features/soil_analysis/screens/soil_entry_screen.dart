import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/farm_plot.dart';
import '../../../core/services/api_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/soil_models.dart';
import '../providers/soil_providers.dart';
import '../widgets/soil_widgets.dart';
import 'soil_result_screen.dart';

/// Everything one analysis needs, carried to the result screen for saving.
class SoilDraft {
  final FarmPlot plot;
  final Map<String, dynamic> values;
  final SoilCropContext crop;
  final String inputType; // scan | manual
  final String? sampleDate; // YYYY-MM-DD
  final String? labName;

  const SoilDraft({
    required this.plot,
    required this.values,
    required this.crop,
    required this.inputType,
    this.sampleDate,
    this.labName,
  });
}

/// The confirm screen after a scan (low-confidence values highlighted,
/// unreadable ones left empty), or manual entry when [prefill] is null
/// (FR2.5). Leads to the advice preview.
class SoilEntryScreen extends ConsumerStatefulWidget {
  final FarmPlot plot;
  final ScanPrefill? prefill;
  final List<String> notes; // the parser's warnings, in the farmer's language
  const SoilEntryScreen({super.key, required this.plot, this.prefill, this.notes = const []});

  @override
  ConsumerState<SoilEntryScreen> createState() => _SoilEntryScreenState();
}

class _SoilEntryScreenState extends ConsumerState<SoilEntryScreen> {
  late final Map<String, TextEditingController> _c = {
    for (final f in labFields) f.key: TextEditingController(text: _initial(f.key)),
  };
  late final _lab = TextEditingController(text: widget.prefill?.labName ?? '');
  final _rain = TextEditingController();
  late String _ecUnit = widget.prefill?.ecUnit ?? 'dS/m';
  String _phMethod = 'unknown', _pMethod = 'unknown', _kMethod = 'unknown';
  String? _crop;
  String? _variety;
  bool _irrigated = true;
  DateTime? _sampleDate;
  late bool _more = labFields.any((f) => !f.common && _c[f.key]!.text.isNotEmpty);
  Map<String, String> _errors = {};
  bool _busy = false;

  String _initial(String key) {
    final v = widget.prefill?.values[key];
    return v == null ? '' : fmtSoil(v);
  }

  @override
  void initState() {
    super.initState();
    _sampleDate = DateTime.tryParse(widget.prefill?.sampleDate ?? '');
    if (_sampleDate != null && _sampleDate!.isAfter(DateTime.now())) _sampleDate = null;
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _lab.dispose();
    _rain.dispose();
    super.dispose();
  }

  Map<String, double?> get _numbers => {
        for (final e in _c.entries) e.key: double.tryParse(e.value.text.trim().replaceAll(',', '.')),
      };

  String _apiDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  SoilDraft? _draft() {
    final nums = _numbers;
    // Typed text that is not a number.
    final bad = {
      for (final e in _c.entries)
        if (e.value.text.trim().isNotEmpty && nums[e.key] == null) e.key: 'soil_err_number',
    };
    final errors = {...checkLabValues(nums), ...bad};
    setState(() => _errors = errors);
    if (errors.isNotEmpty) {
      if (errors.keys.any((k) => !(labFieldOf(k)?.common ?? true))) setState(() => _more = true);
      showZSnack(context, context.tr('soil_err_fix'), tone: ZTone.bad);
      return null;
    }
    final values = <String, dynamic>{
      for (final e in nums.entries)
        if (e.value != null) e.key: e.value,
    };
    if (values.isEmpty) {
      showZSnack(context, context.tr('soil_err_empty'), tone: ZTone.bad);
      return null;
    }
    if (values.containsKey('ec')) values['ec_unit'] = _ecUnit;
    if (values.containsKey('ph')) values['ph_method'] = _phMethod;
    if (values.containsKey('p_mgkg')) values['p_method'] = _pMethod;
    if (values.containsKey('k_mgkg')) values['k_method'] = _kMethod;
    final varieties = soilVarieties[_crop];
    return SoilDraft(
      plot: widget.plot,
      values: values,
      crop: SoilCropContext(
        crop: _crop,
        variety: varieties != null && varieties.contains(_variety) ? _variety : null,
        irrigated: _irrigated,
        rainfallMm: _crop == 'wheat' && !_irrigated ? double.tryParse(_rain.text.trim()) : null,
      ),
      inputType: widget.prefill == null ? 'manual' : 'scan',
      sampleDate: _sampleDate == null ? null : _apiDate(_sampleDate!),
      labName: _lab.text.trim().isEmpty ? null : _lab.text.trim(),
    );
  }

  Future<void> _preview() async {
    final d = _draft();
    if (d == null) return;
    setState(() => _busy = true);
    try {
      final result = await ref.read(soilApiProvider).advice(
            values: d.values,
            crop: d.crop,
            plotId: d.plot.id,
            lang: ref.read(soilLangProvider),
          );
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.push(context, MaterialPageRoute(builder: (_) => SoilResultScreen.preview(draft: d, result: result)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      // 422 names the field (detail[].loc): mark it.
      if (e is ApiException && e.statusCode == 422) {
        final field = labFields.map((f) => f.key).where((k) => e.message.contains("'$k'") || e.message.contains('"$k"') || e.message.contains(', $k]')).firstOrNull;
        if (field != null) setState(() => _errors = {field: 'soil_err_range'});
      }
      showZErrorDialog(context, e, onRetry: _preview);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _sampleDate ?? now,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
    );
    if (picked != null) setState(() => _sampleDate = picked);
  }

  Widget _field(LabField f) {
    final p = widget.prefill;
    final low = p?.lowConfidence.contains(f.key) ?? false;
    final unreadable = p?.unreadable.contains(f.key) ?? false;
    final err = _errors[f.key];
    final field = ZField(
      label: context.tr(f.labelKey),
      controller: _c[f.key],
      hint: unreadable ? context.tr('soil_unreadable_hint') : null,
      helper: low ? context.tr('soil_low_conf') : (unreadable ? context.tr('soil_unreadable') : null),
      errorText: err == null ? null : context.tr(err),
      keyboardType: TextInputType.numberWithOptions(decimal: true, signed: f.signed),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(f.signed ? r'^-?[0-9.,]*' : r'^[0-9.,]*'))],
      textDirection: TextDirection.ltr,
      suffix: f.unit.isEmpty
          ? null
          : Padding(
              padding: EdgeInsetsDirectional.only(end: 12.w, top: 14.h),
              child: Text(f.unit, style: ZType.caption),
            ),
      onChanged: (_) {
        if (_errors.containsKey(f.key)) setState(() => _errors = {..._errors}..remove(f.key));
      },
    );
    if (!low) return field;
    // FR2.2: values read with 0.60–0.80 confidence are highlighted.
    return Container(
      padding: EdgeInsets.all(8.w),
      decoration: BoxDecoration(color: ZTone.warn.fill, borderRadius: BorderRadius.circular(ZaraiRadius.card)),
      child: field,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scanned = widget.prefill != null;
    final varieties = soilVarieties[_crop];
    final common = labFields.where((f) => f.common).toList();
    final extra = labFields.where((f) => !f.common).toList();

    Widget dropdown(String label, String value, List<String> items, ValueChanged<String> set) => ZDropdown<String>(
          label: label,
          value: value,
          items: items,
          itemLabel: (v) => v == 'unknown' ? context.tr('soil_method_unknown') : v,
          onChanged: (v) {
            if (v != null) setState(() => set(v));
          },
        );

    return ZScaffold(
      title: context.tr(scanned ? 'soil_confirm_title' : 'soil_type_values'),
      body: ZScrollBody(
        children: [
          ZBanner(
            tone: scanned ? ZTone.warn : ZTone.info,
            icon: scanned ? ZIcons.eye : ZIcons.info,
            message: context.tr(scanned ? 'soil_confirm_body' : 'soil_manual_body'),
          ),
          if (widget.notes.isNotEmpty) ...[Gap(8.h), SoilNotes(lines: widget.notes)],
          Gap(16.h),
          ZSectionHeader(title: context.tr('soil_values_title'), subtitle: widget.plot.plotName),
          for (final f in common) ...[
            _field(f),
            if (f.key == 'ec') ...[Gap(6.h), dropdown(context.tr('soil_ec_unit'), _ecUnit, ecUnits, (v) => _ecUnit = v)],
            Gap(12.h),
          ],
          TextButton.icon(
            onPressed: () => setState(() => _more = !_more),
            icon: Icon(_more ? Icons.expand_less : Icons.expand_more, size: 20.sp),
            label: Text(context.tr(_more ? 'soil_fewer_values' : 'soil_more_values')),
          ),
          if (_more) ...[
            for (final f in extra) ...[_field(f), Gap(12.h)],
            dropdown(context.tr('soil_ph_method'), _phMethod, phMethods, (v) => _phMethod = v),
            Gap(12.h),
            dropdown(context.tr('soil_p_method'), _pMethod, pMethods, (v) => _pMethod = v),
            Gap(12.h),
            dropdown(context.tr('soil_k_method'), _kMethod, kMethods, (v) => _kMethod = v),
            Gap(12.h),
          ],
          Gap(12.h),
          ZSectionHeader(title: context.tr('soil_crop_title'), subtitle: context.tr('soil_crop_sub')),
          ZChoiceChips<String?>(
            options: const [...soilCrops, null],
            selected: _crop,
            labelOf: (c) => c == null ? context.tr('soil_crop_none') : soilCropLabel(context, c),
            onSelected: (c) => setState(() {
              _crop = c;
              _variety = soilVarieties[c]?.length == 1 ? soilVarieties[c]!.first : null;
            }),
          ),
          if (varieties != null) ...[
            Gap(12.h),
            Text(context.tr('soil_variety'), style: ZType.label),
            Gap(6.h),
            ZChoiceChips<String>(
              options: varieties,
              selected: _variety,
              labelOf: (v) => context.tr('soil_var_$v'),
              onSelected: (v) => setState(() => _variety = v),
            ),
          ],
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _irrigated,
            onChanged: (v) => setState(() => _irrigated = v),
            activeTrackColor: ZaraiColors.nehar,
            title: Text(context.tr('soil_irrigated'), style: ZType.label),
            subtitle: Text(context.tr('soil_irrigated_sub'), style: ZType.caption),
          ),
          if (_crop == 'wheat' && !_irrigated) ...[
            ZField(
              label: context.tr('soil_rainfall'),
              controller: _rain,
              helper: context.tr('soil_rainfall_help'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^[0-9.]*'))],
              textDirection: TextDirection.ltr,
            ),
            Gap(12.h),
          ],
          Gap(12.h),
          ZSectionHeader(title: context.tr('soil_report_info')),
          ZField(label: context.tr('soil_lab_name'), controller: _lab, icon: ZIcons.lab),
          Gap(12.h),
          ZPanel(
            onTap: _pickDate,
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
            child: Row(
              children: [
                Icon(ZIcons.calendar, color: ZaraiColors.nehar, size: 22.sp),
                Gap(12.w),
                Expanded(
                  child: Text(
                    _sampleDate == null
                        ? context.tr('soil_sample_date')
                        : MaterialLocalizations.of(context).formatMediumDate(_sampleDate!),
                    style: ZType.body,
                  ),
                ),
                Text(context.tr('m3_change'), style: ZType.label.copyWith(color: ZaraiColors.nehar)),
              ],
            ),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [ZButton(label: context.tr('soil_see_advice'), icon: ZIcons.chart, loading: _busy, onPressed: _preview)],
      ),
    );
  }
}

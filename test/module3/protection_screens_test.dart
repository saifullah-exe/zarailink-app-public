import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/crop/engine/crop_engine.dart';
import 'package:zarailink_app/features/crop/engine/crop_protection.dart';
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/crop/models/crop_protection.dart';
import 'package:zarailink_app/features/crop/providers/crop_providers.dart';
import 'package:zarailink_app/features/crop/screens/crop_dashboard_screen.dart';
import 'package:zarailink_app/features/crop/screens/crop_hub_screen.dart';
import 'package:zarailink_app/features/crop/screens/crop_plan_screen.dart';

/// The plant-protection screens: the treatment card on the dashboard, the
/// Move date and Report a problem sheets, the Sprays filter and the guide's
/// Pests & diseases section, in English and Urdu on a 360 px phone.

late CropCalendar cal;
late ProtectionBook book;

class _Actions extends CropActionsNotifier {
  @override
  Future<List<CropAction>> build() async => const [];
}

class _Crops extends CropsNotifier {
  @override
  Future<List<Crop>> build() async => [_wheat()];
}

class _Dismissed extends DismissedNotifier {
  @override
  Future<List<DismissedAlert>> build() async => const [];
}

final _now = DateTime.now();
final _today = day(_now);

Crop _wheat() => Crop(
  id: 'bbbb2222-crop',
  cropType: 'Wheat',
  plotName: 'North field',
  sowingDate: _today,
  createdAt: _today,
  updatedAt: _now,
);

/// Wheat with yellow rust found by a leaf scan this morning.
CropDashboard _dash() => buildDashboard(
  crop: _wheat(),
  calendar: cal,
  actions: const [],
  now: _now,
  protection: book,
  problems: [ProblemEvent(at: _today.add(const Duration(hours: 9)), source: 'scan', label: 'Yellow Rust')],
);

Future<void> _pump(WidgetTester tester, Widget home, String lang, CropDashboard d) async {
  tester.view.physicalSize = const Size(360, 760) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  currentLang = lang;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cropCalendarProvider.overrideWith((_) async => cal),
        protectionBookProvider.overrideWith((_) async => book),
        cropDashboardProvider.overrideWith((ref, id) async => d),
        activeDashboardsProvider.overrideWith((_) async => [d]),
        farmerAreaProvider.overrideWith((_) async => const FarmerArea('Punjab', null)),
        cropActionsProvider.overrideWith(_Actions.new),
        dismissedAlertsProvider.overrideWith(_Dismissed.new),
        cropsProvider.overrideWith(_Crops.new),
        weatherOutlookProvider.overrideWith((_) async => null),
        areaAlertsProvider.overrideWith((_) async => const <CropAlert>[]),
      ],
      child: ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (_, child) => MaterialApp(
          locale: Locale(lang),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: child,
        ),
        child: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
    book = ProtectionBook.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_protection.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the yellow rust course is running with a medicine', () {
    final d = _dash();
    expect(d.activeCourses, hasLength(1));
    expect(d.activeCourses.single.product?.id, 'propiconazole');
  });

  for (final lang in ['en', 'ur']) {
    testWidgets('dashboard ($lang): treatment card with medicine, dose, sprays and Move date', (tester) async {
      final d = _dash();
      final course = d.activeCourses.single;
      await _pump(tester, const CropDashboardScreen(cropId: 'bbbb2222-crop'), lang, d);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text(tr('m3_pp_title')), 300, scrollable: list);
      expect(find.text(tr('m3_pp_report')), findsWidgets);
      await tester.scrollUntilVisible(find.text(tr('m3_pp_medicine')), 300, scrollable: list);
      expect(find.text(course.problem!.name.of(lang)), findsWidgets);
      expect(find.text(course.product!.name.of(lang)), findsWidgets);
      expect(find.text(course.product!.dose.of(lang)), findsWidgets);
      final firstSpray = course.tasks.firstWhere((t) => t.kind == TaskKind.spray);
      await tester.scrollUntilVisible(find.text(firstSpray.step.name.of(lang)), 300, scrollable: list);
      expect(tester.takeException(), isNull);

      // Move date: reasons, dates, save button.
      final move = find.text(tr('m3_mv_button'));
      await _tap(tester, move.first);
      await tester.pumpAndSettle();
      expect(find.text(tr('m3_mv_why')), findsOneWidget);
      expect(find.text(tr('m3_mv_reason_flood')), findsOneWidget);
      expect(find.text(tr('m3_mv_reason_no_canal_water')), findsOneWidget);
      await tester.tap(find.text(tr('m3_mv_reason_flood')));
      await tester.pumpAndSettle();
      expect(find.textContaining(tr('m3_mv_hint', {'n': '${cal.reschedule.maxDaysAhead}'})), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('report a problem ($lang): lists what the farmer can report for wheat', (tester) async {
      final d = _dash();
      await _pump(tester, const CropDashboardScreen(cropId: 'bbbb2222-crop'), lang, d);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text(tr('m3_pp_title')), 300, scrollable: list);
      await _tap(tester, find.text(tr('m3_pp_report')).first);
      await tester.pumpAndSettle();
      expect(find.text(tr('m3_pp_report_title', {'crop': cal.specFor('Wheat')!.name.of(lang)})), findsOneWidget);
      final first = book.problemsOf('wheat').firstWhere((p) => p.canReport);
      expect(find.text(first.name.of(lang)), findsWidgets);
      expect(find.text(tr('m3_pp_not_listed')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('plan ($lang): Sprays filter shows the treatment steps', (tester) async {
      final d = _dash();
      await _pump(tester, const CropPlanScreen(cropId: 'bbbb2222-crop', initialTab: 1), lang, d);
      await _tap(tester, find.text(tr('m3_sp_filter_protection')));
      final spray = d.activeCourses.single.tasks.firstWhere((t) => t.kind == TaskKind.spray);
      expect(find.text(spray.step.name.of(lang)), findsWidgets);
      expect(find.text(tr('m3_mv_button')), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('chart ($lang): spray lane renders', (tester) async {
      await _pump(tester, const CropPlanScreen(cropId: 'bbbb2222-crop', initialTab: 0), lang, _dash());
      expect(tester.takeException(), isNull);
    });

    testWidgets('guide ($lang): pests & diseases with medicines, safety and soil', (tester) async {
      await _pump(tester, const CropPlanScreen(cropId: 'bbbb2222-crop', initialTab: 2), lang, _dash());
      final list = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(find.text(tr('m3_pp_g_title')), 300, scrollable: list);
      final rust = book.find('wheat', 'Yellow Rust')!;
      await _tap(tester, find.text(rust.name.of(lang)).last);
      await tester.pumpAndSettle();
      expect(find.text(book.products['propiconazole']!.dose.of(lang)), findsWidgets);
      expect(
        find.text(tr('m3_pp_n_sprays', {'n': '${rust.sprays}', 'd': '${rust.everyDays}', 'c': '${rust.recheckAfterDays}'})),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.text(tr('m3_pp_safety_title')), 300, scrollable: list);
      await tester.scrollUntilVisible(find.text(tr('m3_soil_g_title')), 300, scrollable: list);
      expect(tester.takeException(), isNull);
    });

    testWidgets('my crops ($lang): season chart and plan buttons right on the page; alert log is a full sheet', (tester) async {
      await _pump(tester, const CropHubScreen(), lang, _dash());
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text(tr('m3_sp_chart')), 300, scrollable: list);
      expect(find.text(tr('m3_sp_chart')), findsOneWidget);
      await tester.scrollUntilVisible(find.text(tr('m3_sp_tab_guide')), 300, scrollable: list);
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byTooltip(tr('m3_alert_log')));
      expect(find.text(tr('m3_alert_log_empty')), findsOneWidget);
      expect(find.text(tr('m3_alert_log_empty_body')), findsOneWidget);
      final sheet = tester.getSize(find.byType(BottomSheet));
      expect(sheet.height, greaterThan(760 * 0.45), reason: 'not a tiny sheet');
      expect(tester.takeException(), isNull);
    });
  }
}

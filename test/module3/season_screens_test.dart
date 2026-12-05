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
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/crop/providers/crop_providers.dart';
import 'package:zarailink_app/features/crop/screens/crop_dashboard_screen.dart';
import 'package:zarailink_app/features/crop/screens/crop_plan_screen.dart';
import 'package:zarailink_app/features/crop/widgets/progress_check_in.dart';

late CropCalendar cal;

class _Actions extends CropActionsNotifier {
  @override
  Future<List<CropAction>> build() async => const [];
}

class _Dismissed extends DismissedNotifier {
  @override
  Future<List<DismissedAlert>> build() async => const [];
}

Crop _crop(int daysAgo) {
  final now = DateTime.now();
  return Crop(
    id: 'aaaa1111-crop',
    cropType: 'Wheat',
    variety: 'Akbar-19',
    plotName: 'North field',
    areaAcres: 2.5,
    sowingDate: day(now).subtract(Duration(days: daysAgo)),
    createdAt: day(now).subtract(Duration(days: daysAgo)),
    updatedAt: now,
  );
}

CropDashboard _dash(int daysAgo) =>
    buildDashboard(crop: _crop(daysAgo), calendar: cal, actions: const [], now: DateTime.now());

Future<void> _pump(WidgetTester tester, Widget home, String lang, CropDashboard d) async {
  tester.view.physicalSize = const Size(360, 760) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  currentLang = lang;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cropCalendarProvider.overrideWith((_) async => cal),
        cropDashboardProvider.overrideWith((ref, id) async => d),
        activeDashboardsProvider.overrideWith((_) async => [d]),
        farmerAreaProvider.overrideWith((_) async => const FarmerArea('Punjab', null)),
        cropActionsProvider.overrideWith(_Actions.new),
        dismissedAlertsProvider.overrideWith(_Dismissed.new),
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

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final lang in ['en', 'ur']) {
    testWidgets('dashboard ($lang): missed-deadline banner, season chart, sowing time, plan buttons', (tester) async {
      final d = _dash(27); // first irrigation 5 days late
      await _pump(tester, const CropDashboardScreen(cropId: 'aaaa1111-crop'), lang, d);
      // The catch-up sheet opens first.
      expect(find.text(tr('m3_sp_catchup_title', {'crop': cal.specFor('Wheat')!.name.of(lang)})), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(tr('m3_checkin_not_yet')));
      await tester.pumpAndSettle();
      expect(find.textContaining(tr('m3_sp_see_plan')), findsOneWidget);
      await tester.scrollUntilVisible(find.text(tr('m3_sp_chart')), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text(tr('m3_sp_chart')), findsOneWidget);
      await tester.scrollUntilVisible(find.text(tr('m3_sp_tab_guide')), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text(tr('m3_sp_tab_guide')), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    for (final tab in [0, 1, 2]) {
      testWidgets('crop calendar ($lang) tab $tab renders without overflow', (tester) async {
        await _pump(tester, CropPlanScreen(cropId: 'aaaa1111-crop', initialTab: tab), lang, _dash(27));
        expect(tester.takeException(), isNull);
        if (tab == 1) {
          expect(find.textContaining(tr('m3_sp_today')), findsWidgets);
          expect(find.text(tr('m3_sp_new_date')), findsWidgets);
        }
        if (tab == 2) {
          await tester.scrollUntilVisible(find.text(tr('m3_sp_g_fert')), 300, scrollable: find.byType(Scrollable).last);
          expect(find.text(cal.specFor('Wheat')!.nutrients.first.detail!.of(lang)), findsOneWidget);
        }
      });
    }
  }

  testWidgets('crop sown today: calendar opens on today, nothing late, first irrigation shown in the plan', (tester) async {
    await _pump(tester, const CropPlanScreen(cropId: 'aaaa1111-crop', initialTab: 1), 'en', _dash(0));
    expect(find.text(tr('m3_sp_new_date')), findsNothing);
    await tester.scrollUntilVisible(find.text('Crown-root irrigation'), 300, scrollable: find.byType(Scrollable).last);
    expect(find.text('Crown-root irrigation'), findsOneWidget);
  });

  testWidgets('catch-up sheet: switching a step on asks the day and enables Save', (tester) async {
    final d = _dash(27);
    await _pump(tester, const Scaffold(body: SizedBox()), 'en', d);
    final ctx = tester.element(find.byType(SizedBox).first);
    final container = ProviderScope.containerOf(ctx);
    final asks = pendingCheckIns([d], DateTime.now());
    showCatchUpSheet(ctx, _Ref(container), asks);
    await tester.pumpAndSettle();
    expect(asks, hasLength(2), reason: 'irr_1 and nut_2 late (the basal dose folds into nut_2)');
    expect(find.byType(Switch), findsWidgets);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text(tr('m3_checkin_when')), findsOneWidget);
    expect(find.text(tr('m3_sp_save_n', {'n': '1'})), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Minimal WidgetRef over a container, for calling the sheet directly.
class _Ref implements WidgetRef {
  final ProviderContainer c;
  _Ref(this.c);
  @override
  T read<T>(ProviderListenable<T> p) => c.read(p);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

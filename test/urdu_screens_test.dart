// Every main screen renders in Urdu (right-to-left) on a typical phone without
// layout errors. Network calls fail in tests, so this also covers error states.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/auth/screens/phone_entry_screen.dart';
import 'package:zarailink_app/features/auth/screens/role_selection_screen.dart';
import 'package:zarailink_app/features/auth/screens/welcome_screen.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MarketPage.dart'
    as buyer;
import 'package:zarailink_app/features/marketplace/buyerside/ProfilePage.dart';
import 'package:zarailink_app/features/marketplace/screens/FarmerOrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/MarketPlacePage.dart';
import 'package:zarailink_app/features/marketplace/screens/NegotiationInboxScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/SellScreen.dart';
import 'package:zarailink_app/features/profile/screens/farmer_profile_screen.dart';

Future<void> pumpUrdu(WidgetTester tester, Widget screen, Size phone) async {
  tester.view.physicalSize = phone * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (_, child) => MaterialApp(
          locale: const Locale('ur'),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: child,
        ),
        child: screen,
      ),
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final screens = <String, Widget Function()>{
    'welcome': () => const WelcomeScreen(),
    'role selection': () => const RoleSelectionScreen(),
    'phone entry': () => const PhoneEntryScreen(),
    'farmer main page': () => MainPage(),
    'disease detection': () => const DiseaseScanScreen(),
    'farmer profile': () => FarmerProfileScreen(),
    'marketplace': () => Marketplacepage(),
    'my listings': () => Sellscreen(),
    'negotiation inbox': () => const NegotiationInboxScreen(),
    'farmer orders': () => const FarmerOrdersScreen(),
    'buyer main page': () => MainPageBuyer(),
    'buyer market': () => buyer.MarketPage(),
    'buyer profile': () => ProfilePage(),
  };
  // logical sizes: a common 6.4" phone and a small budget phone
  const phones = {'393x851': Size(393, 851), '360x760': Size(360, 760)};
  for (final MapEntry(key: label, value: phone) in phones.entries) {
    screens.forEach((name, build) {
      testWidgets('$name renders in Urdu on $label', (tester) async {
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          debugPrint(details.toString()); // includes the widget and file:line
          previous?.call(details);
        };
        await pumpUrdu(tester, build(), phone);
        FlutterError.onError = previous;
        expect(tester.takeException(), isNull);
      });
    });
  }
}

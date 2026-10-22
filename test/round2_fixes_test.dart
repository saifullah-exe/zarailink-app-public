import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/core/services/current_user.dart';
import 'package:zarailink_app/core/services/storage_service.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/leaf_gate_classifier.dart' show LeafCheck;
import 'package:zarailink_app/features/disease_detection/classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import 'package:zarailink_app/features/disease_detection/crop_type.dart';
import 'package:zarailink_app/features/disease_detection/providers/disease_scan_provider.dart';
import 'package:zarailink_app/features/marketplace/models/deal_models.dart';
import 'package:zarailink_app/features/marketplace/models/json_num.dart';
import 'package:zarailink_app/features/marketplace/models/negotiation_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('session', () {
    test('logging out keeps the chosen language and other phone settings', () async {
      SharedPreferences.setMockInitialValues({
        'access_token': 'a',
        'refresh_token': 'r',
        'user_id': 'u1',
        'user_roles': 'buyer',
        'app_language': 'en',
        'ps_hide_guide': true,
      });
      await StorageService.instance.clearAll();
      final p = await SharedPreferences.getInstance();
      expect(p.getString('access_token'), isNull);
      expect(p.getString('user_id'), isNull);
      expect(p.getString('app_language'), 'en');
      expect(p.getBool('ps_hide_guide'), isTrue);
    });

    test('the user id is read fresh after switching accounts', () async {
      SharedPreferences.setMockInitialValues({'user_id': 'farmer-1'});
      expect(await currentUserId(), 'farmer-1');
      await StorageService.instance.saveUserId('buyer-1'); // logged in as someone else
      expect(await currentUserId(), 'buyer-1');
    });
  });

  group('numbers sent as strings (Pydantic Decimal)', () {
    test('numOr / numOrNull', () {
      expect(numOr('5100.00'), 5100);
      expect(numOr(450), 450);
      expect(numOrNull(null), isNull);
      expect(numOrNull('n/a'), isNull);
      expect(numOr(null, 1), 1);
    });

    test('a deal with string amounts loads', () {
      final d = Deal.fromJson({
        'id': 'd1',
        'thread_id': 't1',
        'farmer_id': 'f',
        'buyer_id': 'b',
        'agreed_price': '5100.00',
        'agreed_quantity': '450.000',
        'status': 'confirmed',
        'payment_method': 'cash',
        'farmer_phone_for_coordination': '+923222222221',
        'pickup_address': 'Hostel City',
        'confirmed_at': '2026-10-17T16:17:00',
      });
      expect(d.total, 2295000);
    });

    test('an offer with string amounts loads', () {
      final o = OfferDetail.fromJson({
        'id': 'o1',
        'proposer_id': 'b',
        'offered_price_pkr': '5100',
        'offered_quantity_maund': '450',
        'status': 'accepted',
      }, sellerId: 'f');
      expect(o.total, 2295000);
      expect(o.proposedBy, 'buyer');
    });
  });

  group('disease models load one at a time', () {
    late List<String> events;

    CropModel fake(String name, {bool fail = false}) => CropModel(
          load: () async {
            events.add('load $name');
            if (fail) throw StateError('no model');
          },
          classify: (_) async => DiseasePrediction(label: 'Healthy', confidence: 0.9, topPredictions: const []),
          dispose: () => events.add('dispose $name'),
        );

    ProviderContainer make() => ProviderContainer(overrides: [
          cropModelsProvider.overrideWithValue({
            for (final c in CropType.values) c: () => fake(c.name.toLowerCase(), fail: c == CropType.mango),
          }),
        ]);

    setUp(() => events = []);

    test('nothing loads until the screen opens; then only the selected crop', () async {
      final c = make();
      addTearDown(c.dispose);
      final sub = c.listen(diseaseScanProvider, (_, _) {});
      addTearDown(sub.close);
      expect(events, isEmpty);
      c.read(diseaseScanProvider.notifier).warmUp();
      await Future<void>.delayed(Duration.zero);
      expect(events, ['load wheat']);
      expect(c.read(diseaseScanProvider).current.ready, isTrue);
    });

    test('switching crop frees the previous model', () async {
      final c = make();
      addTearDown(c.dispose);
      final sub = c.listen(diseaseScanProvider, (_, _) {});
      addTearDown(sub.close);
      final scan = c.read(diseaseScanProvider.notifier);
      scan.warmUp();
      await scan.selectCrop(CropType.cotton);
      expect(events, ['load wheat', 'dispose wheat', 'load cotton']);
      expect(c.read(diseaseScanProvider).statusOf(CropType.cotton).ready, isTrue);
    });

    test('a model that fails to load reports it, and retry tries again', () async {
      final c = make();
      addTearDown(c.dispose);
      final sub = c.listen(diseaseScanProvider, (_, _) {});
      addTearDown(sub.close);
      final scan = c.read(diseaseScanProvider.notifier);
      await scan.selectCrop(CropType.mango);
      expect(c.read(diseaseScanProvider).current.load, ModelLoad.failed);
      await scan.retryModel();
      expect(events.where((e) => e == 'load mango').length, 2);
    });
  });

  group('leaf check before the disease model', () {
    late List<String> events;

    ProviderContainer make({double? leafProb, bool gateFails = false}) => ProviderContainer(overrides: [
          cropModelsProvider.overrideWithValue({
            for (final c in CropType.values)
              c: () => CropModel(
                    load: () async {},
                    classify: (_) async {
                      events.add('classify');
                      return DiseasePrediction(label: 'Powdery mildew', confidence: 0.9, topPredictions: const []);
                    },
                    dispose: () {},
                  ),
          }),
          leafGateProvider.overrideWithValue(() => LeafGateModel(
                load: () async {
                  if (gateFails) throw StateError('no gate model');
                },
                check: (_) async {
                  events.add('gate');
                  return LeafCheck(leafProb!, 0.5);
                },
                dispose: () {},
              )),
        ]);

    setUp(() => events = []);

    Future<ScanState> scan(ProviderContainer c) async {
      final sub = c.listen(diseaseScanProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(diseaseScanProvider.notifier).scanFile(File('photo.jpg'));
      return c.read(diseaseScanProvider);
    }

    test('a photo of a person gets no disease name', () async {
      final c = make(leafProb: 0.02);
      addTearDown(c.dispose);
      final s = await scan(c);
      expect(events, ['gate']);
      expect(s.result, isNull);
      expect(s.error?.kind, ScanErrorKind.notLeaf);
      expect(s.classifying, isFalse);
    });

    test('a leaf goes on to the crop model', () async {
      final c = make(leafProb: 0.97);
      addTearDown(c.dispose);
      final s = await scan(c);
      expect(events, ['gate', 'classify']);
      expect(s.result?.label, 'Powdery mildew');
      expect(s.error, isNull);
    });

    test('without a working leaf check no disease is named', () async {
      final c = make(gateFails: true);
      addTearDown(c.dispose);
      final s = await scan(c);
      expect(events, isEmpty); // the crop model is never asked
      expect(s.result, isNull);
      expect(s.error?.kind, ScanErrorKind.gateUnavailable);
    });
  });
}

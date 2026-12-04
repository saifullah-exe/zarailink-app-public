import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/errors/app_error.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/models/farm_plot.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/features/crop/data/crop_repository.dart' show PlotHasActiveCrop;
import 'package:zarailink_app/features/disease_detection/classifiers/wheat_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/services/detect_upload.dart';
import 'package:zarailink_app/features/marketplace/models/agent_log.dart';
import 'package:zarailink_app/features/marketplace/models/deal_models.dart';
import 'package:zarailink_app/features/marketplace/models/negotiation_models.dart';
import 'package:zarailink_app/features/marketplace/providers/listing_form_provider.dart';
import 'package:zarailink_app/features/notifications/agent_push.dart';

/// The app side of the 28 Nov – 4 Dec backend changes (api reference §6, §8,
/// §9, §19.3).
void main() {
  group('plots (§19.3)', () {
    test('FarmPlot reads active_crop and latest_soil', () {
      final p = FarmPlot.fromJson({
        'id': 'p1', 'farmer_id': 'f1', 'plot_name': 'North', 'area_acres': '2.50', 'gps_lat': '29.39', 'gps_lng': 71.68,
        'created_at': '2026-11-01',
        'active_crop': {'crop_id': 'c1', 'crop_type': 'wheat', 'variety': 'Akbar-19', 'sowing_date': '2026-11-10', 'growth_stage': 'tillering'},
        'latest_soil': {'analysis_id': 'a1', 'created_at': '2026-12-01', 'overall': 'Low'},
      });
      expect(p.areaAcres, 2.5);
      expect(p.hasLocation, isTrue);
      expect(p.activeCrop!.cropId, 'c1');
      expect(p.latestSoil!.overall, 'Low');
    });

    test('no crop / no soil test / no GPS', () {
      final p = FarmPlot.fromJson({'id': 'p2', 'plot_name': 'South', 'active_crop': null, 'latest_soil': null});
      expect(p.activeCrop, isNull);
      expect(p.latestSoil, isNull);
      expect(p.hasLocation, isFalse);
    });

    test('plots compare by id (dropdowns keep their choice after a reload)', () {
      const a = FarmPlot(id: 'p1', farmerId: 'f', plotName: 'A', createdAt: '');
      const b = FarmPlot(id: 'p1', farmerId: 'f', plotName: 'A renamed', createdAt: '');
      expect(a, b);
      expect([a].contains(b), isTrue);
    });

    test('409 plot_has_active_crop is recognised and worded', () {
      const e = ApiException(409, 'plot_has_active_crop');
      expect(PlotHasActiveCrop.matches(e), isTrue);
      expect(PlotHasActiveCrop.matches(const ApiException(409, 'deal already confirmed')), isFalse);
      currentLang = 'en';
      expect(describeError(e).message, tr('err_plot_busy'));
      expect(describeError(const PlotHasActiveCrop('p1')).message, tr('err_plot_busy'));
    });
  });

  group('disputes (§9)', () {
    Deal deal(String status, {String? at}) => Deal.fromJson({
          'id': 'd1', 'status': status, 'confirmed_at': at ?? DateTime.now().toUtc().toIso8601String().replaceAll('Z', ''),
        });

    test('can report a problem only while the deal is open and within 30 days', () {
      expect(deal('confirmed').canDispute(DateTime.now()), isTrue);
      expect(deal('picked_up').canDispute(DateTime.now()), isTrue);
      expect(deal('completed').canDispute(DateTime.now()), isFalse);
      expect(deal('cancelled').canDispute(DateTime.now()), isFalse);
      expect(deal('disputed').canDispute(DateTime.now()), isFalse);
      final old = DateTime.now().toUtc().subtract(const Duration(days: 31)).toIso8601String().replaceAll('Z', '');
      expect(deal('confirmed', at: old).canDispute(DateTime.now()), isFalse);
    });

    test('dispute object', () {
      final d = Dispute.fromJson({
        'id': 'x', 'deal_id': 'd1', 'raised_by_id': 'u1', 'against_user_id': 'u2', 'reason': 'not_paid',
        'description': 'no money', 'status': 'open', 'resolution_note': null, 'created_at': '2026-12-01',
      });
      expect(d.isOpen, isTrue);
      expect(d.reason, 'not_paid');
      expect(disputeReasons, ['not_delivered', 'not_picked_up', 'not_paid', 'quality', 'other']);
      expect(Dispute.fromJson({'status': 'dismissed'}).isOpen, isFalse);
    });
  });

  group('ZaraiAgent (§6, §8)', () {
    test('chat messages carry by_agent', () {
      final m = ThreadMessage.fromJson({
        'id': 'm1', 'sender_role': 'farmer', 'message_type': 'text', 'text_content': 'x', 'by_agent': true, 'created_at': '',
      });
      expect(m.byAgent, isTrue);
      expect(ThreadMessage.fromJson({'id': 'm2', 'created_at': ''}).byAgent, isFalse);
    });

    test('409 on accept is worded, not shown as "quantity"', () {
      currentLang = 'en';
      expect(describeError(const ApiException(409, 'Sorry, another buyer just bought this quantity')).message, tr('err_agent_sold'));
      expect(describeError(const ApiException(409, 'This listing is no longer for sale')).message, tr('err_agent_closed'));
    });

    test('mandate: second contact phone and minimum buyer rating are checked', () {
      ListingForm form({String contact = '', double? score}) => ListingForm(
            draft: ListingDraft(
              category: 'grains', crop: 'Wheat', city: 'Lahore', harvestBy: DateTime(2027),
              agent: true, minBuyerScore: score,
            ),
            quantity: '10',
            price: '4000',
            reservation: '3500',
            secondContact: contact,
          );
      expect(validateListing(form(), publish: true), isNull);
      expect(validateListing(form(contact: '0300 123-4567'), publish: true), isNull);
      expect(form(contact: '0300 123-4567').secondContactPhone, '03001234567');
      expect(validateListing(form(contact: '+923001234567'), publish: true), isNull);
      expect(validateListing(form(contact: '12345'), publish: true), 'err_second_phone');
      expect(validateListing(form(score: 6), publish: true), 'err_min_score');
      expect(validateListing(form(score: 4.5), publish: true), isNull);
    });

    test('agent log entry falls back to the chat text', () {
      final e = AgentLogEntry.fromJson({'at': '2026-12-01T10:00:00', 'actor': 'agent', 'event': 'offer', 'text': 'hi', 'summary': null});
      expect(e.summary, 'hi');
      final s = AgentLogEntry.fromJson({'at': '', 'actor': 'buyer', 'event': 'offer', 'price': '3900', 'summary': 'Ali offered 3900'});
      expect(s.summary, 'Ali offered 3900');
      expect(s.price, 3900);
    });

    test('push actions: JSON list, comma list, unknown values dropped', () {
      expect(pushActions({'actions': jsonEncode(['accept', 'reject', 'counter'])}), ['accept', 'reject', 'counter']);
      expect(pushActions({'actions': 'Accept,Counter'}), ['accept', 'counter']);
      expect(pushActions({'actions': jsonEncode([{'action': 'reject', 'label': 'Reject'}, 'dance'])}), ['reject']);
      expect(pushActions({}), isEmpty);
      expect(hasOfferActions({'type': 'agent_escalation', 'offer_id': 'o1', 'actions': 'accept'}), isTrue);
      expect(hasOfferActions({'type': 'agent_escalation', 'actions': 'accept'}), isFalse);
      expect(hasOfferActions({'type': 'offer_received', 'offer_id': 'o1', 'actions': 'accept'}), isFalse);
    });

    test('Punjabi and Saraiki: screens in Urdu, texts from the server in the chosen language', () {
      expect(serverLanguages, ['ur', 'en', 'pa', 'skr']);
      expect(uiLangFor('pa'), 'ur');
      expect(uiLangFor('skr'), 'ur');
      expect(uiLangFor('en'), 'en');
      currentLang = 'ur';
      serverLang = 'skr';
      expect(apiLang(), 'skr');
      currentLang = 'en';
      expect(apiLang(), 'en');
      currentLang = 'ur';
      serverLang = 'ur';
      expect(apiLang(), 'ur');
    });
  });

  test('disease: the phone result goes with the photo (§19.3)', () {
    final p = DiseasePrediction(
      label: 'Possible Leaf Rust',
      confidence: 0.8765432,
      topPredictions: const [],
      rawTop: const [MapEntry('leaf_rust', 0.8765432), MapEntry('healthy', 0.1), MapEntry('smut', 0.02)],
    );
    final f = phoneResultFields('wheat', p);
    expect(f['crop_type'], 'wheat');
    expect(f['inference_mode'], 'on_device');
    expect(f['label_key'], 'leaf_rust');
    expect(f['display_label'], 'Possible Leaf Rust');
    expect(f['confidence'], '0.8765');
    expect(f['is_unsure'], 'false');
    expect(jsonDecode(f['top3']!), [
      {'label_key': 'leaf_rust', 'p': 0.8765},
      {'label_key': 'healthy', 'p': 0.1},
      {'label_key': 'smut', 'p': 0.02},
    ]);
  });
}

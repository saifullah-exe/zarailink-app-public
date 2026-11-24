import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/storage_service.dart';
import '../../crop/data/last_scan.dart';
import '../../crop/engine/crop_engine.dart';
import '../../crop/models/crop_models.dart';
import '../../crop/providers/crop_providers.dart';
import '../../marketplace/mandi_rates.dart';
import '../../marketplace/models/negotiation_models.dart';
import '../../marketplace/providers/marketplace_providers.dart';

/// Builds the context packet ZaraiDost sends with every question: who the
/// farmer is, their registered fields, every active crop's full dashboard
/// (stage, next irrigation, fertiliser due, alerts, harvest), past crops,
/// weather, recent scans, listings, open negotiations, deals (with the crop),
/// mandi rates and which app modules exist. It is rebuilt for every question,
/// so it is never stale. This is how the model "knows the app".
///
/// Every part is optional and time-boxed: a slow or failing source is left
/// out, never blocks the question. The backend proxy adds its own server
/// facts on top (module3_crop_advisory_backend.md §5).
typedef AssistantContextBuilder = Future<Map<String, dynamic>> Function({String? focusCropId, required String lang});

const _part = Duration(seconds: 4);

Future<T?> _try<T>(Future<T> Function() f) async {
  try {
    return await f().timeout(_part);
  } catch (_) {
    return null;
  }
}

/// What the app can do, so the model only points to real screens. Keep in
/// step with zarai_brain/knowledge/app/zarailink_app_guide.md.
const appModules = {
  'disease_detection': 'available: photo of a leaf -> on-device diagnosis for 10 crops, with weather and spray advice',
  'crop_calendar':
      'available: crop lifecycle dashboard, irrigation and fertiliser schedule, risk alerts, best sowing dates',
  'marketplace': 'available: sell crops, ZaraiAgent negotiates with buyers, deals and orders',
  'market_insights': 'available: mandi price trends, forecasts and demand map',
  'zarai_reels': 'available: short farming videos from the community',
  'voice': 'available: voice commands and voice questions in Urdu / Punjabi',
  'soil_analysis': 'not available yet: coming soon (lab report reading and fertiliser advice)',
};

/// Reads an auto-dispose provider, holding it alive until its value arrives.
Future<T> _readAuto<T>(Ref ref, ProviderListenable<Future<T>> p) async {
  final sub = ref.listen<Future<T>>(p, (_, _) {});
  try {
    return await sub.read();
  } finally {
    sub.close();
  }
}

String seasonOf(DateTime d) => d.month >= 10 || d.month <= 3 ? 'rabi' : 'kharif';

Map<String, dynamic> _pastCrop(Crop c) => {
  'crop': c.cropType,
  'status': c.status,
  'sowing_date': dateOnly(c.sowingDate),
  if (c.actualHarvestDate != null) 'harvested_on': dateOnly(c.actualHarvestDate!),
  if (c.plotName != null) 'plot': c.plotName,
};

AssistantContextBuilder contextBuilderFor(Ref ref) => ({String? focusCropId, required String lang}) async {
  final now = DateTime.now();
  final out = <String, dynamic>{
    'app': {
      'name': 'ZaraiLink',
      'assistant': 'ZaraiDost',
      'ui_language': lang,
      'today': dateOnly(now),
      'season': seasonOf(now),
      'modules': appModules,
    },
  };

  final s = StorageService.instance;
  final name = await _try(s.getUserName);
  final roles = await _try(s.getUserRoles);
  final area = await _try(() => ref.read(farmerAreaProvider.future));
  out['user'] = {
    if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    if (roles != null) 'roles': roles,
    'province': area?.province ?? 'Punjab',
    if (area?.district != null) 'district': area!.district,
  };

  final dashes = await _try(() => ref.read(activeDashboardsProvider.future)) ?? const <CropDashboard>[];
  final crops = await _try(() => ref.read(cropsProvider.future)) ?? const <Crop>[];
  final focus = dashes.where((d) => d.crop.id == focusCropId).firstOrNull ?? (dashes.length == 1 ? dashes.first : null);
  if (focus != null) out['focus_crop'] = focus.toContext(lang, now);
  // Every active crop with its full dashboard, so a question about any of
  // them ("my cotton") can be answered, not only the focused one.
  out['crops'] = [for (final d in dashes.take(6)) d.toContext(lang, now)];
  final past = crops.where((c) => !c.isActive).toList();
  if (past.isNotEmpty) {
    out['past_crops_count'] = past.length;
    out['past_crops'] = [for (final c in past.take(5)) _pastCrop(c)];
  }

  final plots = await _try(() => _readAuto(ref, farmPlotsProvider.future));
  if (plots != null && plots.isNotEmpty) {
    out['farm_plots'] = [
      for (final p in plots.take(10))
        {
          'name': p.plotName,
          if (p.areaAcres != null) 'area_acres': p.areaAcres,
          if (p.soilType != null) 'soil_type': p.soilType,
          'active_crops': [
            for (final c in crops)
              if (c.isActive && (c.farmPlotId == p.id || (c.farmPlotId == null && c.plotName == p.plotName))) c.cropType,
          ],
        },
    ];
  }

  final wx = await _try(() => ref.read(weatherOutlookProvider.future));
  final areaAlerts = await _try(() => ref.read(areaAlertsProvider.future)) ?? const <CropAlert>[];
  out['weather'] = wx == null
      ? {'available': false}
      : {
          ...wx.toJson(),
          if (areaAlerts.isNotEmpty)
            'alerts': [for (final a in areaAlerts.take(4)) '${a.severity.name}: ${a.titleOf(lang)}'],
        };

  final scans = await _try(LastScanStore.all) ?? const <LastScan>[];
  final recent = scans.where((x) => now.difference(x.at).inDays <= 30).take(3);
  if (recent.isNotEmpty) {
    out['recent_disease_scans'] = [
      for (final x in recent)
        {
          'crop': x.crop,
          'result': x.label,
          'confidence': x.confidence,
          'unsure': x.unsure,
          'healthy': x.healthy,
          'date': dateOnly(x.at),
        },
    ];
  }

  out['soil'] = {'available': false, 'note': 'Soil analysis is coming soon; doses are general guidance'};

  final isFarmer = roles?.contains('farmer') ?? true;
  if (isFarmer) {
    final listings = await _try(() => _readAuto(ref, myListingsProvider.future));
    if (listings != null && listings.isNotEmpty) {
      out['my_listings'] = [
        for (final l in listings.take(5))
          {
            'crop': l.cropType,
            'quantity_maund': l.quantityAvailableMaund,
            'price_pkr_per_maund': l.unitPricePkr,
            'status': l.status,
            'zarai_agent': l.zaraiAgentActive,
          },
      ];
    }
  }
  // Threads carry the crop and the other side's name; deals do not.
  final threads = await _try(() => _readAuto(ref, myThreadsProvider.future)) ?? const <ThreadSummary>[];
  final open = threads.where((t) => t.status == 'active').take(5);
  if (open.isNotEmpty) {
    out['open_negotiations'] = [
      for (final t in open)
        {
          'crop': t.cropType,
          'with': t.otherPartyName,
          if (t.otherPartyRole != null) 'with_role': t.otherPartyRole,
          if (t.unreadCount > 0) 'unread': t.unreadCount,
        },
    ];
  }
  final deals = await _try(() => _readAuto(ref, myDealsProvider.future));
  if (deals != null && deals.isNotEmpty) {
    out['my_deals'] = [
      for (final d in deals.take(5))
        {
          if (threads.where((t) => t.id == d.threadId).firstOrNull case final t?) ...{
            'crop': t.cropType,
            'with': t.otherPartyName,
          },
          'agreed_price_pkr_per_maund': d.agreedPrice,
          'quantity_maund': d.agreedQuantity,
          'status': d.status,
          'payment': d.paymentMethod,
          'confirmed_at': d.confirmedAt.length >= 10 ? d.confirmedAt.substring(0, 10) : d.confirmedAt,
        },
    ];
  }
  final rates = await _try(() => _readAuto(ref, mandiRatesProvider.future));
  if (rates != null && rates.isNotEmpty) {
    out['mandi_rates_pkr_per_maund'] = [
      for (final r in rates.take(8)) {'crop': r.crop, 'avg': r.avg.round(), 'min': r.min.round(), 'max': r.max.round()},
    ];
  }
  return out;
};

final assistantContextProvider = Provider<AssistantContextBuilder>(contextBuilderFor);

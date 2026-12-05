import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/crop_regions.dart';
import '../../../core/constants/crops.dart';
import '../../../core/voice/mandate_parser.dart';
import '../mandi_rates.dart';
import '../services/listing_services.dart';
import 'marketplace_providers.dart';

const listingCategories = ['grains', 'vegetables', 'fruits']; // API values

const qualityGrades = ['Premium', 'Standard', 'Economy']; // API values
const listingUnits = ['Maund', 'Kgs'];
const maxListingPhotos = 5;

/// Spoken crop names the mandate parser returns -> form labels.
const _voiceCrops = {
  'wheat': 'Wheat',
  'maize': 'Maize',
  'rice': 'Rice',
  'potato': 'Potato',
  'tomato': 'Tomato',
  'onion': 'Onion',
};

const _voiceGrades = {'gradeA': 'Premium', 'gradeB': 'Standard', 'gradeC': 'Economy'};

/// On-phone model labels the listing form accepts said on their own (no internet needed).
final spokenChoiceLabels = {..._voiceCrops.keys, ..._voiceGrades.keys, 'agent', 'manual'};

/// Choices on the create-listing form (free-text fields stay in the screen's
/// controllers).
class ListingDraft {
  final String? category;
  final String crop;
  final String unit;
  final String province;
  final String? city; // a district from listingCities[province]
  final String grade;
  final DateTime? harvestBy;
  final List<File> photos;
  final bool agent; // false = Manual, true = ZaraiAgent
  final bool autoAccept;
  final bool splitOrders;
  final double? minBuyerScore; // set by voice only
  final double? minPartitionMaund; // set by voice only

  const ListingDraft({
    this.category,
    this.crop = '',
    this.unit = 'Maund',
    this.province = 'Punjab',
    this.city,
    this.grade = 'Premium',
    this.harvestBy,
    this.photos = const [],
    this.agent = false,
    this.autoAccept = true,
    this.splitOrders = false,
    this.minBuyerScore,
    this.minPartitionMaund,
  });

  List<CropInfo> get crops => category == null ? const [] : cropsIn(category!);

  List<String> get cities => listingCities[province] ?? const [];

  /// The chosen crop is known not to grow in the chosen district.
  bool get wrongRegion => crop.isNotEmpty && city != null && !isGrownIn(crop, city!);

  ListingDraft copyWith({
    String? category,
    String? crop,
    String? unit,
    String? province,
    String? city,
    String? grade,
    DateTime? harvestBy,
    List<File>? photos,
    bool? agent,
    bool? autoAccept,
    bool? splitOrders,
    double? minBuyerScore,
    double? minPartitionMaund,
    bool clearHarvest = false,
    bool clearCity = false,
  }) =>
      ListingDraft(
        category: category ?? this.category,
        crop: crop ?? this.crop,
        unit: unit ?? this.unit,
        province: province ?? this.province,
        city: clearCity ? null : (city ?? this.city),
        grade: grade ?? this.grade,
        harvestBy: clearHarvest ? null : (harvestBy ?? this.harvestBy),
        photos: photos ?? this.photos,
        agent: agent ?? this.agent,
        autoAccept: autoAccept ?? this.autoAccept,
        splitOrders: splitOrders ?? this.splitOrders,
        minBuyerScore: minBuyerScore ?? this.minBuyerScore,
        minPartitionMaund: minPartitionMaund ?? this.minPartitionMaund,
      );
}

/// What voice fill wants written into the text fields.
class VoiceTexts {
  final String? quantity, price, reservation;
  const VoiceTexts({this.quantity, this.price, this.reservation});
}

class ListingDraftNotifier extends AutoDisposeNotifier<ListingDraft> {
  final _picker = ImagePicker();

  @override
  ListingDraft build() => const ListingDraft();

  void setCategory(String? c) {
    if (c == null || c == state.category) return;
    final list = cropsIn(c);
    state = state.copyWith(category: c, crop: list.isEmpty ? '' : list.first.name);
  }

  void setCrop(String c) => state = state.copyWith(crop: c);
  void setUnit(String? u) => state = state.copyWith(unit: u);
  /// A new province clears the district; one with a single district
  /// (Federal -> Islamabad) picks it straight away.
  void setProvince(String? p) {
    if (p == null || p == state.province) return;
    final cities = listingCities[p] ?? const [];
    state = cities.length == 1
        ? state.copyWith(province: p, city: cities.first)
        : state.copyWith(province: p, clearCity: true);
  }

  void setCity(String? c) => state = c == null ? state.copyWith(clearCity: true) : state.copyWith(city: c);

  /// A suggested district, possibly in another province.
  void setPlace(String district) =>
      state = state.copyWith(province: provinceOf(district) ?? state.province, city: district);
  void setGrade(String g) => state = state.copyWith(grade: g);
  void setHarvestBy(DateTime? d) => state = d == null ? state.copyWith(clearHarvest: true) : state.copyWith(harvestBy: d);
  void setAgent(bool on) => state = state.copyWith(agent: on);
  void setAutoAccept(bool on) => state = state.copyWith(autoAccept: on);
  void setSplit(bool on) => state = state.copyWith(splitOrders: on);

  Future<void> addPhoto(ImageSource source) async {
    if (state.photos.length >= maxListingPhotos) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 75);
    if (picked != null) state = state.copyWith(photos: [...state.photos, File(picked.path)]);
  }

  void removePhoto(int i) => state = state.copyWith(photos: [...state.photos]..removeAt(i));

  /// Sets one field from a single spoken choice (an on-phone model label: crop,
  /// gradeA/B/C, agent/manual). Returns what was set (a value or a string key), or null.
  String? applySpokenChoice(String label) {
    final crop = _voiceCrops[label];
    if (crop != null) {
      state = state.copyWith(category: cropInfo(crop).category, crop: crop);
      return crop;
    }
    final grade = _voiceGrades[label];
    if (grade != null) {
      setGrade(grade);
      return grade;
    }
    if (label != 'agent' && label != 'manual') return null;
    setAgent(label == 'agent');
    return label == 'agent' ? 'mode_agent' : 'mode_manual';
  }

  /// Applies a spoken listing ("40 man gandum 4000 rupay ...") to the form.
  /// Returns the text-field values, or null if nothing was understood.
  VoiceTexts? applyVoice(MandateDraft d) {
    if (d.isEmpty) return null;
    var next = state;
    final label = _voiceCrops[d.crop];
    if (label != null) next = next.copyWith(category: cropInfo(label).category, crop: label);
    if (d.quantityKg != null) next = next.copyWith(unit: 'Maund');
    if (d.reservationPrice != null) next = next.copyWith(agent: true);
    if (d.minOrderKg != null) next = next.copyWith(splitOrders: true, minPartitionMaund: d.minOrderKg! / 40);
    if (d.minBuyerScore != null) next = next.copyWith(minBuyerScore: d.minBuyerScore, agent: true);
    if (d.deadlineDays != null) next = next.copyWith(harvestBy: DateTime.now().add(Duration(days: d.deadlineDays!)));
    state = next;
    String fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
    return VoiceTexts(
      // Form prices are per maund; the parser keeps the unit that was spoken.
      quantity: d.quantityKg == null ? null : fmt(d.quantityKg! / 40),
      price: d.preferredPrice == null ? null : fmt(d.perMaund(d.preferredPrice)!),
      reservation: d.reservationPrice == null ? null : fmt(d.perMaund(d.reservationPrice)!),
    );
  }
}

final listingDraftProvider =
    AutoDisposeNotifierProvider<ListingDraftNotifier, ListingDraft>(ListingDraftNotifier.new);

/// Smallest quantity a listing can offer, in maunds.
const kMinListingMaund = 3;

/// Args for the min-quantity strings: {min} maunds and {kg} kg.
const minQtyArgs = {'min': '$kMinListingMaund', 'kg': '${kMinListingMaund * 40}'};

/// Everything needed to send a listing: the draft plus the typed fields.
class ListingForm {
  final ListingDraft draft;
  final String quantity, price, reservation;

  /// ZaraiAgent's optional helper who gets the farmer's unanswered alerts
  /// (a registered ZaraiLink number).
  final String secondContact;
  const ListingForm({
    required this.draft,
    required this.quantity,
    required this.price,
    required this.reservation,
    this.secondContact = '',
  });

  double get quantityMaund {
    final raw = double.tryParse(quantity.trim()) ?? 0;
    return draft.unit == 'Kgs' ? raw / 40 : raw; // 1 maund = 40 kg
  }

  double get priceValue => double.tryParse(price.trim()) ?? 0;
  double get reservationValue => double.tryParse(reservation.trim()) ?? 0;

  /// The second contact without spaces or dashes; '' when not given.
  String get secondContactPhone => secondContact.replaceAll(RegExp(r'[\s-]'), '');
}

/// 03001234567 or +923001234567 (the backend normalises either).
bool isPakMobile(String phone) => RegExp(r'^(\+92|0092|92|0)3\d{9}$').hasMatch(phone);

/// The string key of the first problem, or null when the form can be sent.
/// [publish] also checks the ZaraiAgent fields.
String? validateListing(ListingForm f, {required bool publish}) {
  final d = f.draft;
  if (d.category == null) return 'err_category';
  if (d.crop.isEmpty) return 'err_crop';
  if (f.quantityMaund <= 0) return 'err_qty';
  if (f.quantityMaund < kMinListingMaund) return 'err_qty_min';
  if (f.priceValue <= 0) return 'err_price';
  if (d.city == null) return 'err_city';
  if (d.wrongRegion) return 'err_crop_region';
  if (d.harvestBy == null) return 'err_date';
  if (publish && d.agent) {
    if (f.reservation.trim().isEmpty) return 'err_min_price';
    if (f.reservationValue <= 0) return 'err_min_zero';
    if (f.reservationValue > f.priceValue) return 'err_min_gt_ask';
    // The server refuses a minimum buyer rating outside 0-5 (422).
    final score = d.minBuyerScore;
    if (score != null && (score < 0 || score > 5)) return 'err_min_score';
    final phone = f.secondContactPhone;
    if (phone.isNotEmpty && !isPakMobile(phone)) return 'err_second_phone';
  }
  return null;
}

String _apiDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Sends the listing. Loading while a request runs.
class ListingSubmitNotifier extends AutoDisposeAsyncNotifier<void> {
  /// The saved mandate as one sentence in the farmer's language, from the
  /// last publish (ZaraiAgent only): shown and read aloud (FR12.3).
  String? confirmationText;

  @override
  Future<void> build() async {}

  Future<String> _create(ListingForm f, {required bool publish}) async {
    final d = f.draft;
    final listing = await ListingService.createListing(
      cropType: d.crop,
      category: d.category!,
      quantityMaund: f.quantityMaund,
      minPartitionSizeMaund: !publish ? 1.0 : (d.splitOrders ? (d.minPartitionMaund ?? 1.0) : f.quantityMaund),
      unitPricePkr: f.priceValue,
      qualityGrade: d.grade,
      expectedHarvestDt: _apiDate(d.harvestBy!),
      pickupLocation: '${d.city}, ${d.province}',
      agentAutoNegotiate: d.agent,
      image: d.photos.isEmpty ? null : d.photos.first,
    );
    return listing.id;
  }

  /// Draft: creates the listing only (status = draft). No mandate/activate.
  Future<bool> saveDraft(ListingForm f) => _run(() => _create(f, publish: false));

  /// Publish: create → set mandate (ZaraiAgent only) → activate.
  Future<bool> publish(ListingForm f) => _run(() async {
        confirmationText = null;
        final id = await _create(f, publish: true);
        final d = f.draft;
        if (d.agent) {
          final h = d.harvestBy!;
          confirmationText = await ListingService.setMandate(
            listingId: id,
            reservationPrice: f.reservationValue,
            preferredPrice: f.priceValue,
            deadline: DateTime.utc(h.year, h.month, h.day, 23, 59, 59),
            autoAcceptEnabled: d.autoAccept,
            splitOrderAllowed: d.splitOrders,
            minBuyerScore: d.minBuyerScore,
            secondaryContactPhone: f.secondContactPhone.isEmpty ? null : f.secondContactPhone,
          );
        }
        await ListingService.activateListing(id);
      });

  Future<bool> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
    if (!state.hasError) {
      ref.invalidate(myListingsProvider);
      ref.invalidate(mandiRatesProvider);
    }
    return !state.hasError;
  }
}

final listingSubmitProvider =
    AutoDisposeAsyncNotifierProvider<ListingSubmitNotifier, void>(ListingSubmitNotifier.new);

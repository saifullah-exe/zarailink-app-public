import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/voice/mandate_parser.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../services/listing_services.dart';


// Tracks whether a network call is in flight
final isSubmittingProvider = StateProvider<bool>((ref) => false);

class Listingdetails extends ConsumerStatefulWidget {
  @override
  ConsumerState<Listingdetails> createState() => ListingState();
}

class ListingState extends ConsumerState<Listingdetails> {
  // ── Constants ────────────────────────────────────────────────────────
  static const Color _darkGreen = AppColors.deepGreen;
  static const Color _cardBorder = AppColors.platinum;
  static const Color _bg = AppColors.whiteSmoke;
  static const Color _label = AppColors.slate500;
  static const Color _inputBorder = AppColors.slate300;

  // ── Form options ─────────────────────────────────────────────────────

  // Values match API: 'grains' | 'fruits' | 'vegetables'
  final List<Map<String, String>> categories = [
    {'label': 'Grains',     'value': 'grains'},
    {'label': 'Vegetables', 'value': 'vegetables'},
    {'label': 'Fruits',     'value': 'fruits'},
  ];

  // Per-category crop lists — 'image' holds the asset path
  static final Map<String, List<Map<String, dynamic>>> _cropsByCategory = {
    'grains': [
      {'label': 'Wheat',  'image': null, 'icon': Icons.grass},
      {'label': 'Rice',   'image': null, 'icon': Icons.eco},
      {'label': 'Corn',   'image': null, 'icon': Icons.energy_savings_leaf},
      {'label': 'Maize',  'image': null, 'icon': Icons.spa},
      {'label': 'Barley', 'image': null, 'icon': Icons.filter_vintage},
    ],
    'fruits': [
      {'label': 'Mango',  'image': 'assets/images/mango.png'},
      {'label': 'Apple',  'image': 'assets/images/apple.png'},
      {'label': 'Orange', 'image': 'assets/images/orange.png'},
      {'label': 'Banana', 'image': 'assets/images/banana.png'},
      {'label': 'Grapes', 'image': 'assets/images/grapes.png'},
    ],
    'vegetables': [
      {'label': 'Tomato',  'image': 'assets/images/tomato.png'},
      {'label': 'Potato',  'image': 'assets/images/potato.png'},
      {'label': 'Onion',   'image': 'assets/images/onion.png'},
      {'label': 'Carrot',  'image': 'assets/images/carrot.png'},
    ],
  };

  List<Map<String, dynamic>> get _currentCropOptions =>
      selectedCategoryValue != null
          ? (_cropsByCategory[selectedCategoryValue!] ?? [])
          : [];

  // Values match API: 'Premium' | 'Standard' | 'Economy'
  final List<Map<String, dynamic>> qualityGrades = [
    {
      'label': 'Premium',
      'desc': 'Export quality, sorted and cleaned.',
      'icon': Icons.star_rounded,
      'iconColor': AppColors.orangeAccent,
    },
    {
      'label': 'Standard',
      'desc': 'Market average, acceptable moisture.',
      'icon': Icons.verified_rounded,
      'iconColor': AppColors.mutedGreen,
    },
    {
      'label': 'Economy',
      'desc': 'Below average, bulk use only.',
      'icon': Icons.remove_circle_outline_rounded,
      'iconColor': AppColors.slate400,
    },
  ];

  final List<String> provinces = [
    'Punjab',
    'Sindh',
    'KPK',
    'Balochistan',
    'Federal',
  ];
  final List<String> units = ['Maund', 'Kgs'];

  // ── State ────────────────────────────────────────────────────────────
  String? selectedCategoryValue;
  String selectedCrop = '';
  String selectedUnit = 'Maund';
  String selectedProvince = 'Punjab';
  int selectedGrade = 0;
  int selectedCropIdx = 0;

  // Negotiation mode: false = Manual, true = ZaraiAgent
  bool _zaraiAgentEnabled = false;

  // Mandate settings (only shown when ZaraiAgent is ON)
  bool _autoAcceptEnabled = true;
  bool _splitOrderAllowed = false;

  // Only set by voice fill; no form fields for these yet
  double? _minBuyerScore;
  double? _minPartitionMaund;

  List<File?> images = [null, null, null, null, null];
  final ImagePicker _picker = ImagePicker();

  // ── Controllers ──────────────────────────────────────────────────────
  final TextEditingController quantity = TextEditingController();
  final TextEditingController pricepu = TextEditingController();
  final TextEditingController reservationPrice = TextEditingController();
  final TextEditingController location = TextEditingController();
  final TextEditingController dateController = TextEditingController();

  @override
  void dispose() {
    quantity.dispose();
    pricepu.dispose();
    reservationPrice.dispose();
    location.dispose();
    dateController.dispose();
    super.dispose();
  }

  // ── UI helpers ───────────────────────────────────────────────────────
  InputDecoration _inputDeco({String? hint, Widget? prefix, Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _label, fontSize: 14.sp),
        prefixIcon: prefix,
        suffixIcon: suffix,
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        filled: true,
        fillColor: AppColors.matWhite,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: const BorderSide(color: _inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: const BorderSide(color: _darkGreen, width: 1.5),
        ),
      );

  Widget _sectionCard({
    required String number,
    required String title,
    required Widget child,
  }) => Container(
    margin: EdgeInsets.only(bottom: 16.h),
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.matWhite,
      borderRadius: BorderRadius.circular(16.r),
      border: Border.all(color: _cardBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _numberBadge(number),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: _darkGreen,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        child,
      ],
    ),
  );

  Widget _numberBadge(String n) => Container(
    width: 28.w,
    height: 28.h,
    decoration: const BoxDecoration(color: _darkGreen, shape: BoxShape.circle),
    child: Center(
      child: Text(
        n,
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.bold,
          color: AppColors.matWhite,
        ),
      ),
    ),
  );

  Widget _fieldLabel(String text) => Padding(
    padding: EdgeInsets.only(bottom: 6.h),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.slate700,
      ),
    ),
  );

  // ─────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isSubmitting = ref.watch(isSubmittingProvider);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.matBlack),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.tr('create_listing'),
          style: TextStyle(
            fontSize: 17.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.matBlack,
          ),
        ),
        centerTitle: true,
        actions: [
          // Save as draft (step 1 only — no mandate/activate)
          TextButton(
            onPressed: isSubmitting ? null : _saveDraft,
            child: Text(
              context.tr('draft'),
              style: TextStyle(
                fontSize: 15.sp,
                color: AppColors.orangeAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: Column(
                children: [
                  _buildVoiceFill(),
                  _buildProductDetails(),
                  _buildQuantityPricing(),
                  _buildQualityGrade(),
                  _buildPhotos(),
                  _buildLocationExpiry(),
                  _buildMandateSettings(), // Section 6 — ZaraiAgent rules
                ],
              ),
            ),
          ),

          // ── Post Listing button ──────────────────────────────────────
          Container(
            color: AppColors.matWhite,
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
            child: SizedBox(
              width: double.infinity,
              height: 52.h,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : _publishListing,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkGreen,
                  disabledBackgroundColor: _darkGreen.withOpacity(0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  elevation: 0,
                ),
                child: isSubmitting
                    ? const CircularProgressIndicator(color: AppColors.matWhite)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            context.tr('post_listing'),
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.matWhite,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          const Icon(
                            Icons.arrow_forward,
                            color: AppColors.matWhite,
                            size: 20,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Section 1: Product Details ────────────────────────────────────────
  Widget _buildProductDetails() => _sectionCard(
    number: '1',
    title: context.tr('product_details'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(context.tr('category')),
        DropdownButtonFormField<String>(
          isExpanded: true,
          value: selectedCategoryValue,
          decoration: _inputDeco(hint: context.tr('select_category')),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: categories
              .map(
                (c) => DropdownMenuItem(
                  value: c['value'],
                  child: Text(context.trValue(c['label']!)),
                ),
              )
              .toList(),
          onChanged: (v) {
            setState(() {
              selectedCategoryValue = v;
              // Reset crop selection to the first item of the new category
              selectedCropIdx = 0;
              final crops = _cropsByCategory[v] ?? [];
              selectedCrop = crops.isNotEmpty ? crops[0]['label'] as String : '';
            });
          },
        ),
        SizedBox(height: 16.h),

        // Only show crop picker once a category is selected
        if (selectedCategoryValue == null)
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: _inputBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16.sp, color: _label),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    context.tr('select_category_first'),
                    style: TextStyle(fontSize: 13.sp, color: _label),
                  ),
                ),
              ],
            ),
          )
        else ...[
          _fieldLabel(context.tr('select_crop')),
          SizedBox(
            height: 90.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _currentCropOptions.length,
              separatorBuilder: (_, __) => SizedBox(width: 10.w),
              itemBuilder: (context, i) {
                final crop = _currentCropOptions[i];
                final selected = selectedCropIdx == i;
                final String? imagePath = crop['image'] as String?;
                final IconData fallbackIcon =
                    (crop['icon'] as IconData?) ?? Icons.grass;

                return GestureDetector(
                  onTap: () => setState(() {
                    selectedCropIdx = i;
                    selectedCrop = crop['label'] as String;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 80.w,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.mintCream : AppColors.matWhite,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: selected ? _darkGreen : _inputBorder,
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Image if available, otherwise Icon
                        if (imagePath != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8.r),
                            child: Image.asset(
                              imagePath,
                              width: 38.w,
                              height: 38.h,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                fallbackIcon,
                                color: selected ? _darkGreen : _label,
                                size: 28.sp,
                              ),
                            ),
                          )
                        else
                          Icon(
                            fallbackIcon,
                            color: selected ? _darkGreen : _label,
                            size: 28.sp,
                          ),
                        SizedBox(height: 6.h),
                        Text(
                          context.trValue(crop['label'] as String),
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w500,
                            color: selected ? _darkGreen : _label,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    ),
  );

  // ── Section 2: Quantity & Pricing ─────────────────────────────────────
  Widget _buildQuantityPricing() => _sectionCard(
    number: '2',
    title: context.tr('qty_pricing'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(context.tr('available_qty')),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: _inputDeco(hint: '0.00'),
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              height: 50.h,
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              decoration: BoxDecoration(
                color: AppColors.matWhite,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: _inputBorder),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedUnit,
                  items: units
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(context.trValue(u), style: TextStyle(fontSize: 14.sp)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => selectedUnit = v!),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 14.h),

        _fieldLabel(context.tr('asking_price')),
        TextField(
          controller: pricepu,
          keyboardType: TextInputType.number,
          decoration: _inputDeco(hint: '0.00').copyWith(
            prefixIcon: Padding(
              padding: EdgeInsets.only(left: 14.w, right: 8.w),
              child: Text(
                context.tr('rs'),
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.matBlack87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            suffixIcon: Padding(
              padding: EdgeInsets.only(right: 14.w),
              child: Text(
                '/ maund',
                style: TextStyle(fontSize: 13.sp, color: _label),
              ),
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
          ),
        ),
      ],
    ),
  );

  // ── Section 3: Quality Grade ──────────────────────────────────────────
  Widget _buildQualityGrade() => _sectionCard(
    number: '3',
    title: context.tr('quality_grade'),
    child: Row(
      children: List.generate(qualityGrades.length, (i) {
        final grade = qualityGrades[i];
        final selected = selectedGrade == i;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => selectedGrade = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(
                right: i < qualityGrades.length - 1 ? 8.w : 0,
              ),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: AppColors.matWhite,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color: selected ? _darkGreen : _inputBorder,
                  width: selected ? 1.8 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        grade['icon'] as IconData,
                        color: grade['iconColor'] as Color,
                        size: 20.sp,
                      ),
                      Radio<int>(
                        value: i,
                        groupValue: selectedGrade,
                        activeColor: _darkGreen,
                        onChanged: (v) => setState(() => selectedGrade = v!),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    context.trValue(grade['label'] as String),
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.matBlack87,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    context.trValue(grade['desc'] as String),
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: _label,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    ),
  );

  // ── Section 4: Photos ─────────────────────────────────────────────────
  Widget _buildPhotos() => _sectionCard(
    number: '4',
    title: context.tr('photos'),
    child: Column(
      children: [
        GestureDetector(
          onTap: () => _showImageSourceSheet(0),
          child: Container(
            width: double.infinity,
            height: 140.h,
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: AppColors.slate300,
                style: BorderStyle.solid,
                width: 1.5,
              ),
            ),
            child: images[0] != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(11.r),
                    child: Image.file(images[0]!, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 48.w,
                        height: 48.h,
                        decoration: const BoxDecoration(
                          color: AppColors.dividerColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add_a_photo_outlined,
                          color: _label,
                          size: 22.sp,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        context.tr('upload_crop_photo'),
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.matBlack87,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        context.tr('photo_tip'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.sp, color: _label),
                      ),
                    ],
                  ),
          ),
        ),
        if (images.any((img) => img != null)) ...[
          SizedBox(height: 12.h),
          Row(
            children: List.generate(5, (i) {
              return Padding(
                padding: EdgeInsets.only(right: i < 4 ? 8.w : 0),
                child: GestureDetector(
                  onTap: () => _showImageSourceSheet(i),
                  child: Container(
                    width: 56.w,
                    height: 56.h,
                    decoration: BoxDecoration(
                      color: AppColors.slate100,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(color: _inputBorder),
                    ),
                    child: images[i] != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(9.r),
                            child: Image.file(images[i]!, fit: BoxFit.cover),
                          )
                        : Icon(Icons.add, color: _label, size: 20.sp),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    ),
  );

  // ── Section 5: Location & Expiry ──────────────────────────────────────
  Widget _buildLocationExpiry() => _sectionCard(
    number: '5',
    title: context.tr('location_expiry'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(context.tr('province')),
        DropdownButtonFormField<String>(
          value: selectedProvince,
          decoration: _inputDeco(hint: context.tr('select_province_s')),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: provinces
              .map((p) => DropdownMenuItem(value: p, child: Text(context.trValue(p))))
              .toList(),
          onChanged: (v) => setState(() => selectedProvince = v!),
        ),
        SizedBox(height: 14.h),

        _fieldLabel(context.tr('city_district')),
        TextField(
          controller: location,
          decoration: _inputDeco(hint: context.tr('city_hint')).copyWith(
            prefixIcon: Icon(
              Icons.location_on_outlined,
              color: _label,
              size: 20.sp,
            ),
          ),
        ),
        SizedBox(height: 14.h),

        _fieldLabel(context.tr('harvest_deadline')),
        TextField(
          controller: dateController,
          readOnly: true,
          onTap: _datePicker,
          decoration: _inputDeco(hint: 'dd / mm / yyyy').copyWith(
            prefixIcon: Icon(
              Icons.calendar_today_outlined,
              color: _label,
              size: 18.sp,
            ),
            suffixIcon: dateController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, color: _label, size: 18.sp),
                    onPressed: () => setState(() => dateController.clear()),
                  )
                : null,
          ),
        ),
      ],
    ),
  );

  // ── Section 6: Negotiation Mode ────────────────────────────────────
  // ── Voice fill (SDS Module 12): farmer speaks the listing terms ─────
  static const _voiceCrops = {
    'wheat': 'Wheat', 'maize': 'Maize', 'rice': 'Rice',
    'potato': 'Potato', 'tomato': 'Tomato', 'onion': 'Onion',
  };

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  Widget _buildVoiceFill() => Container(
    margin: EdgeInsets.only(bottom: 16.h),
    padding: EdgeInsets.all(14.w),
    decoration: BoxDecoration(
      color: AppColors.mintCream,
      borderRadius: BorderRadius.circular(12.r),
      border: Border.all(color: AppColors.lightMint),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('voice_fill_hint'),
          style: TextStyle(fontSize: 13.sp, color: _darkGreen, height: 1.6),
        ),
        SizedBox(height: 10.h),
        VoiceMicButton(label: context.tr('voice_fill'), onTranscript: _applyVoice),
      ],
    ),
  );

  Future<void> _applyVoice(String transcript) async {
    final voice = ref.read(voiceServiceProvider);
    final d = parseMandate(transcript);
    if (d.isEmpty) {
      _showSnack('${context.tr('not_understood')}: $transcript');
      unawaited(speakAloud(voice, context.tr('say_again')));
      return;
    }
    setState(() {
      final label = _voiceCrops[d.crop];
      for (final e in _cropsByCategory.entries) {
        final i = e.value.indexWhere((c) => c['label'] == label);
        if (i >= 0) {
          selectedCategoryValue = e.key;
          selectedCropIdx = i;
          selectedCrop = label!;
        }
      }
      if (d.quantityKg != null) {
        selectedUnit = 'Maund';
        quantity.text = _fmt(d.quantityKg! / 40);
      }
      // Form prices are per maund; the parser keeps the unit that was spoken
      if (d.preferredPrice != null) pricepu.text = _fmt(d.perMaund(d.preferredPrice)!);
      if (d.reservationPrice != null) {
        reservationPrice.text = _fmt(d.perMaund(d.reservationPrice)!);
        _zaraiAgentEnabled = true;
      }
      if (d.minOrderKg != null) {
        _splitOrderAllowed = true;
        _minPartitionMaund = d.minOrderKg! / 40;
      }
      if (d.minBuyerScore != null) {
        _minBuyerScore = d.minBuyerScore;
        _zaraiAgentEnabled = true;
      }
      if (d.deadlineDays != null) {
        final t = DateTime.now().add(Duration(days: d.deadlineDays!));
        dateController.text = '${t.day}/${t.month}/${t.year}';
      }
    });
    final summary = mandateSummaryUrdu(d);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(summary, textDirection: TextDirection.rtl),
      duration: const Duration(seconds: 6),
    ));
    unawaited(speakAloud(voice, '$summary ${context.tr('check_and_post')}'));
  }

  Widget _buildMandateSettings() => _sectionCard(
    number: '6',
    title: context.tr('negotiation_mode'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Mode selector ──────────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: _ModeCard(
                title: context.tr('manual'),
                subtitle: context.tr('manual_desc'),
                icon: Icons.person_outline_rounded,
                selected: !_zaraiAgentEnabled,
                onTap: () => setState(() => _zaraiAgentEnabled = false),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _ModeCard(
                title: 'ZaraiAgent',
                subtitle: context.tr('agent_desc'),
                icon: Icons.smart_toy_rounded,
                selected: _zaraiAgentEnabled,
                onTap: () => setState(() => _zaraiAgentEnabled = true),
              ),
            ),
          ],
        ),

        // ── ZaraiAgent-only settings (only visible when agent is ON) ────
        if (_zaraiAgentEnabled) ...[
          SizedBox(height: 16.h),
          // Info banner
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: AppColors.mintCream,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: AppColors.lightMint),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: _darkGreen, size: 18.sp),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    context.tr('agent_info'),
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: _darkGreen,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),

          // Minimum (reservation) price
          _fieldLabel(context.tr('min_price_label')),
          TextField(
            controller: reservationPrice,
            keyboardType: TextInputType.number,
            decoration: _inputDeco(hint: '0.00').copyWith(
              prefixIcon: Padding(
                padding: EdgeInsets.only(left: 14.w, right: 8.w),
                child: Text(
                  context.tr('rs'),
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.matBlack87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 0,
                minHeight: 0,
              ),
              helperText: context.tr('min_price_help'),
              helperStyle: TextStyle(fontSize: 11.sp, color: _label),
            ),
          ),
          SizedBox(height: 16.h),

          // Auto-accept toggle
          _toggleRow(
            label: context.tr('auto_accept'),
            subtitle: context.tr('auto_accept_desc'),
            value: _autoAcceptEnabled,
            onChanged: (v) => setState(() => _autoAcceptEnabled = v),
          ),
          SizedBox(height: 12.h),

          // Split order toggle
          _toggleRow(
            label: context.tr('split_orders'),
            subtitle: context.tr('split_orders_desc'),
            value: _splitOrderAllowed,
            onChanged: (v) => setState(() => _splitOrderAllowed = v),
          ),
        ] else ...[
          SizedBox(height: 12.h),
          // Split order toggle is also relevant for manual mode
          _toggleRow(
            label: context.tr('split_orders'),
            subtitle: context.tr('split_orders_desc'),
            value: _splitOrderAllowed,
            onChanged: (v) => setState(() => _splitOrderAllowed = v),
          ),
        ],
      ],
    ),
  );

  Widget _toggleRow({
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.slate700,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12.sp, color: _label),
            ),
          ],
        ),
      ),
      Switch(value: value, onChanged: onChanged, activeColor: _darkGreen),
    ],
  );

  // ─────────────────────────────────────────────────────────────────────
  // Image Picker
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _pickImage(int index, ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      imageQuality: 75,
    );
    if (picked != null) setState(() => images[index] = File(picked.path));
  }

  void _showImageSourceSheet(int index) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr('image_source'),
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 20.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _sourceOption(context.tr('camera'), Icons.camera_alt, () {
                  Navigator.pop(context);
                  _pickImage(index, ImageSource.camera);
                }),
                _sourceOption(context.tr('gallery'), Icons.photo_library, () {
                  Navigator.pop(context);
                  _pickImage(index, ImageSource.gallery);
                }),
              ],
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _sourceOption(String label, IconData icon, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 60.w,
              height: 60.h,
              decoration: BoxDecoration(
                color: _darkGreen,
                borderRadius: BorderRadius.circular(15.r),
              ),
              child: Icon(icon, color: AppColors.matWhite, size: 28.sp),
            ),
            SizedBox(height: 8.h),
            Text(label, style: TextStyle(fontSize: 13.sp)),
          ],
        ),
      );

  // ─────────────────────────────────────────────────────────────────────
  // Date Picker
  // ─────────────────────────────────────────────────────────────────────
  Future<void> _datePicker() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      initialDate: DateTime.now().add(const Duration(days: 7)),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(
        () => dateController.text = '${date.day}/${date.month}/${date.year}',
      );
    }
  }

  // ─────────────────────────────────────────────────────────────────────
  // Validation helpers
  // ─────────────────────────────────────────────────────────────────────
  bool _validateBasicFields() {
    if (selectedCategoryValue == null) {
      _showSnack(context.tr('err_category'));
      return false;
    }
    if (selectedCrop.isEmpty) {
      _showSnack(context.tr('err_crop'));
      return false;
    }
    if (quantity.text.trim().isEmpty) {
      _showSnack(context.tr('err_qty'));
      return false;
    }
    if (pricepu.text.trim().isEmpty) {
      _showSnack(context.tr('err_price'));
      return false;
    }
    if (location.text.trim().isEmpty) {
      _showSnack(context.tr('err_city'));
      return false;
    }
    if (dateController.text.trim().isEmpty) {
      _showSnack(context.tr('err_date'));
      return false;
    }
    return true;
  }

  bool _validateMandateFields() {
    // Only required when ZaraiAgent is enabled
    if (!_zaraiAgentEnabled) return true;

    if (reservationPrice.text.trim().isEmpty) {
      _showSnack(context.tr('err_min_price'));
      return false;
    }
    final asking = double.tryParse(pricepu.text) ?? 0;
    final reserve = double.tryParse(reservationPrice.text) ?? 0;
    if (reserve <= 0) {
      _showSnack(context.tr('err_min_zero'));
      return false;
    }
    if (reserve > asking) {
      _showSnack(context.tr('err_min_gt_ask'));
      return false;
    }
    return true;
  }

  // ─────────────────────────────────────────────────────────────────────
  // Helpers: parse form values
  // ─────────────────────────────────────────────────────────────────────

  /// Converts quantity to maunds regardless of selected unit.
  double _quantityInMaunds() {
    final raw = double.tryParse(quantity.text) ?? 0;
    return selectedUnit == 'Kgs' ? raw / 40 : raw; // 1 maund = 40 kg
  }

  /// Converts dd/mm/yyyy → yyyy-MM-dd (API format).
  String _toApiDate(String ddmmyyyy) {
    final parts = ddmmyyyy.split('/');
    return '${parts[2].padLeft(4, '0')}-'
        '${parts[1].padLeft(2, '0')}-'
        '${parts[0].padLeft(2, '0')}';
  }

  /// Converts dd/mm/yyyy → DateTime at end of that day UTC.
  DateTime _toDeadlineDateTime(String ddmmyyyy) {
    final parts = ddmmyyyy.split('/');
    return DateTime.utc(
      int.parse(parts[2]),
      int.parse(parts[1]),
      int.parse(parts[0]),
      23,
      59,
      59,
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // Actions
  // ─────────────────────────────────────────────────────────────────────

  /// Draft: creates the listing only (status = draft). No mandate/activate.
  Future<void> _saveDraft() async {
    if (!_validateBasicFields()) return;

    ref.read(isSubmittingProvider.notifier).state = true;
    try {
      await ListingService.createListing(
        cropType: selectedCrop,
        category: selectedCategoryValue!,
        quantityMaund: _quantityInMaunds(),
        minPartitionSizeMaund: 1.0, // default: 1 maund minimum split
        unitPricePkr: double.parse(pricepu.text),
        qualityGrade: qualityGrades[selectedGrade]['label'] as String,
        expectedHarvestDt: _toApiDate(dateController.text),
        pickupLocation: '${location.text.trim()}, $selectedProvince',
        agentAutoNegotiate: _zaraiAgentEnabled,
        image: images.firstWhere((f) => f != null, orElse: () => null),
      );

      if (!mounted) return;
      _showSnack(context.tr('draft_saved'));
      Navigator.pop(context);
    } catch (e) {
      _showSnack('${context.tr('error')}: $e');
    } finally {
      if (mounted) ref.read(isSubmittingProvider.notifier).state = false;
    }
  }

  /// Publish: create → set mandate → activate.
  Future<void> _publishListing() async {
    if (!_validateBasicFields()) return;
    if (!_validateMandateFields()) return;

    ref.read(isSubmittingProvider.notifier).state = true;
    try {
      // Step 1 — Create draft
      final listing = await ListingService.createListing(
        cropType: selectedCrop,
        category: selectedCategoryValue!,
        quantityMaund: _quantityInMaunds(),
        minPartitionSizeMaund:
            _splitOrderAllowed ? (_minPartitionMaund ?? 1.0) : _quantityInMaunds(),
        unitPricePkr: double.parse(pricepu.text),
        qualityGrade: qualityGrades[selectedGrade]['label'] as String,
        expectedHarvestDt: _toApiDate(dateController.text),
        pickupLocation: '${location.text.trim()}, $selectedProvince',
        agentAutoNegotiate: _zaraiAgentEnabled,
        image: images.firstWhere((f) => f != null, orElse: () => null),
      );

      // Step 2 — Set mandate (only when ZaraiAgent mode is on)
      if (_zaraiAgentEnabled) {
        await ListingService.setMandate(
          listingId: listing.id,
          reservationPrice: double.parse(reservationPrice.text),
          preferredPrice: double.parse(pricepu.text),
          deadline: _toDeadlineDateTime(dateController.text),
          autoAcceptEnabled: _autoAcceptEnabled,
          splitOrderAllowed: _splitOrderAllowed,
          minBuyerScore: _minBuyerScore,
        );
      }

      // Step 3 — Activate
      await ListingService.activateListing(listing.id);

      if (!mounted) return;
      _showSnack(context.tr('listing_published'));
      Navigator.pop(context);
    } catch (e) {
      _showSnack('${context.tr('error')}: $e');
    } finally {
      if (mounted) ref.read(isSubmittingProvider.notifier).state = false;
    }
  }

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

// ─────────────────────────────────────────────────────────────────────────────
// Mode Card — Manual / ZaraiAgent selector tile
// ─────────────────────────────────────────────────────────────────────────────
class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const green = AppColors.deepGreen;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: selected ? AppColors.mintCream : AppColors.matWhite,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: selected ? green : AppColors.slate300,
            width: selected ? 2.0 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: green.withOpacity(0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon,
                    color: selected ? green : AppColors.slate500,
                    size: 20.sp),
                const Spacer(),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? green : AppColors.slate300,
                  size: 18.sp,
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: selected ? green : AppColors.almostBlack,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.sp,
                color: AppColors.slate500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

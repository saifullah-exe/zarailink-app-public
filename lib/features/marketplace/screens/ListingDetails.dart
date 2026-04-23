import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


final supabase = Supabase.instance.client;
final isSubmittingProvider = StateProvider<bool>((ref) => false);

class Listingdetails extends ConsumerStatefulWidget {
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => ListingState();
}

class ListingState extends ConsumerState<Listingdetails> {

  final List<Map<String, dynamic>> cropOptions = [
    {'label': 'Wheat', 'icon': Icons.grass},
    {'label': 'Rice',  'icon': Icons.eco},
    {'label': 'Corn',  'icon': Icons.energy_savings_leaf},
    {'label': 'Maize', 'icon': Icons.spa},
  ];

  final List<String> categories  = ['Grains', 'Vegetables', 'Fruits', 'Pulses'];
  final List<String> province    = ['Punjab', 'Sindh', 'KPK', 'Balochistan', 'Federal'];
  final List<String> units       = ['Maund', 'Kgs'];

  final List<Map<String, dynamic>> qualityGrades = [
    {
      'label': 'Premium',
      'desc': 'Export quality, sorted and cleaned.',
      'icon': Icons.star_rounded,
      'iconColor': const Color(0xFFF5A623),
    },
    {
      'label': 'Standard',
      'desc': 'Market average quality, acceptable moisture.',
      'icon': Icons.verified_rounded,
      'iconColor': const Color(0xFF5C8A6B),
    },
  ];


  String? selectedCategory;
  String  selectedCrop     = 'Wheat';
  String  selectedUnit     = 'Maund';
  String  selectedProvince = 'Punjab';
  int     selectedGrade    = 0;
  int     selectedCropIdx  = 0;

  List<File?> images = [null, null, null, null, null];
  final ImagePicker _picker = ImagePicker();

  final TextEditingController quantity     = TextEditingController();
  final TextEditingController pricepu      = TextEditingController();
  final TextEditingController location     = TextEditingController();
  final TextEditingController dateController = TextEditingController();


  static const Color _darkGreen   = Color(0xFF1B3A2D);
  static const Color _cardBorder  = Color(0xFFE4E4E4);
  static const Color _bg          = Color(0xFFF6F6F6);
  static const Color _label       = Color(0xFF6B7280);
  static const Color _inputBorder = Color(0xFFD1D5DB);


  InputDecoration _inputDeco({String? hint, Widget? prefix, Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _label, fontSize: 14.sp),
        prefixIcon: prefix,
        suffixIcon: suffix,
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: const BorderSide(color: _inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.r),
          borderSide: const BorderSide(color: _darkGreen, width: 1.5),
        ),
      );

  Widget _sectionCard({required String number, required String title, required Widget child}) =>
      Container(
        margin: EdgeInsets.only(bottom: 16.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: _cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _numberBadge(number),
              SizedBox(width: 10.w),
              Text(title,
                  style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: _darkGreen)),
            ]),
            SizedBox(height: 16.h),
            child,
          ],
        ),
      );

  Widget _numberBadge(String n) => Container(
    width: 28.w,
    height: 28.h,
    decoration: BoxDecoration(
      color: n == '1' ? _darkGreen : const Color(0xFFEEEEEE),
      shape: BoxShape.circle,
    ),
    child: Center(
      child: Text(n,
          style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.bold,
              color: n == '1' ? Colors.white : _label)),
    ),
  );

  Widget _fieldLabel(String text) => Padding(
    padding: EdgeInsets.only(bottom: 6.h),
    child: Text(text,
        style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151))),
  );


  @override
  Widget build(BuildContext context) {
    final isSubmitting = ref.watch(isSubmittingProvider);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Create Listing',
            style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w600,
                color: Colors.black)),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {},
            child: Text('Draft',
                style: TextStyle(
                    fontSize: 15.sp,
                    color: const Color(0xFFF5A623),
                    fontWeight: FontWeight.w600)),
          )
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: Column(children: [
                _buildProductDetails(),
                _buildQuantityPricing(),
                _buildQualityGrade(),
                _buildPhotos(),
                _buildLocationExpiry(),
              ]),
            ),
          ),

          // ── Post Listing Button ──────────────────────────────────────
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
            child: SizedBox(
              width: double.infinity,
              height: 52.h,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : _PublishingData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkGreen,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r)),
                  elevation: 0,
                ),
                child: isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Post Listing',
                        style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                    SizedBox(width: 8.w),
                    const Icon(Icons.arrow_forward,
                        color: Colors.white, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Section 1 : Product Details ────────────────────────────────────────
  Widget _buildProductDetails() => _sectionCard(
    number: '1',
    title: 'Product Details',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category dropdown
        _fieldLabel('Category'),
        DropdownButtonFormField<String>(
          value: selectedCategory,
          decoration: _inputDeco(hint: 'Select a category'),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: categories
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: (v) => setState(() => selectedCategory = v),
        ),
        SizedBox(height: 16.h),

        // Crop selector cards
        _fieldLabel('Select Crop'),
        SizedBox(
          height: 90.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cropOptions.length,
            separatorBuilder: (_, __) => SizedBox(width: 10.w),
            itemBuilder: (context, i) {
              final crop = cropOptions[i];
              final selected = selectedCropIdx == i;
              return GestureDetector(
                onTap: () => setState(() {
                  selectedCropIdx = i;
                  selectedCrop = crop['label'];
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 80.w,
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFFF0F7F3) : Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: selected ? _darkGreen : _inputBorder,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(crop['icon'] as IconData,
                          color: selected ? _darkGreen : _label,
                          size: 28.sp),
                      SizedBox(height: 6.h),
                      Text(crop['label'] as String,
                          style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w500,
                              color: selected ? _darkGreen : _label)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  // ── Section 2 : Quantity & Pricing ─────────────────────────────────────
  Widget _buildQuantityPricing() => _sectionCard(
    number: '2',
    title: 'Quantity & Pricing',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel('Available Quantity'),
        Row(children: [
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
              color: Colors.white,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: _inputBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedUnit,
                items: units
                    .map((u) => DropdownMenuItem(value: u, child: Text(u, style: TextStyle(fontSize: 14.sp))))
                    .toList(),
                onChanged: (v) => setState(() => selectedUnit = v!),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
              ),
            ),
          ),
        ]),
        SizedBox(height: 14.h),

        _fieldLabel('Asking Price'),
        TextField(
          controller: pricepu,
          keyboardType: TextInputType.number,
          decoration: _inputDeco(hint: '0.00').copyWith(
            prefixIcon: Padding(
              padding: EdgeInsets.only(left: 14.w, right: 8.w),
              child: Text('Rs',
                  style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.black87,
                      fontWeight: FontWeight.w600)),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: Padding(
              padding: EdgeInsets.only(right: 14.w),
              child: Text('/ unit',
                  style: TextStyle(fontSize: 13.sp, color: _label)),
            ),
            suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        ),
      ],
    ),
  );

  // ── Section 3 : Quality Grade ──────────────────────────────────────────
  Widget _buildQualityGrade() => _sectionCard(
    number: '3',
    title: 'Quality Grade',
    child: Row(
      children: List.generate(qualityGrades.length, (i) {
        final grade = qualityGrades[i];
        final selected = selectedGrade == i;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => selectedGrade = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: i == 0 ? 8.w : 0),
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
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
                      Icon(grade['icon'] as IconData,
                          color: grade['iconColor'] as Color, size: 22.sp),
                      Radio<int>(
                        value: i,
                        groupValue: selectedGrade,
                        activeColor: _darkGreen,
                        onChanged: (v) => setState(() => selectedGrade = v!),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Text(grade['label'] as String,
                      style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87)),
                  SizedBox(height: 4.h),
                  Text(grade['desc'] as String,
                      style: TextStyle(fontSize: 12.sp, color: _label, height: 1.4)),
                ],
              ),
            ),
          ),
        );
      }),
    ),
  );

  // ── Section 4 : Photos ─────────────────────────────────────────────────
  Widget _buildPhotos() => _sectionCard(
    number: '4',
    title: 'Photos',
    child: Column(
      children: [
        // Main upload zone
        GestureDetector(
          onTap: () => _showImageSourceSheet(0),
          child: Container(
            width: double.infinity,
            height: 140.h,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                  color: const Color(0xFFD1D5DB),
                  style: BorderStyle.solid,
                  width: 1.5),
            ),
            child: images[0] != null
                ? ClipRRect(
                borderRadius: BorderRadius.circular(11.r),
                child: Image.file(images[0]!, fit: BoxFit.cover))
                : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48.w,
                  height: 48.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEEEEE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.add_a_photo_outlined,
                      color: _label, size: 22.sp),
                ),
                SizedBox(height: 10.h),
                Text('Upload Crop Photos',
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87)),
                SizedBox(height: 4.h),
                Text('Tap here to add up to 5 clear images.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.sp, color: _label)),
                Text('Good photos increase chances of a quick sale.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.sp, color: _label)),
              ],
            ),
          ),
        ),

        // Extra image slots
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
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(color: _inputBorder),
                    ),
                    child: images[i] != null
                        ? ClipRRect(
                        borderRadius: BorderRadius.circular(9.r),
                        child: Image.file(images[i]!, fit: BoxFit.cover))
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

  // ── Image Picker ────────────────────────────────────────────────────────
  Future<void> _ImagePicker(int index, ImageSource source) async {
    final XFile? picked = await _picker.pickImage(source: source, imageQuality: 75);
    if (picked != null) setState(() => images[index] = File(picked.path));
  }

  void _showImageSourceSheet(int index) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
      builder: (context) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Select Image Source',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 20.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _sourceOption('Camera', Icons.camera_alt, () {
                  Navigator.pop(context);
                  _ImagePicker(index, ImageSource.camera);
                }),
                _sourceOption('Gallery', Icons.photo_library, () {
                  Navigator.pop(context);
                  _ImagePicker(index, ImageSource.gallery);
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
        child: Column(children: [
          Container(
            width: 60.w,
            height: 60.h,
            decoration: BoxDecoration(
                color: _darkGreen, borderRadius: BorderRadius.circular(15.r)),
            child: Icon(icon, color: Colors.white, size: 28.sp),
          ),
          SizedBox(height: 8.h),
          Text(label, style: TextStyle(fontSize: 13.sp)),
        ]),
      );


  // ── Section 5 : Location & Expiry ─────────────────────────────────────
  Widget _buildLocationExpiry() => _sectionCard(
    number: '5',
    title: 'Location & Expiry',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Province
        _fieldLabel('Province'),
        DropdownButtonFormField<String>(
          value: selectedProvince,
          decoration: _inputDeco(hint: 'Select province'),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: province
              .map((p) => DropdownMenuItem(value: p, child: Text(p)))
              .toList(),
          onChanged: (v) => setState(() => selectedProvince = v!),
        ),
        SizedBox(height: 14.h),

        // City / District
        _fieldLabel('City / District'),
        TextField(
          controller: location,
          decoration: _inputDeco(hint: 'e.g. Islamabad').copyWith(
            prefixIcon: Icon(Icons.location_on_outlined,
                color: _label, size: 20.sp),
          ),
        ),
        SizedBox(height: 14.h),

        // Expiry Date
        _fieldLabel('Listing Expires At'),
        TextField(
          controller: dateController,
          readOnly: true,
          onTap: datepicker,
          decoration: _inputDeco(hint: 'dd / mm / yyyy').copyWith(
            prefixIcon: Icon(Icons.calendar_today_outlined,
                color: _label, size: 18.sp),
            suffixIcon: dateController.text.isNotEmpty
                ? IconButton(
              icon: Icon(Icons.close, color: _label, size: 18.sp),
              onPressed: () =>
                  setState(() => dateController.clear()),
            )
                : null,
          ),
        ),
      ],
    ),
  );
  // ── Date picker ─────────────────────────────────────────────────────────
  Future<void> datepicker() async {
    final date = await showDatePicker(
        context: context,
        firstDate: DateTime.now(),
        initialDate: DateTime.now(),
        lastDate: DateTime(2100));
    if (date != null) {
      setState(() =>
      dateController.text = '${date.day}/${date.month}/${date.year}');
    }
  }

  // ── Cloudinary upload ────────────────────────────────────────────────────
  Future<String?> _UploadDatatoCloud(File image) async {
    final cloudname = dotenv.env['CLOUDINARY_CLOUD_NAME']!;
    const uploadPreset = 'zarailink_listings';
    final uri =
    Uri.parse('https://api.cloudinary.com/v1_1/$cloudname/image/upload');
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = 'zarailink/listings'
      ..files.add(await http.MultipartFile.fromPath('file', image.path));
    final response = await request.send();
    final body = jsonDecode(await response.stream.bytesToString());
    return body['secure_url'] as String?;
  }

  // ── Publish ──────────────────────────────────────────────────────────────
  Future<void> _PublishingData() async {
    // ── Validate ──────────────────────────────────────────
    if (quantity.text.trim().isEmpty) {
      _showSnack('Please enter a quantity'); return;
    }
    if (pricepu.text.trim().isEmpty) {
      _showSnack('Please enter a price'); return;
    }
    if (location.text.trim().isEmpty) {
      _showSnack('Please enter a city'); return;
    }
    if (dateController.text.trim().isEmpty) {
      _showSnack('Please select an expiry date'); return;
    }

    ref.read(isSubmittingProvider.notifier).state = true;
    try {
      List<String> photoUrls = [];
      for (var image in images) {
        if (image != null) {
          final url = await _UploadDatatoCloud(image);
          if (url != null) photoUrls.add(url);
        }
      }

      final double quant = double.tryParse(quantity.text) ?? 0;
      final double quantKgs = selectedUnit == 'Maund' ? quant * 40 : quant;
      final dateParts = dateController.text.split('/');
      final expiresAt = DateTime(
        int.parse(dateParts[2]),
        int.parse(dateParts[1]),
        int.parse(dateParts[0]),
      );

      await supabase.from('listings').insert({
        'farmer_id': supabase.auth.currentUser!.id,
        'crop_type': selectedCrop,
        'title': selectedCrop,
        'quantity_kg': quantKgs,
        'quantity_available_kg': quantKgs,
        'unit_price_pkr': double.tryParse(pricepu.text) ?? 0,
        'quality_grade': qualityGrades[selectedGrade]['label'].toString().toLowerCase(),
        'photos_json': photoUrls,
        'province': selectedProvince,
        'district': location.text.trim(),
        'status': 'active',
        'expires_at': expiresAt.toIso8601String(),
      });

      if (!mounted) return;
      _showSnack('Listing Published! ✓');
      Navigator.pop(context);
    } catch (e) {
      _showSnack('Error: $e');
    } finally {
      if (mounted) ref.read(isSubmittingProvider.notifier).state = false;
    }
  }

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));


}
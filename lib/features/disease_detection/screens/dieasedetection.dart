import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../diseaseScan.dart';
import '../services/disease_service.dart';
import 'resultscreen.dart';

class DiseaseDetection extends StatefulWidget {
  const DiseaseDetection({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => DiseaseState();
}

class DiseaseState extends State<DiseaseDetection> {
  // ── State ────────────────────────────────────────────────────────────────
  File? _pickedImage;
  String? _selectedCrop;
  bool _isDetecting = false;

  static const List<String> _cropTypes = [
    'Cotton',
    'Rice',
    'Wheat',
    'Tomato',
    'Maize',
    'Potato',
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // Image Picking
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (image != null && mounted) {
        setState(() => _pickedImage = File(image.path));
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        _showSnack('Could not pick image. Please try again.');
      }
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.matWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            Padding(
              padding: EdgeInsets.only(top: 16.h, bottom: 8.h),
              child: Center(
                child: Text(
                  'Select Image Source',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.almostBlack,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.photo_camera, color: AppColors.forestGreen),
              title: Text(
                'Take a Picture',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.almostBlack),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library, color: AppColors.forestGreen),
              title: Text(
                'Open Gallery',
                style: TextStyle(
                    fontWeight: FontWeight.w600, color: AppColors.almostBlack),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
            SizedBox(height: 10.h),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Disease Detection API Call
  // ─────────────────────────────────────────────────────────────────────────
  Future<void> _runDetection() async {
    if (_pickedImage == null || _selectedCrop == null) return;

    setState(() => _isDetecting = true);

    try {
      final result = await DiseaseService.predict(
        imageFile: _pickedImage!,
        cropName: _selectedCrop!,
      );

      if (!mounted) return;
      setState(() => _isDetecting = false);

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DiseaseResultScreen(
            imageFile: _pickedImage!,
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDetecting = false);
      _showSnack('Detection failed: ${e.toString()}');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.errorColor,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // Show loading overlay while detecting
    if (_isDetecting) return _buildLoadingScreen();

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────
              Text(
                'Crop Disease Detection',
                style: TextStyle(
                  fontSize: 26.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.almostBlack,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Identify threats and protect your yield in seconds.',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.matGrey600,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 18.h),

              // ── Offline On-Device AI Scanner banner ──
              _buildOnDeviceScannerBanner(),
              SizedBox(height: 16.h),

              // ── Crop Dropdown ────────────────────────────────────────
              _buildDropDown(),
              SizedBox(height: 20.h),

              // ── Image Picker Area ─────────────────────────────────────
              _buildImagePickerArea(),
              SizedBox(height: 20.h),

              // ── Detect Button (shown when both are selected) ──────────
              if (_pickedImage != null && _selectedCrop != null)
                _buildDetectButton(),

              SizedBox(height: 28.h),

              // ── How to take a good scan ───────────────────────────────
              Text(
                'How to take a good scan',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.almostBlack,
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildInstructionCard(Icons.straighten, '15cm\nDistance'),
                  _buildInstructionCard(
                      Icons.wb_sunny_outlined, 'Clear\nLighting'),
                  _buildInstructionCard(
                      Icons.center_focus_weak, 'Center\nFocus'),
                ],
              ),
              SizedBox(height: 28.h),

              // ── Recent Scans ─────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Scans',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.almostBlack,
                    ),
                  ),
                  Text(
                    'View All',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forestGreen,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              _buildRecentScanCard(
                imagePath: 'assets/images/wheatcrop.jpg',
                title: 'Wheat',
                date: 'Oct 12',
                diseaseText: 'Leaf Rust - 87%',
                diseaseColor: AppColors.errorColor,
                suggestionText: 'Immediate treatment recommended',
                suggestionIcon: Icons.info,
              ),
              _buildRecentScanCard(
                imagePath: 'assets/images/tomato.jpg',
                title: 'Tomato',
                date: 'Oct 10',
                diseaseText: 'Healthy - 94%',
                diseaseColor: AppColors.almostBlack,
                suggestionText: 'Optimal growth conditions',
                suggestionIcon: Icons.check_circle,
              ),
              _buildRecentScanCard(
                imagePath: 'assets/images/cotton.jpg',
                title: 'Cotton',
                date: 'Oct 05',
                diseaseText: 'Blight - 62%',
                diseaseColor: const Color(0xFF8D6E63),
                suggestionText: 'Monitor spread over next 48h',
                suggestionIcon: Icons.warning_rounded,
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Loading Screen (shown while API call is in progress)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pulsing icon
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1.1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeInOut,
              builder: (_, scale, child) => Transform.scale(
                scale: scale,
                child: child,
              ),
              onEnd: () => setState(() {}),
              child: Container(
                width: 96.w,
                height: 96.w,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.pineGreen, AppColors.veryDarkGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.pineGreen.withOpacity(0.35),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.eco_rounded,
                  size: 48.sp,
                  color: AppColors.matWhite,
                ),
              ),
            ),
            SizedBox(height: 32.h),
            Text(
              'Analyzing your crop…',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.almostBlack,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              'Our AI is scanning for diseases.\nThis may take a moment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColors.matGrey600,
                height: 1.5,
              ),
            ),
            SizedBox(height: 36.h),
            SizedBox(
              width: 200.w,
              child: LinearProgressIndicator(
                backgroundColor: AppColors.slate200,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.pineGreen),
                minHeight: 4.h,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnDeviceScannerBanner() {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.green50,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.seaGreen.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: AppColors.forestGreen,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(Icons.bolt_rounded, color: Colors.white, size: 22.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'On-Device AI Scanner',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.almostBlack,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Offline detection for Cotton, Rice, Wheat & Tomato',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppColors.slate500,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DiseaseScanScreen()),
              );
            },
            style: TextButton.styleFrom(
              backgroundColor: AppColors.forestGreen,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              'Open',
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Crop Dropdown
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildDropDown() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        border: Border.all(color: AppColors.slate200),
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButton<String>(
        value: _selectedCrop,
        hint: Row(
          children: [
            Icon(Icons.grass_outlined,
                color: AppColors.matGrey500, size: 18.sp),
            SizedBox(width: 8.w),
            Text(
              'Select Crop Type',
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColors.matGrey500,
              ),
            ),
          ],
        ),
        isExpanded: true,
        underline: const SizedBox(),
        icon: Icon(Icons.keyboard_arrow_down_rounded,
            color: AppColors.slate500, size: 22.sp),
        items: _cropTypes.map((String crop) {
          return DropdownMenuItem<String>(
            value: crop,
            child: Text(
              crop,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.almostBlack,
              ),
            ),
          );
        }).toList(),
        onChanged: (String? newValue) {
          setState(() => _selectedCrop = newValue);
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Image Picker Area (tap to pick / shows preview)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildImagePickerArea() {
    return GestureDetector(
      onTap: _showImageSourceSheet,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        height: _pickedImage != null ? 220.h : 180.h,
        decoration: BoxDecoration(
          color: _pickedImage != null ? Colors.transparent : AppColors.mintCream,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: _pickedImage != null
                ? AppColors.forestGreen.withOpacity(0.4)
                : AppColors.slate200,
            width: 2,
            style: _pickedImage != null ? BorderStyle.solid : BorderStyle.solid,
          ),
        ),
        child: _pickedImage != null
            ? _buildImagePreview()
            : _buildImagePlaceholder(),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: AppColors.seaGreen.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.add_photo_alternate_outlined,
            size: 40.sp,
            color: AppColors.seaGreen,
          ),
        ),
        SizedBox(height: 14.h),
        Text(
          'Tap to Upload Crop Image',
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.almostBlack,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Camera or Gallery',
          style: TextStyle(
            fontSize: 12.sp,
            color: AppColors.matGrey500,
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview() {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14.r),
          child: Image.file(
            _pickedImage!,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        // Change image overlay button
        Positioned(
          top: 10.h,
          right: 10.w,
          child: GestureDetector(
            onTap: _showImageSourceSheet,
            child: Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: AppColors.almostBlack.withOpacity(0.65),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.edit_outlined,
                  color: AppColors.matWhite, size: 16.sp),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Detect Button
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildDetectButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14.r),
        gradient: const LinearGradient(
          colors: [AppColors.pineGreen, AppColors.veryDarkGreen],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.pineGreen.withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: _runDetection,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.biotech_outlined,
                    color: AppColors.matWhite, size: 20.sp),
                SizedBox(width: 10.w),
                Text(
                  'Detect Disease',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.matWhite,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Instruction Card
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildInstructionCard(IconData icon, String text) {
    return Container(
      width: 100.w,
      padding: EdgeInsets.symmetric(vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColors.floralWhite,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: AppColors.wheat,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.orange800, size: 24.sp),
          ),
          SizedBox(height: 12.h),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.almostBlack,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Recent Scan Card
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildRecentScanCard({
    required String imagePath,
    required String title,
    required String date,
    required String diseaseText,
    required Color diseaseColor,
    required String suggestionText,
    required IconData suggestionIcon,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: Image.asset(
              imagePath,
              width: 80.w,
              height: 80.w,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 80.w,
                height: 80.w,
                color: AppColors.matGrey100,
                child: Icon(Icons.image_outlined,
                    color: AppColors.matGrey400, size: 30.sp),
              ),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.almostBlack,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: AppColors.slate100,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        date,
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.matGrey600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  diseaseText,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: diseaseColor,
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(suggestionIcon,
                        size: 14.sp, color: AppColors.matGrey600),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        suggestionText,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.matGrey600,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

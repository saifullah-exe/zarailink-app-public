import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/repositories/user_repository.dart';

// ============================================================
// Screen 1.6 — Farm Plot Registration (Optional / Skippable)
// ============================================================

const List<String> _soilTypes = [
  'Loam',
  'Sandy Loam',
  'Clay Loam',
  'Silty Loam',
  'Sandy',
  'Clay',
  'Silt',
  'Silty Clay',
];

class FarmPlotRegistrationScreen extends StatefulWidget {
  const FarmPlotRegistrationScreen({super.key});

  @override
  State<FarmPlotRegistrationScreen> createState() =>
      _FarmPlotRegistrationScreenState();
}

class _FarmPlotRegistrationScreenState
    extends State<FarmPlotRegistrationScreen>
    with SingleTickerProviderStateMixin {
  final _plotNameController = TextEditingController();
  final _areaController = TextEditingController();
  String? _soilType = 'Loam';
  bool _isDetecting = false;
  double? _latitude;
  double? _longitude;
  bool _isLoading = false;

  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  bool get _canRegister =>
      _plotNameController.text.trim().isNotEmpty &&
      _areaController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward();
    _plotNameController.addListener(() => setState(() {}));
    _areaController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _plotNameController.dispose();
    _areaController.dispose();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _detectLocation() async {
    setState(() => _isDetecting = true);
    await Future.delayed(const Duration(seconds: 2)); // TODO: geolocator
    if (mounted) {
      setState(() {
        _isDetecting = false;
        _latitude = 31.5204; // mock — Lahore
        _longitude = 74.3587;
      });
    }
  }

  void _skip() {
    // Skip to onboarding complete / home dashboard
    // TODO: Navigator.pushReplacement to OnboardingCompleteScreen or HomeScreen
    Navigator.pop(context);
  }

  Future<void> _registerPlot() async {
    if (!_canRegister || _isLoading) return;
    
    setState(() => _isLoading = true);
    
    try {
      await UserRepository.instance.createFarmPlot(
        plotName: _plotNameController.text.trim(),
        areaAcres: double.tryParse(_areaController.text.trim()),
        soilType: _soilType,
        gpsLat: _latitude,
        gpsLng: _longitude,
      );
      
      if (!mounted) return;
      _showSuccessAndPop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessAndPop() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Plot "${_plotNameController.text.trim()}" registered!'),
        backgroundColor: ZaraiColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      ),
    );
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: ZaraiColors.pageBg,
      appBar: _buildAppBar(context),
      body: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: Column(
            children: [
              // Scrollable content
              Expanded(
                child: SingleChildScrollView(
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Green info card
                      _InfoCard(),
                      SizedBox(height: 20.h),

                      // Plot Name
                      _FieldLabel('Plot Name'),
                      SizedBox(height: 6.h),
                      TextField(
                        controller: _plotNameController,
                        textCapitalization: TextCapitalization.words,
                        style: GoogleFonts.inter(
                            fontSize: 14.sp, color: ZaraiColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'e.g., Main Wheat Field',
                          hintStyle: GoogleFonts.inter(
                              fontSize: 14.sp, color: ZaraiColors.textHint),
                        ),
                      ),
                      SizedBox(height: 16.h),

                      // Area + Soil Type row
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel('Area (Acres)'),
                                SizedBox(height: 6.h),
                                TextField(
                                  controller: _areaController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  style: GoogleFonts.inter(
                                      fontSize: 14.sp,
                                      color: ZaraiColors.textPrimary),
                                  decoration: InputDecoration(
                                    hintText: '2.5',
                                    hintStyle: GoogleFonts.inter(
                                        fontSize: 14.sp,
                                        color: ZaraiColors.textHint),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel('Soil Type'),
                                SizedBox(height: 6.h),
                                _SoilDropdown(
                                  value: _soilType,
                                  onChanged: (v) =>
                                      setState(() => _soilType = v),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),

                      // GPS Card
                      _GpsCard(
                        isDetecting: _isDetecting,
                        latitude: _latitude,
                        longitude: _longitude,
                        onDetect: _detectLocation,
                      ),
                      SizedBox(height: 16.h),

                      // Warning box
                      _WarningBox(),
                      SizedBox(height: 16.h),
                    ],
                  ),
                ),
              ),

              // Pinned Register Plot button
              Container(
                color: ZaraiColors.cardSurface,
                padding: EdgeInsets.fromLTRB(
                    16.w, 12.h, 16.w, bottomPadding + 12.h),
                child: AnimatedOpacity(
                  opacity: _canRegister ? 1.0 : 0.5,
                  duration: const Duration(milliseconds: 200),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54.h,
                    child: ElevatedButton(
                      onPressed: _canRegister ? _registerPlot : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ZaraiColors.primaryDark,
                        disabledBackgroundColor: ZaraiColors.primaryDark,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                      child: _isLoading
                          ? SizedBox(
                              width: 24.sp,
                              height: 24.sp,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Register Plot',
                                  style: GoogleFonts.inter(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Icon(Icons.check_circle_rounded,
                                    size: 18.sp, color: Colors.white),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: ZaraiColors.pageBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded,
            size: 22.sp, color: ZaraiColors.textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Register Farm Plot',
        style: GoogleFonts.inter(
          fontSize: 17.sp,
          fontWeight: FontWeight.w700,
          color: ZaraiColors.primaryDark,
        ),
      ),
      centerTitle: false,
      // ── Skip button (top-right)
      actions: [
        TextButton(
          onPressed: _skip,
          child: Text(
            'Skip',
            style: GoogleFonts.inter(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: ZaraiColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Green Info Card
// ============================================================

class _InfoCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: ZaraiColors.primaryDark,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Field Entry',
                  style: GoogleFonts.inter(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Accurate plot details help us provide better yield predictions and soil health insights.',
                  style: GoogleFonts.inter(
                    fontSize: 12.sp,
                    color: Colors.white.withValues(alpha: 0.80),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Icon(Icons.grass_rounded,
              size: 36.sp, color: Colors.white.withValues(alpha: 0.25)),
        ],
      ),
    );
  }
}

// ============================================================
// GPS Card
// ============================================================

class _GpsCard extends StatelessWidget {
  final bool isDetecting;
  final double? latitude;
  final double? longitude;
  final VoidCallback onDetect;

  const _GpsCard({
    required this.isDetecting,
    required this.latitude,
    required this.longitude,
    required this.onDetect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ZaraiColors.cardSurface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: ZaraiColors.divider, width: 1),
      ),
      child: Column(
        children: [
          // Header row — GPS label + Detect button
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 10.h),
            child: Row(
              children: [
                Icon(Icons.location_on_rounded,
                    size: 18.sp, color: ZaraiColors.primaryDark),
                SizedBox(width: 6.w),
                Text(
                  'GPS\nCoordinates',
                  style: GoogleFonts.inter(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: ZaraiColors.textPrimary,
                    height: 1.3,
                  ),
                ),
                const Spacer(),
                // Amber detect pill
                GestureDetector(
                  onTap: isDetecting ? null : onDetect,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(30.r),
                    ),
                    child: isDetecting
                        ? SizedBox(
                            width: 16.w,
                            height: 16.w,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: ZaraiColors.warningText,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.my_location_rounded,
                                  size: 14.sp,
                                  color: ZaraiColors.warningText),
                              SizedBox(width: 6.w),
                              Text(
                                'Detect My\nLocation',
                                style: GoogleFonts.inter(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                  color: ZaraiColors.warningText,
                                  height: 1.3,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),

          // Map placeholder
          Container(
            height: 140.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF6B8F6B),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://maps.googleapis.com/maps/api/staticmap?center=31.5204,74.3587&zoom=14&size=600x300&maptype=satellite',
                ),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              color: const Color(0xFF4A7C59).withValues(alpha: 0.55),
              child: Center(
                child: Container(
                  width: 32.w,
                  height: 32.w,
                  decoration: BoxDecoration(
                    color: ZaraiColors.primaryDark,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: Colors.white, width: 2.5),
                  ),
                  child: Icon(Icons.circle,
                      size: 8.sp, color: Colors.white),
                ),
              ),
            ),
          ),

          // Lat / Lng display
          Padding(
            padding:
                EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
            child: Row(
              children: [
                Expanded(
                    child: _CoordBox(
                        label: 'LATITUDE',
                        value: latitude?.toStringAsFixed(4))),
                SizedBox(width: 12.w),
                Expanded(
                    child: _CoordBox(
                        label: 'LONGITUDE',
                        value: longitude?.toStringAsFixed(4))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoordBox extends StatelessWidget {
  final String label;
  final String? value;
  const _CoordBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10.sp,
            fontWeight: FontWeight.w600,
            color: ZaraiColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
        SizedBox(height: 4.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: ZaraiColors.subtleSurface,
            borderRadius: BorderRadius.circular(6.r),
          ),
          child: Text(
            value ?? 'Detecting...',
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              color: value != null
                  ? ZaraiColors.textPrimary
                  : ZaraiColors.textHint,
              fontStyle:
                  value == null ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Warning Info Box
// ============================================================

class _WarningBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: ZaraiColors.warningBg,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
            color: ZaraiColors.warningText.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_rounded,
              size: 18.sp, color: ZaraiColors.warningText),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'You can register up to 10 plots per account. You currently have 3 plots registered.',
              style: GoogleFonts.inter(
                fontSize: 13.sp,
                color: ZaraiColors.warningText,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Soil Type Dropdown
// ============================================================

class _SoilDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  const _SoilDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48.h,
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: ZaraiColors.cardSurface,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: ZaraiColors.divider, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              size: 20.sp, color: ZaraiColors.textSecondary),
          style: GoogleFonts.inter(
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              color: ZaraiColors.textPrimary),
          dropdownColor: ZaraiColors.cardSurface,
          borderRadius: BorderRadius.circular(10.r),
          onChanged: onChanged,
          items: _soilTypes
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
        ),
      ),
    );
  }
}

// ============================================================
// Field Label helper
// ============================================================

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        color: ZaraiColors.textPrimary,
      ),
    );
  }
}

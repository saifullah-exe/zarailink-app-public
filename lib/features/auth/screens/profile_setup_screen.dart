import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/providers/profile_provider.dart';
import 'package:zarailink_app/features/auth/screens/farm_plot_registration_screen.dart';
import 'package:zarailink_app/features/auth/widgets/step_progress_pills.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';

// ============================================================
// Screen 1.4 — Basic Profile Setup
// ============================================================

const Map<String, Map<String, List<String>>> _pkData = {
  'Punjab': {
    'Lahore':     ['Lahore City', 'Shalimar', 'Raiwind'],
    'Faisalabad': ['Faisalabad City', 'Chak Jhumra', 'Samundri'],
    'Rawalpindi': ['Rawalpindi City', 'Taxila', 'Gujar Khan'],
    'Multan':     ['Multan City', 'Shujabad', 'Jalalpur Pirwala'],
    'Gujranwala': ['Gujranwala City', 'Wazirabad', 'Kamoke'],
  },
  'Sindh': {
    'Karachi':    ['Karachi East', 'Karachi West', 'Karachi Central'],
    'Hyderabad':  ['Hyderabad City', 'Latifabad', 'Qasimabad'],
    'Sukkur':     ['Sukkur City', 'Rohri', 'Pano Aqil'],
  },
  'KPK': {
    'Peshawar': ['Peshawar City', 'Chamkani', 'Mattani'],
    'Mardan':   ['Mardan City', 'Katlang', 'Rustam'],
    'Swat':     ['Mingora', 'Matta', 'Khwazakhela'],
  },
  'Balochistan': {
    'Quetta': ['Quetta City', 'Mastung', 'Kuchlak'],
    'Gwadar': ['Gwadar City', 'Ormara', 'Pasni'],
  },
  'Islamabad': {
    'Islamabad': ['Urban', 'Rural'],
  },
  'AJK': {
    'Muzaffarabad': ['Muzaffarabad City', 'Hattian Bala', 'Neelum'],
    'Mirpur':       ['Mirpur City', 'Dadyal', 'Bhimber'],
  },
  'Gilgit-Baltistan': {
    'Gilgit': ['Gilgit City', 'Nomal', 'Danyore'],
    'Skardu': ['Skardu City', 'Shigar', 'Rondu'],
  },
};

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  XFile? _photo;
  bool _isDetecting = false;

  String? _province;
  String? _district;
  String? _tehsil;

  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  bool get _canProceed => _nameController.text.trim().isNotEmpty;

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
    _slide = Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward();
    _nameController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) setState(() => _photo = img);
  }

  Future<void> _detectLocation() async {
    setState(() => _isDetecting = true);
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied.');
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude, position.longitude);

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        String detectedProvince = place.administrativeArea ?? '';
        String detectedDistrict = place.subAdministrativeArea ?? '';
        String detectedTehsil = place.locality ?? '';
        
        String? matchedProvince;
        for (var p in _pkData.keys) {
          if (detectedProvince.toLowerCase().contains(p.toLowerCase()) || 
              p.toLowerCase().contains(detectedProvince.toLowerCase())) {
            matchedProvince = p;
            break;
          }
        }
        
        String? matchedDistrict;
        if (matchedProvince != null) {
          for (var d in _pkData[matchedProvince]!.keys) {
            if (detectedDistrict.toLowerCase().contains(d.toLowerCase()) || 
                d.toLowerCase().contains(detectedDistrict.toLowerCase()) ||
                detectedTehsil.toLowerCase().contains(d.toLowerCase()) || 
                d.toLowerCase().contains(detectedTehsil.toLowerCase())) {
              matchedDistrict = d;
              break;
            }
          }
        }
        
        String? matchedTehsil;
        if (matchedProvince != null && matchedDistrict != null) {
          for (var t in _pkData[matchedProvince]![matchedDistrict]!) {
            if (detectedTehsil.toLowerCase().contains(t.toLowerCase()) || 
                t.toLowerCase().contains(detectedTehsil.toLowerCase()) ||
                place.subLocality?.toLowerCase().contains(t.toLowerCase()) == true ||
                detectedDistrict.toLowerCase().contains(t.toLowerCase()) || 
                t.toLowerCase().contains(detectedDistrict.toLowerCase())) {
              matchedTehsil = t;
              break;
            }
          }
        }

        if (matchedProvince != null) {
          setState(() {
            _province = matchedProvince;
            _district = matchedDistrict;
            _tehsil = matchedTehsil;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.tr('location_ok')),
                backgroundColor: Colors.green.shade600,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          throw Exception('Could not match detected location with our records. Please select manually.');
        }
      } else {
        throw Exception('No address found for this location.');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red.shade800,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDetecting = false);
      }
    }
  }

  Future<void> _onNext() async {
    if (!_canProceed) return;
    await ref.read(profileProvider.notifier).updateProfile(
          fullName: _nameController.text.trim(),
          province: _province,
          district: _district,
          tehsil:   _tehsil,
        );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final profileState = ref.watch(profileProvider);

    // ── Navigate after profile saved ─ role-aware
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (!next.isSuccess) return;
      ref.read(profileProvider.notifier).resetSuccess();
      final role = ref.read(authProvider).selectedRole;
      if (role == 'farmer') {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FarmPlotRegistrationScreen()),
        );
      } else {
        // Buyer: onboarding complete — pop all screens back to root
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => MainPageBuyer()),
              (route) => false,
        );
      }
    });

    // ── Show error SnackBar
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.error == null || next.error == prev?.error) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next.error!),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      ref.read(profileProvider.notifier).clearError();
    });

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Column(
              children: [
                _TopBar(
          onBack: () => Navigator.pop(context),
          totalSteps: ref.read(authProvider).selectedRole == 'farmer' ? 4 : 3,
        ),

                Expanded(
                  child: SingleChildScrollView(
                    padding:
                        EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text(context.tr('setup_profile'),
                              style: GoogleFonts.inter(
                                  fontSize: 24.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  height: 1.2)),
                        ),
                        SizedBox(height: 10.h),
                        Center(
                          child: Text(
                            context.tr('tell_us'),
                            style: GoogleFonts.inter(
                                fontSize: 14.sp,
                                color: AppColors.textSecondary,
                                height: 1.5),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        SizedBox(height: 28.h),

                        // Photo picker
                        Center(
                          child: _PhotoPicker(
                              photo: _photo, onTap: _pickPhoto),
                        ),

                        SizedBox(height: 28.h),

                        // Full Name
                        Text(context.tr('full_name'),
                            style: GoogleFonts.inter(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary)),
                        SizedBox(height: 8.h),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          style: GoogleFonts.inter(
                              fontSize: 15.sp, color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: context.tr('name_hint'),
                            hintStyle: GoogleFonts.inter(
                                fontSize: 15.sp, color: AppColors.textHint),
                          ),
                        ),

                        SizedBox(height: 28.h),

                        // Location heading
                        Text(context.tr('your_location'),
                            style: GoogleFonts.inter(
                                fontSize: 20.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        SizedBox(height: 14.h),

                        // Detect location
                        SizedBox(
                          width: double.infinity,
                          height: 52.h,
                          child: ElevatedButton(
                            onPressed:
                                _isDetecting ? null : _detectLocation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.deepGreen,
                              disabledBackgroundColor:
                                  AppColors.primaryDark.withValues(alpha: 0.7),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.r)),
                            ),
                            child: _isDetecting
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: 18.w, height: 18.w,
                                        child: const CircularProgressIndicator(
                                            color: Colors.white, strokeWidth: 2),
                                      ),
                                      SizedBox(width: 10.w),
                                      Text(context.tr('detecting'),
                                          style: GoogleFonts.inter(
                                              fontSize: 15.sp,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white)),
                                    ],
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.my_location_rounded,
                                          size: 18.sp, color: Colors.white),
                                      SizedBox(width: 8.w),
                                      Text(context.tr('detect_location'),
                                          style: GoogleFonts.inter(
                                              fontSize: 15.sp,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white)),
                                    ],
                                  ),
                          ),
                        ),

                        SizedBox(height: 18.h),
                        _OrDivider(),
                        SizedBox(height: 18.h),

                        // Province
                        _LocationDropdown(
                          hint: context.tr('select_province'),
                          value: _province,
                          items: _pkData.keys.toList(),
                          onChanged: (v) => setState(() {
                            _province = v;
                            _district = null;
                            _tehsil = null;
                          }),
                        ),

                        SizedBox(height: 10.h),

                        // District
                        _LocationDropdown(
                          hint: context.tr('select_district'),
                          value: _district,
                          items: _province != null
                              ? _pkData[_province]!.keys.toList()
                              : [],
                          onChanged: _province == null
                              ? null
                              : (v) => setState(() {
                                    _district = v;
                                    _tehsil = null;
                                  }),
                        ),

                        SizedBox(height: 10.h),

                        // Tehsil
                        _LocationDropdown(
                          hint: context.tr('select_tehsil'),
                          value: _tehsil,
                          items: (_province != null && _district != null)
                              ? _pkData[_province]![_district]!
                              : [],
                          onChanged: (_province == null || _district == null)
                              ? null
                              : (v) => setState(() => _tehsil = v),
                        ),

                        SizedBox(height: 32.h),
                      ],
                    ),
                  ),
                ),

                // Pinned Next button
                Container(
                  color: AppColors.backgroundColor,
                  padding: EdgeInsets.fromLTRB(
                      24.w, 12.h, 24.w, bottomPadding + 16.h),
                  child: AnimatedOpacity(
                    opacity: _canProceed ? 1.0 : 0.5,
                    duration: const Duration(milliseconds: 200),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54.h,
                      child: ElevatedButton(
                        onPressed: (_canProceed && !profileState.isLoading)
                            ? _onNext
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.deepGreen,
                          disabledBackgroundColor: AppColors.deepGreen,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.r)),
                        ),
                        child: profileState.isLoading
                            ? SizedBox(
                                width: 24.sp,
                                height: 24.sp,
                                child: const CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.5),
                              )
                            : Text(context.tr('next'),
                                style: GoogleFonts.inter(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Top Bar
class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  final int totalSteps;
  const _TopBar({required this.onBack, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 16.w, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_rounded,
                size: 22.sp, color: AppColors.textPrimary),
          ),
          const Spacer(),
          StepProgressPills(currentStep: 2, totalSteps: totalSteps),
          const Spacer(),
          SizedBox(width: 40.w),
        ],
      ),
    );
  }
}

// ── Photo Picker
class _PhotoPicker extends StatelessWidget {
  final XFile? photo;
  final VoidCallback onTap;
  const _PhotoPicker({required this.photo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            width: 90.w,
            height: 90.w,
            child: Stack(
              children: [
                CustomPaint(
                  size: Size(90.w, 90.w),
                  painter: _DashedCirclePainter(),
                  child: Container(
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.transparent),
                    child: photo == null
                        ? Icon(Icons.camera_alt_rounded,
                            size: 32.sp, color: AppColors.textHint)
                        : ClipOval(
                            child: Image.network(photo!.path,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                    Icons.person_rounded,
                                    size: 40.sp,
                                    color: AppColors.textHint)),
                          ),
                  ),
                ),
                Positioned(
                  bottom: 2.h,
                  right: 2.w,
                  child: Container(
                    width: 24.w,
                    height: 24.w,
                    decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.backgroundColor, width: 2)),
                    child: Icon(Icons.add, size: 14.sp, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 8.h),
          Text(context.tr('upload_photo'),
              style: GoogleFonts.inter(
                  fontSize: 13.sp, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 1;
    const dashCount = 28;
    const gapFraction = 0.45;
    for (int i = 0; i < dashCount; i++) {
      final startAngle = (2 * math.pi / dashCount) * i;
      final sweepAngle = (2 * math.pi / dashCount) * (1 - gapFraction);
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius),
          startAngle, sweepAngle, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── OR Divider
class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: AppColors.dividerColor, thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          child: Text(context.tr('or_manual'),
              style: GoogleFonts.inter(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5)),
        ),
        Expanded(child: Divider(color: AppColors.dividerColor, thickness: 1)),
      ],
    );
  }
}

// ── Location Dropdown
class _LocationDropdown extends StatelessWidget {
  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?>? onChanged;

  const _LocationDropdown({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onChanged == null || items.isEmpty;
    return Container(
      height: 52.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: isDisabled ? AppColors.slate50 : AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.dividerColor, width: 1),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(hint,
              style: GoogleFonts.inter(
                  fontSize: 14.sp,
                  color: isDisabled
                      ? AppColors.textHint
                      : AppColors.textSecondary)),
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              size: 22.sp,
              color: isDisabled
                  ? AppColors.textHint
                  : AppColors.textSecondary),
          style: GoogleFonts.inter(
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary),
          dropdownColor: AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(10.r),
          onChanged: isDisabled ? null : onChanged,
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
        ),
      ),
    );
  }
}

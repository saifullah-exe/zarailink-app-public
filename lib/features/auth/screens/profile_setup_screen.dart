import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/constants/pk_locations.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/providers/profile_form_provider.dart';
import 'package:zarailink_app/features/auth/providers/profile_provider.dart';
import 'package:zarailink_app/features/auth/screens/farm_plot_registration_screen.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.4 — Name, optional photo and location. Form state lives in
/// [profileFormProvider]; saving in [profileProvider].
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    final form = ref.read(profileFormProvider);
    await ref.read(profileProvider.notifier).updateProfile(
          fullName: _name.text.trim(),
          province: form.province,
          district: form.district,
          tehsil: form.tehsil,
        );
  }

  Future<void> _detect() async {
    final result = await ref.read(profileFormProvider.notifier).detect();
    if (!mounted) return;
    final (key, tone) = switch (result) {
      LocationResult.ok => ('location_ok', ZTone.good),
      LocationResult.serviceOff => ('loc_service_off', ZTone.bad),
      LocationResult.denied => ('loc_denied', ZTone.bad),
      LocationResult.deniedForever => ('loc_denied_forever', ZTone.bad),
      LocationResult.noAddress || LocationResult.noMatch => ('loc_no_match', ZTone.bad),
      LocationResult.failed => ('loc_failed', ZTone.bad),
    };
    showZSnack(context, context.tr(key), tone: tone);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        showZSnack(context, next.error!, tone: ZTone.bad);
        ref.read(profileProvider.notifier).clearError();
      }
      if (!next.isSuccess) return;
      ref.read(profileProvider.notifier).resetSuccess();
      if (ref.read(authProvider).selectedRole == 'farmer') {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FarmPlotRegistrationScreen()));
      } else {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainPageBuyer()), (_) => false);
      }
    });
    final saving = ref.watch(profileProvider.select((s) => s.isLoading));
    final form = ref.watch(profileFormProvider);
    final formCtl = ref.read(profileFormProvider.notifier);
    final totalSteps = ref.watch(authProvider.select((s) => s.selectedRole)) == 'farmer' ? 4 : 3;

    return ZScaffold(
      title: '',
      body: ZScrollBody(
        children: [
          AuthHeader(
            title: context.tr('setup_profile'),
            subtitle: context.tr('tell_us').replaceAll('\n', ' '),
            step: 2,
            totalSteps: totalSteps,
          ),
          _PhotoPicker(path: form.photoPath, onTap: formCtl.pickPhoto),
          Gap(20.h),
          ZField(
            label: context.tr('full_name'),
            controller: _name,
            hint: context.tr('name_hint'),
            icon: ZIcons.user,
            textInputAction: TextInputAction.done,
          ),
          Gap(24.h),
          Text(context.tr('your_location'), style: ZType.h3),
          Gap(8.h),
          ZButton.tonal(
            label: context.tr(form.detecting ? 'detecting' : 'detect_location'),
            icon: ZIcons.location,
            loading: form.detecting,
            onPressed: _detect,
          ),
          Gap(16.h),
          ZDropdown<String>(
            label: context.tr('province'),
            hint: context.tr('select_province'),
            value: form.province,
            items: pkLocations.keys.toList(),
            itemLabel: context.trValue,
            onChanged: formCtl.setProvince,
          ),
          Gap(14.h),
          // Side by side when there is room, stacked on narrow phones.
          LayoutBuilder(
            builder: (context, box) {
              final district = ZDropdown<String>(
                key: ValueKey('d-${form.province}'),
                label: context.tr('district'),
                hint: context.tr('select_district'),
                value: form.district,
                items: form.districts,
                itemLabel: context.trValue,
                onChanged: form.districts.isEmpty ? null : formCtl.setDistrict,
              );
              final tehsil = ZDropdown<String>(
                key: ValueKey('t-${form.province}-${form.district}'),
                label: context.tr('tehsil'),
                hint: context.tr('select_tehsil'),
                value: form.tehsil,
                items: form.tehsils,
                itemLabel: context.trValue,
                onChanged: form.tehsils.isEmpty ? null : formCtl.setTehsil,
              );
              if (box.maxWidth < 420) {
                return Column(children: [district, Gap(14.h), tehsil]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: district), Gap(12.w), Expanded(child: tehsil)],
              );
            },
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ValueListenableBuilder(
            valueListenable: _name,
            builder: (context, value, _) => ZButton(
              label: context.tr('next'),
              loading: saving,
              onPressed: value.text.trim().isEmpty ? null : _save,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  final String? path;
  final VoidCallback onTap;
  const _PhotoPicker({required this.path, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final size = 84.w;
    return Row(
      children: [
        Semantics(
          button: true,
          label: context.tr('upload_photo'),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ZaraiColors.neharSoft,
                border: Border.all(color: ZaraiColors.surface, width: 3),
                image: path == null ? null : DecorationImage(image: FileImage(File(path!)), fit: BoxFit.cover),
              ),
              child: path == null ? Icon(ZIcons.camera, size: 28.sp, color: ZaraiColors.nehar) : null,
            ),
          ),
        ),
        Gap(16.w),
        Expanded(
          child: TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(alignment: AlignmentDirectional.centerStart),
            child: Text(context.tr('upload_photo')),
          ),
        ),
      ],
    );
  }
}

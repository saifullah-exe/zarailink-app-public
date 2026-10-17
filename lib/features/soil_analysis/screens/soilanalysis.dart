import 'package:flutter/material.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Soil tab. The analysis feature is not built yet; this says so plainly.
class SoilAnalysis extends StatelessWidget {
  const SoilAnalysis({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZaraiColors.chuna,
      child: ZPage(
        child: Center(
          child: SingleChildScrollView(
            child: ZEmptyState(
              icon: ZIcons.soil,
              title: context.tr('soil_soon_title'),
              message: context.tr('soil_soon_body'),
            ),
          ),
        ),
      ),
    );
  }
}

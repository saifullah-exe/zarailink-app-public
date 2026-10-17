import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/photo_guide_screen.dart';

const _hideKey = 'ds_photo_guide_hidden';

/// true once the farmer ticks "do not show these steps every time".
class PhotoGuideHidden extends Notifier<bool> {
  late Future<void> ready;
  bool _changed = false;

  @override
  bool build() {
    ready = _load();
    return false;
  }

  Future<void> _load() async {
    try {
      final hidden = (await SharedPreferences.getInstance()).getBool(_hideKey) ?? false;
      if (!_changed) state = hidden;
    } catch (_) {
      // storage unavailable: keep showing the guide
    }
  }

  void set(bool hidden) {
    _changed = true;
    state = hidden;
    SharedPreferences.getInstance().then((p) => p.setBool(_hideKey, hidden)).ignore();
  }
}

final photoGuideHiddenProvider = NotifierProvider<PhotoGuideHidden, bool>(PhotoGuideHidden.new);

Future<void> openPhotoGuide(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const PhotoGuideScreen()));

/// Shows the photo guide when the disease check is opened, unless the farmer turned it off.
Future<void> maybeOpenPhotoGuide(BuildContext context, WidgetRef ref) async {
  await ref.read(photoGuideHiddenProvider.notifier).ready;
  if (ref.read(photoGuideHiddenProvider) || !context.mounted) return;
  await openPhotoGuide(context);
}

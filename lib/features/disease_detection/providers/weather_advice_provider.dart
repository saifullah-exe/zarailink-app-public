import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import '../context/disease_context_service.dart';

/// Which scan result the advice is for. Same crop + the same prediction
/// object = same advice.
class AdviceKey {
  final String crop; // rules key: wheat, tomato, ..., chilli
  final DiseasePrediction prediction;
  const AdviceKey(this.crop, this.prediction);

  @override
  bool operator ==(Object other) => other is AdviceKey && other.crop == crop && identical(other.prediction, prediction);

  @override
  int get hashCode => Object.hash(crop, identityHashCode(prediction));
}

class AdviceState {
  final DiseaseContext ctx;

  /// True while the backend rewords the template text. The card keeps its
  /// loading line until then, so the text does not jump.
  final bool llmPending;
  const AdviceState(this.ctx, {this.llmPending = false});
}

class WeatherAdviceNotifier extends AutoDisposeFamilyAsyncNotifier<AdviceState, AdviceKey> {
  bool _alive = true;

  @override
  Future<AdviceState> build(AdviceKey key) {
    _alive = true;
    ref.onDispose(() => _alive = false);
    return _load(askPermission: false);
  }

  Future<AdviceState> _load({required bool askPermission}) async {
    DiseaseContext ctx;
    try {
      ctx = await DiseaseContextService.instance.build(
        crop: arg.crop,
        prediction: arg.prediction,
        askPermission: askPermission,
      );
    } catch (_) {
      ctx = DiseaseContext(state: ContextState.noData, crop: arg.crop, prediction: arg.prediction);
    }
    if (ctx.state == ContextState.ready) unawaited(_reword(ctx));
    return AdviceState(ctx, llmPending: ctx.state == ContextState.ready);
  }

  Future<void> _reword(DiseaseContext ctx) async {
    final better = await DiseaseContextService.instance.improveWithLlm(ctx);
    if (_alive) state = AsyncData(AdviceState(better));
  }

  /// "Allow location" / "Try again".
  Future<void> retry({bool askPermission = false}) async {
    state = const AsyncLoading();
    final next = await _load(askPermission: askPermission);
    if (_alive) state = AsyncData(next);
  }
}

final weatherAdviceProvider =
    AsyncNotifierProvider.autoDispose.family<WeatherAdviceNotifier, AdviceState, AdviceKey>(WeatherAdviceNotifier.new);

/// Language of the advice card, separate from the app language and
/// remembered ('ur' first, by project rule).
class AdviceLang extends Notifier<String> {
  static const _key = 'disease_ctx_lang';

  @override
  String build() {
    SharedPreferences.getInstance().then((p) {
      final saved = p.getString(_key);
      if (saved != null) state = saved;
    }).catchError((_) {});
    return 'ur';
  }

  void set(String lang) {
    state = lang;
    SharedPreferences.getInstance().then((p) => p.setString(_key, lang)).catchError((_) => false);
  }
}

final adviceLangProvider = NotifierProvider<AdviceLang, String>(AdviceLang.new);

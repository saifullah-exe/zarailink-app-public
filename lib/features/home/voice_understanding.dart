import '../../core/voice/intent_router.dart';
import '../../core/voice/mandate_parser.dart';
import '../zarai_bot/faq.dart';

class CommandUnderstanding {
  /// Screen to open, or null when the sentence names no screen.
  final VoiceIntent? intent;

  /// False when the screen was only matched fuzzily: the app asks "did you mean…?".
  final bool exact;

  /// Crop whose rate to speak ('wheat'), for "گندم کا ریٹ".
  final String? rateCrop;

  /// Crop named with planting / add-crop ("گندم کی بوائی" -> 'wheat').
  final String? crop;

  /// FAQ answer when no screen matched (opens Zarai Madad).
  final FaqEntry? faq;

  const CommandUnderstanding({this.intent, this.exact = false, this.rateCrop, this.crop, this.faq});

  /// One word for logs and tests: a screen name, 'faq' or 'none'.
  String get action => intent?.name ?? (faq != null ? 'faq' : 'none');
}

CommandUnderstanding understandCommand(String transcript, {Set<VoiceIntent>? allowed}) {
  final match = matchIntentDetailed(transcript, allowed: allowed);
  if (match == null) return CommandUnderstanding(faq: matchFaq(transcript));
  if (match.intent == VoiceIntent.insights) {
    final d = parseMandate(transcript);
    // "پچاس من گندم، قیمت تین ہزار": a quantity with a price is someone selling, not asking rates
    if (d.quantityKg != null) {
      return const CommandUnderstanding(intent: VoiceIntent.marketplace, exact: true);
    }
    return CommandUnderstanding(intent: match.intent, exact: match.exact, rateCrop: d.crop);
  }
  if (match.intent == VoiceIntent.planting || match.intent == VoiceIntent.addCrop) {
    return CommandUnderstanding(intent: match.intent, exact: match.exact, crop: parseMandate(transcript).crop);
  }
  return CommandUnderstanding(intent: match.intent, exact: match.exact);
}

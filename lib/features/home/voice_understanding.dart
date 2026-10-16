import '../../core/voice/intent_router.dart';
import '../../core/voice/mandate_parser.dart';
import '../zarai_bot/faq.dart';

/// What the main (floating) mic does with a transcript. Pure Dart: used by
/// MainPage and compiled to JavaScript for the Voice Lab test page, so both
/// always behave the same.
class CommandUnderstanding {
  /// Screen to open, or null when the sentence names no screen.
  final VoiceIntent? intent;

  /// False when the screen was only matched fuzzily: the app asks "did you mean…?".
  final bool exact;

  /// Crop whose rate to speak ('wheat'), for "گندم کا ریٹ".
  final String? rateCrop;

  /// FAQ answer when no screen matched (opens Zarai Madad).
  final FaqEntry? faq;

  const CommandUnderstanding({this.intent, this.exact = false, this.rateCrop, this.faq});

  /// One word for logs and tests: a screen name, 'faq' or 'none'.
  String get action => intent?.name ?? (faq != null ? 'faq' : 'none');
}

CommandUnderstanding understandCommand(String transcript) {
  final match = matchIntentDetailed(transcript);
  if (match == null) return CommandUnderstanding(faq: matchFaq(transcript));
  if (match.intent == VoiceIntent.insights) {
    final d = parseMandate(transcript);
    // "پچاس من گندم، قیمت تین ہزار": a quantity with a price is someone selling, not asking rates
    if (d.quantityKg != null) {
      return const CommandUnderstanding(intent: VoiceIntent.marketplace, exact: true);
    }
    return CommandUnderstanding(intent: match.intent, exact: match.exact, rateCrop: d.crop);
  }
  return CommandUnderstanding(intent: match.intent, exact: match.exact);
}

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/home/voice_understanding.dart';

/// Real transcripts from a phone in English mode (Whisper small, lang=en,
/// October 2026), with what the app should do with each.
void main() {
  const heard = {
    'How is the weather today?': 'faq:weather',
    'We need to check the health of the potatoes.': 'disease',
    'Fasal ki bimari dekhni hai.': 'disease',
    'I have to test the soil.': 'soil',
    'What is the rate of gandham today?': 'insights',
    'I want to sell a gun.': 'marketplace', // "sell gandum" misheard
    'I have to sell potatoes': 'marketplace',
    'I really want to sell Gandam.': 'marketplace',
    'How will be the next week\'s weather?': 'faq:weather',
    'When is the best time to sow the wheat?': 'faq:wheat_sowing',
    'Take me to the market.': 'marketplace',
    // too garbled or not a command: the app asks the farmer to say it again
    'Today is the day of Gandam The Raid': 'none',
    'Today, next week, I\'m going to... One minute.': 'none',
    'My potato fuzz has been chopped into pieces.': 'none',
  };

  test('English-mode phone transcripts open the right screen', () {
    heard.forEach((text, expected) {
      final c = understandCommand(text);
      final got = c.faq != null ? 'faq:${c.faq!.id}' : c.action;
      expect(got, expected, reason: text);
      if (c.intent != null) expect(c.exact, isTrue, reason: '$text should not need "did you mean?"');
    });
  });

  test('a Roman crop name reaches the rates screen', () {
    expect(understandCommand('What is the rate of gandham today?').rateCrop, 'wheat');
  });

  test('everyday English words are not fuzzy-matched to screens', () {
    for (final text in ['I have some wheat', 'tell me', 'what is the date', 'the best time']) {
      expect(understandCommand(text).intent, isNull, reason: text);
    }
  });
}

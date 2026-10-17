import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../faq.dart';

/// A question handed over from the global mic (MainPage) to the assistant tab.
final pendingQuestionProvider = StateProvider<String?>((_) => null);

/// The last question and its matched answer (null entry = no match).
class HelpExchange {
  final String question;
  final FaqEntry? answer;
  const HelpExchange(this.question, this.answer);
}

class ZaraiHelpNotifier extends Notifier<HelpExchange?> {
  @override
  HelpExchange? build() => null;

  /// Matches [question] against the offline FAQ; returns the exchange, or
  /// null when the question is blank.
  HelpExchange? ask(String question) {
    final q = question.trim();
    if (q.isEmpty) return null;
    return state = HelpExchange(q, matchFaq(q));
  }
}

final zaraiHelpProvider = NotifierProvider<ZaraiHelpNotifier, HelpExchange?>(ZaraiHelpNotifier.new);

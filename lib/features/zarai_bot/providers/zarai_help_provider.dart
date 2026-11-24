import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A question handed over from the global mic (MainPage) to ZaraiDost.
final pendingQuestionProvider = StateProvider<String?>((_) => null);

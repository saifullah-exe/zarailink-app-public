import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../l10n/app_strings.dart';
import '../services/api_service.dart';

/// A failure put into words for the farmer or buyer, in the app's language.
class AppError {
  final String title;
  final String message;

  /// What the server said (it answers in English only), shown small under
  /// the message when it adds something. Null when the message covers it.
  final String? detail;

  /// Trying the same thing again may work (network, server busy).
  final bool canRetry;

  const AppError({required this.title, required this.message, this.detail, this.canRetry = false});
}

/// Turns any error the app meets (no internet, a timeout, an HTTP status
/// from the API, the backend's known messages) into an [AppError] in the
/// current language. Uses the global [tr], so it also works in providers.
AppError describeError(Object error) {
  if (error is AppError) return error;

  // ── Network ──
  if (error is TimeoutException) {
    return AppError(title: tr('err_t_slow'), message: tr('err_timeout'), canRetry: true);
  }
  if (error is SocketException || error is http.ClientException || error is HandshakeException) {
    return AppError(title: tr('err_t_offline'), message: tr('err_offline'), canRetry: true);
  }

  // ── API ──
  if (error is ApiException) return _fromApi(error.statusCode, error.message);

  // Plain Exception("…") from older code: may still carry a status code.
  final text = error.toString().replaceFirst('Exception: ', '');
  final coded = RegExp(r'ApiException\((\d+)\): (.*)', dotAll: true).firstMatch(text);
  if (coded != null) return _fromApi(int.parse(coded.group(1)!), coded.group(2)!);
  if (text.contains('SocketException') || text.contains('Failed host lookup') || text.contains('Connection refused')) {
    return AppError(title: tr('err_t_offline'), message: tr('err_offline'), canRetry: true);
  }
  if (text.contains('Not authenticated')) return AppError(title: tr('err_t_session'), message: tr('err_session'));
  final known = _fromText(text);
  if (known != null) return known;

  // Parsing and programming errors: nothing the user can fix; say so plainly.
  return AppError(title: tr('err_t_generic'), message: tr('err_unexpected'), detail: _clip(text), canRetry: true);
}

/// Just the sentence, for snack bars and inline error states.
String errorMessage(Object error) => describeError(error).message;

AppError _fromApi(int code, String serverText) {
  final known = _fromText(serverText);
  if (known != null) return known;
  final detail = _clip(serverText);
  return switch (code) {
    400 => AppError(title: tr('err_t_cannot'), message: tr('err_bad_request'), detail: detail),
    401 => AppError(title: tr('err_t_session'), message: tr('err_session')),
    403 => AppError(title: tr('err_t_not_allowed'), message: tr('err_forbidden'), detail: detail),
    404 => AppError(title: tr('err_t_not_found'), message: tr('err_not_found'), detail: detail),
    409 => AppError(title: tr('err_t_changed'), message: tr('err_conflict'), detail: detail),
    413 => AppError(title: tr('err_t_cannot'), message: tr('err_too_large')),
    422 => AppError(title: tr('err_t_check'), message: tr('err_invalid'), detail: detail),
    429 => AppError(title: tr('err_t_wait'), message: tr('err_rate_limited'), canRetry: true),
    502 || 503 || 504 => AppError(title: tr('err_t_server'), message: tr('err_service_down'), canRetry: true),
    >= 500 => AppError(title: tr('err_t_server'), message: tr('err_server'), detail: detail, canRetry: true),
    _ => AppError(title: tr('err_t_generic'), message: tr('err_unexpected'), detail: detail, canRetry: true),
  };
}

/// The backend's own messages (docs/backend/01-api-reference-full.md) that have a better
/// answer than their status code alone.
AppError? _fromText(String serverText) {
  final s = serverText.toLowerCase();
  AppError e(String t, String m) => AppError(title: tr(t), message: tr(m));
  if (s.contains('only the farmer')) return e('err_t_not_allowed', 'err_only_farmer');
  if (s.contains("farmers can't buy") || s.contains('farmer-only') || s.contains('own listing')) {
    return e('err_t_not_allowed', 'err_cannot_buy_own');
  }
  if (s.contains('no accepted offer')) return e('err_t_cannot', 'err_no_accepted_offer');
  // ZaraiAgent listings (409 on accept): checked before the "quantity" rule.
  if (s.contains('another buyer')) return e('err_t_changed', 'err_agent_sold');
  if (s.contains('no longer for sale')) return e('err_t_changed', 'err_agent_closed');
  // One sown crop per plot (POST /crops, DELETE plot) and soil needs GPS.
  if (s.contains('plot_has_active_crop') || s.contains('plothasactivecrop')) return e('err_t_cannot', 'err_plot_busy');
  if (s.contains('plot_has_no_location')) return e('err_t_check', 'err_plot_no_location');
  if (s.contains('second contact') || s.contains('secondary_contact')) return e('err_t_check', 'err_second_contact');
  if (s.contains('deal already') || s.contains('already confirmed')) return e('err_t_changed', 'err_deal_exists');
  if (s.contains('no longer available') || s.contains('quantity')) return e('err_t_changed', 'err_quantity');
  if (s.contains('no longer pending') || s.contains('not pending')) return e('err_t_changed', 'err_offer_gone');
  if (s.contains('your own offer')) return e('err_t_not_allowed', 'err_own_offer');
  if (s.contains('thread closed') || s.contains('already closed') || s.contains('is closed')) {
    return e('err_t_changed', 'err_thread_closed');
  }
  if (s.contains('invalid transition') || s.contains('invalid status')) return e('err_t_changed', 'err_deal_state');
  if (s.contains('not active') || s.contains('listing not')) return e('err_t_changed', 'err_listing_inactive');
  if (s.contains('minimum order') || s.contains('min order')) return e('err_t_check', 'err_min_order');
  if (s.contains('already rated') || s.contains('already reviewed')) return e('err_t_changed', 'err_already_rated');
  if (s.contains('paused')) return e('err_t_not_allowed', 'err_uploads_paused');
  if (s.contains('already submitted')) return e('err_t_changed', 'err_already_submitted');
  if (s.contains('otp already sent')) return e('err_t_wait', 'err_otp_wait');
  if (s.contains('invalid otp') || s.contains('expired otp') || s.contains('wrong otp')) return e('err_t_check', 'err_otp_wrong');
  if (s.contains('already registered')) return e('err_t_changed', 'err_already_registered_login');
  if (s.contains('not registered')) return e('err_t_not_found', 'err_not_registered_signup');
  return null;
}

/// Server text worth showing small: one line, trimmed.
String? _clip(String text) {
  final t = text.trim();
  if (t.isEmpty || t.startsWith('<')) return null; // empty or an HTML error page
  return t.length > 160 ? '${t.substring(0, 160)}…' : t;
}

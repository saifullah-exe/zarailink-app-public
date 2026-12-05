import 'json_num.dart';

/// One line of ZaraiAgent's audit log for a listing
/// (GET /listings/{id}/agent-log?lang=, FR12.9).
class AgentLogEntry {
  final String at;
  final String? threadId;
  final String? buyerName;
  final String actor; // buyer | farmer | agent
  final String event;
  final String? text;
  final double? price;
  final double? quantity;
  final String? offerStatus;

  /// One readable line in the asked language (offers, accepts, rejects,
  /// deals), otherwise the chat text.
  final String summary;

  const AgentLogEntry({
    required this.at,
    this.threadId,
    this.buyerName,
    required this.actor,
    required this.event,
    this.text,
    this.price,
    this.quantity,
    this.offerStatus,
    required this.summary,
  });

  factory AgentLogEntry.fromJson(Map<String, dynamic> j) {
    final text = j['text'] as String?;
    final summary = j['summary'] as String?;
    return AgentLogEntry(
      at: '${j['at'] ?? ''}',
      threadId: j['thread_id'] as String?,
      buyerName: j['buyer_name'] as String?,
      actor: '${j['actor'] ?? 'agent'}',
      event: '${j['event'] ?? ''}',
      text: text,
      price: numOrNull(j['price']),
      quantity: numOrNull(j['quantity']),
      offerStatus: j['offer_status'] as String?,
      summary: summary != null && summary.trim().isNotEmpty ? summary : (text ?? '${j['event'] ?? ''}'),
    );
  }
}

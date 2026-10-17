import 'api_service.dart';
import 'storage_service.dart';

/// The signed-in user's id, read fresh on every call.
///
/// Never cache it in a long-lived provider: after logging out and in as
/// someone else (common when testing farmer and buyer on one phone) a cached
/// id made the buyer look like the seller of their own deal. If the id was
/// never stored, it is fetched from GET /users/me and saved.
Future<String?> currentUserId() async {
  final stored = await StorageService.instance.getUserId();
  if (stored != null && stored.isNotEmpty) return stored;
  try {
    final me = await ApiClient.instance.get('/api/v1/users/me');
    final data = me is Map && me['data'] is Map ? me['data'] as Map : me as Map?;
    final id = data?['id'] as String?;
    if (id != null && id.isNotEmpty) {
      await StorageService.instance.saveUserId(id);
      return id;
    }
  } catch (_) {
    // offline: callers fall back to other signals
  }
  return null;
}

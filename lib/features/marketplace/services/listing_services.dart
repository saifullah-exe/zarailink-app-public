import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/core/constants/api_constants.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/models/negotiation_models.dart';

import '../models/order_models.dart';
import '../models/deal_models.dart';

class ListingService {
  static String get _baseUrl =>
      dotenv.maybeGet('API_BASE_URL') ?? ApiConstants.baseUrl;

  // ── Get access token from SharedPreferences ─────────────────
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // ── Try to refresh the access token silently ─────────────────
  static Future<String?> _tryRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refresh_token');
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final response = await http.post(
        Uri.parse('$_baseUrl/api/v1/auth/refresh'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'refresh_token': refreshToken}),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newToken = data['access_token'] as String?;
        if (newToken != null && newToken.isNotEmpty) {
          await prefs.setString('access_token', newToken);
          if (data.containsKey('refresh_token')) {
            await prefs.setString(
              'refresh_token',
              data['refresh_token'] as String,
            );
          }
          return newToken;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Execute GET with auth (throws if token missing) ─────────────
  static Future<http.Response> _get(Uri uri) async {
    var token = await _getToken();
    if (token == null) throw Exception('Not authenticated');
    var response = await http.get(uri, headers: _authHeader(token));
    if (response.statusCode == 401) {
      final newToken = await _tryRefresh();
      if (newToken != null) {
        response = await http.get(uri, headers: _authHeader(newToken));
      }
    }
    return response;
  }

  // ── Execute GET with optional auth (uses token if available, else no auth) ───
  // Used for endpoints that are accessible both authenticated and publicly.
  static Future<http.Response> _getOptional(Uri uri) async {
    var token = await _getToken();
    final headers = token != null ? _authHeader(token) : <String, String>{};
    var response = await http.get(uri, headers: headers);
    // If 401 with a token → try refresh
    if (response.statusCode == 401 && token != null) {
      final newToken = await _tryRefresh();
      if (newToken != null) {
        response = await http.get(uri, headers: _authHeader(newToken));
      }
    }
    // If 401 or 403 with a token → token may be invalid; try without
    if ((response.statusCode == 401 || response.statusCode == 403) &&
        token != null) {
      response = await http.get(uri, headers: <String, String>{});
      // Important: clear token locally so we don't think we're authenticated
      token = null;
    }
    // If still non-200 and we have no token, give a clear message
    if (response.statusCode == 401 || response.statusCode == 403) {
      if (token == null) {
        throw Exception('Please log in to view listings.');
      }
    }
    return response;
  }

  // ── Execute POST with auto-retry on 401 ─────────────────────
  static Future<http.Response> _post(Uri uri, {Object? body}) async {
    var token = await _getToken();
    if (token == null) throw Exception('Not authenticated');
    var response = await http.post(
      uri,
      headers: _jsonHeader(token),
      body: body,
    );
    if (response.statusCode == 401) {
      final newToken = await _tryRefresh();
      if (newToken != null) {
        response = await http.post(
          uri,
          headers: _jsonHeader(newToken),
          body: body,
        );
      }
    }
    return response;
  }

  // ── Execute PATCH with auto-retry on 401 ────────────────────
  static Future<http.Response> _patch(Uri uri, {Object? body}) async {
    var token = await _getToken();
    if (token == null) throw Exception('Not authenticated');
    var response = await http.patch(
      uri,
      headers: _jsonHeader(token),
      body: body,
    );
    if (response.statusCode == 401) {
      final newToken = await _tryRefresh();
      if (newToken != null) {
        response = await http.patch(
          uri,
          headers: _jsonHeader(newToken),
          body: body,
        );
      }
    }
    return response;
  }

  // ── GET /api/v1/listings/my ────────────────────────────────────────────
  static Future<List<ListingModel>> getMyListings({String? status}) async {
    final uri = Uri.parse(
      '$_baseUrl/api/v1/listings/my',
    ).replace(queryParameters: status != null ? {'status': status} : null);
    final response = await _get(uri);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((j) => ListingModel.fromJson(j)).toList();
    }
    _throwFromResponse(response);
    return [];
  }

  static Future<ListingModel> createListing({
    required String cropType,
    required String category,
    required double quantityMaund,
    required double minPartitionSizeMaund,
    required double unitPricePkr,
    required String qualityGrade,
    String? variety,
    String? description,
    String? expectedHarvestDt,
    String? pickupLocation,
    bool agentAutoNegotiate = false,
    File? image,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final request =
        http.MultipartRequest('POST', Uri.parse('$_baseUrl/api/v1/listings'))
          ..headers['Authorization'] = 'Bearer $token'
          ..fields['crop_type'] = cropType
          ..fields['category'] = category
          ..fields['quantity_maund'] = quantityMaund.toString()
          ..fields['min_partition_size_maund'] = minPartitionSizeMaund
              .toString()
          ..fields['unit_price_pkr'] = unitPricePkr.toString()
          ..fields['quality_grade'] = qualityGrade
          ..fields['agent_auto_negotiate'] = agentAutoNegotiate.toString();

    if (variety != null && variety.isNotEmpty)
      request.fields['variety'] = variety;
    if (description != null && description.isNotEmpty)
      request.fields['description'] = description;
    if (expectedHarvestDt != null)
      request.fields['expected_harvest_dt'] = expectedHarvestDt;
    if (pickupLocation != null && pickupLocation.isNotEmpty)
      request.fields['pickup_location'] = pickupLocation;

    if (image != null) {
      final ext = image.path.split('.').last.toLowerCase();
      final mimeSubtype =
          ({
            'jpg': 'jpeg',
            'jpeg': 'jpeg',
            'png': 'png',
            'webp': 'webp',
          }[ext]) ??
          'jpeg';
      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          image.path,
          contentType: MediaType('image', mimeSubtype),
        ),
      );
    }

    final streamed = await request.send();
    final rawBody = await streamed.stream.bytesToString();

    debugPrint('[ListingService] createListing status: ${streamed.statusCode}');
    debugPrint('[ListingService] createListing body: $rawBody');

    Map<String, dynamic>? body;
    try {
      body = jsonDecode(rawBody) as Map<String, dynamic>;
    } catch (_) {
      body = null;
    }

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      if (body == null)
        throw Exception('Unexpected non-JSON response from server.');
      return ListingModel.fromJson(body);
    }

    throw Exception(
      body?['detail'] ??
          'Server error ${streamed.statusCode}: ${rawBody.length > 200 ? rawBody.substring(0, 200) : rawBody}',
    );
  }

  // ── PATCH /api/v1/listings/{id}/partition-size ────────────────────────
  static Future<ListingModel> updatePartitionSize({
    required String listingId,
    required double minPartitionSizeMaund,
  }) async {
    final response = await _patch(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/partition-size'),
      body: jsonEncode({'min_partition_size_maund': minPartitionSizeMaund}),
    );

    if (response.statusCode == 200) {
      return ListingModel.fromJson(jsonDecode(response.body));
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── POST /api/v1/listings/{id}/mandate ────────────────────────────────
  // Listing must be in draft status. Sets ZaraiAgent negotiation rules.
  static Future<void> setMandate({
    required String listingId,
    required double reservationPrice,
    required double preferredPrice,
    required DateTime deadline,
    bool autoAcceptEnabled = true,
    bool splitOrderAllowed = false,
    double? minBuyerScore,
    double? escalationThreshold,
  }) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/mandate'),
      body: jsonEncode({
        'reservation_price': reservationPrice,
        'preferred_price': preferredPrice,
        'deadline': deadline
            .toUtc()
            .toIso8601String()
            .split('.')[0]
            .replaceAll('Z', ''),
        'auto_accept_enabled': autoAcceptEnabled,
        'split_order_allowed': splitOrderAllowed,
        if (minBuyerScore != null) 'min_buyer_score': minBuyerScore,
        if (escalationThreshold != null)
          'escalation_threshold': escalationThreshold,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300)
      _throwFromResponse(response);
  }

  // ── POST /api/v1/listings/{id}/activate ───────────────────────────────
  // Mandate must be set first. Publishes listing to marketplace.
  static Future<ListingModel> activateListing(String listingId) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/activate'),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return ListingModel.fromJson(jsonDecode(response.body));
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── GET /api/v1/listings/{id}/bids (Legacy) ───────────────────────────
  // Returns all bids placed on a farmer's listing with agent responses.
  static Future<List<FarmerBidModel>> getListingBids(String listingId) async {
    final response = await _get(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/bids'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((j) => FarmerBidModel.fromJson(j)).toList();
    }
    _throwFromResponse(response);
    return [];
  }

  // ── Mapped Offers from Negotiations ────────────────────────────────────
  // Fetches threads for a listing and maps active offers to FarmerBidModel
  static Future<List<FarmerBidModel>> getListingBidsFromThreads(
    String listingId,
  ) async {
    final threads = await getListingThreads(listingId);
    final List<FarmerBidModel> bids = [];

    for (var threadSummary in threads) {
      if (threadSummary.status == 'deal_made' ||
          threadSummary.status.startsWith('closed')) {
        continue; // Only show active offers
      }
      try {
        final detail = await getThread(threadSummary.id);
        if (detail.activeOffer != null &&
            detail.activeOffer!.status == 'pending') {
          final offer = detail.activeOffer!;
          bids.add(
            FarmerBidModel(
              id: detail.id, // Legacy ID fallback
              buyerId: 'unknown',
              buyerName: detail.buyerName,
              buyerRating: 4.8,
              buyerReviewCount: 15,
              buyerOfferPrice: offer.offeredPricePkr,
              agentCounterPrice: null,
              status: offer.status,
              buyerMessage: detail.messages.isNotEmpty
                  ? detail.messages.last.textContent
                  : '',
              agentMessage: null,
              roundNumber: 1,
              createdAt: detail.messages.isNotEmpty
                  ? detail.messages.last.createdAt
                  : '',
              threadId: detail.id,
              offerId: offer.id,
            ),
          );
        }
      } catch (e) {
        // Skip thread if error
      }
    }
    return bids;
  }

  // ── POST /api/v1/listings/bids/{bid_id}/respond (Legacy) ─────────────
  // [action] must be 'accept' or 'reject' (passed as query param per API docs).
  static Future<void> respondToBid({
    required String bidId,
    required String action,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/api/v1/listings/bids/$bidId/respond',
    ).replace(queryParameters: {'action': action});
    final response = await _post(uri);
    if (response.statusCode != 200) _throwFromResponse(response);
  }

  // ══════════════════════════════════════════════════════════════
  // MARKET (BUYER) ENDPOINTS
  // ══════════════════════════════════════════════════════════════

  // ── GET /api/v1/market/listings ───────────────────────────────────────
  // Browse active listings. Redis-cached 120s on the backend.
  // Uses optional auth: sends token if available, falls back to no-auth
  // (handles both public access and role-gated access).
  static Future<MarketBrowseResponse> browseListings({
    String? cropType,
    String? category,
    String? qualityGrade,
    String? province,
    double? minPrice,
    double? maxPrice,
    double? minQuantity,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
      if (cropType != null && cropType.isNotEmpty) 'crop_type': cropType,
      if (category != null && category.isNotEmpty) 'category': category,
      if (qualityGrade != null && qualityGrade.isNotEmpty)
        'quality_grade': qualityGrade,
      if (province != null && province.isNotEmpty) 'province': province,
      if (minPrice != null) 'min_price': minPrice.toString(),
      if (maxPrice != null) 'max_price': maxPrice.toString(),
      if (minQuantity != null) 'min_quantity': minQuantity.toString(),
    };

    final uri = Uri.parse(
      '$_baseUrl/api/v1/market/listings',
    ).replace(queryParameters: params);
    final response = await _getOptional(uri);

    if (response.statusCode == 200) {
      return MarketBrowseResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── GET /api/v1/market/listings/{listing_id} ──────────────────────────
  static Future<MarketListing> getMarketListing(String listingId) async {
    final response = await _getOptional(
      Uri.parse('$_baseUrl/api/v1/market/listings/$listingId'),
    );

    if (response.statusCode == 200) {
      return MarketListing.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── GET /api/v1/market/my-orders (Buyer) ─────────────────────────────
  static Future<MyOrdersResponse> getMyOrders() async {
    final response = await _get(Uri.parse('$_baseUrl/api/v1/market/my-orders'));

    if (response.statusCode == 200) {
      return MyOrdersResponse.fromJson(jsonDecode(response.body));
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ══════════════════════════════════════════════════════════════
  // NEGOTIATION ENDPOINTS (/negotiations)
  // ══════════════════════════════════════════════════════════════

  // ── POST /api/v1/negotiations/listings/{listing_id}/start ────────────
  // Creates or resumes a negotiation thread. Returns ThreadDetail.
  static Future<ThreadDetail> startNegotiation(String listingId) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/listings/$listingId/start'),
      body: jsonEncode({}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return ThreadDetail.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── GET /api/v1/negotiations/mine/ ────────────────────────────────────
  // Returns all threads for the current user (as buyer or farmer).
  static Future<List<ThreadSummary>> getMyThreads() async {
    final response = await _get(
      Uri.parse('$_baseUrl/api/v1/negotiations/mine/'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((j) => ThreadSummary.fromJson(j)).toList();
    }
    _throwFromResponse(response);
    return [];
  }

  // ── GET /api/v1/negotiations/{thread_id} ─────────────────────────────
  static Future<ThreadDetail> getThread(String threadId) async {
    final response = await _get(
      Uri.parse('$_baseUrl/api/v1/negotiations/$threadId'),
    );

    if (response.statusCode == 200) {
      return ThreadDetail.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── GET /api/v1/negotiations/listings/{listing_id}/all (Farmer) ──────
  static Future<List<ThreadSummary>> getListingThreads(String listingId) async {
    final response = await _get(
      Uri.parse('$_baseUrl/api/v1/negotiations/listings/$listingId/all'),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((j) => ThreadSummary.fromJson(j)).toList();
    }
    _throwFromResponse(response);
    return [];
  }

  // ── POST /api/v1/negotiations/{thread_id}/messages/text ──────────────
  static Future<void> sendTextMessage({
    required String threadId,
    required String text,
  }) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/$threadId/messages/text'),
      body: jsonEncode({'text_content': text}),
    );
    if (response.statusCode != 201) _throwFromResponse(response);
  }

  // ── POST /api/v1/negotiations/{thread_id}/offers ─────────────────────
  static Future<void> sendOffer({
    required String threadId,
    required double offeredPricePkr,
    required double offeredQuantityMaund,
    String? messageToOtherParty,
  }) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/$threadId/offers'),
      body: jsonEncode({
        'offered_price_pkr': offeredPricePkr,
        'offered_quantity_maund': offeredQuantityMaund,
        if (messageToOtherParty != null && messageToOtherParty.isNotEmpty)
          'message_to_other_party': messageToOtherParty,
      }),
    );
    if (response.statusCode != 201) _throwFromResponse(response);
  }

  // ── POST /api/v1/negotiations/offers/{offer_id}/accept ───────────────
  static Future<void> acceptOffer(String offerId) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/offers/$offerId/accept'),
    );
    if (response.statusCode != 200) _throwFromResponse(response);
  }

  // ── POST /api/v1/negotiations/offers/{offer_id}/reject ───────────────
  static Future<void> rejectOffer(String offerId) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/offers/$offerId/reject'),
    );
    if (response.statusCode != 200) _throwFromResponse(response);
  }

  // ── POST /api/v1/negotiations/{thread_id}/close ──────────────────────
  static Future<void> closeThread(String threadId) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/$threadId/close'),
    );
    if (response.statusCode != 200) _throwFromResponse(response);
  }

  // ── POST /api/v1/negotiations/{thread_id}/confirm-deal (Buyer) ────────
  static Future<DealConfirmation> confirmDeal({
    required String threadId,
    required String pickupAddress,
    required String paymentMethod,
    required String buyerPhoneForCoordination,
    String? preferredPickupDate,
    String? specialInstructions,
  }) async {
    final response = await _post(
      Uri.parse('$_baseUrl/api/v1/negotiations/$threadId/confirm-deal'),
      body: jsonEncode({
        'pickup_address': pickupAddress,
        'payment_method': paymentMethod,
        'buyer_phone_for_coordination': buyerPhoneForCoordination,
        if (preferredPickupDate != null && preferredPickupDate.isNotEmpty)
          'preferred_pickup_date': preferredPickupDate,
        if (specialInstructions != null && specialInstructions.isNotEmpty)
          'special_instructions': specialInstructions,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return DealConfirmation.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── POST /api/v1/negotiations/{thread_id}/messages/voice ─────────────
  static Future<void> sendVoiceMessage({
    required String threadId,
    required File audioFile,
    double? durationSec,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/api/v1/negotiations/$threadId/messages/voice'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      await http.MultipartFile.fromPath('audio', audioFile.path),
    );
    if (durationSec != null) {
      request.fields['audio_duration_sec'] = durationSec.toString();
    }
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode != 201) _throwFromResponse(response);
  }

  // ══════════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════════

  static Map<String, String> _authHeader(String token) => {
    'Authorization': 'Bearer $token',
  };

  static Map<String, String> _jsonHeader(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };

  static void _throwFromResponse(http.Response response) {
    Map<String, dynamic>? body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }
    final rawSnippet = response.body.length > 200
        ? response.body.substring(0, 200)
        : response.body;
    // Log the full raw error for debugging
    debugPrint(
      '[ListingService] HTTP ${response.statusCode}: ${response.request?.url}\n${response.body}',
    );
    throw Exception(
      body?['detail'] ??
          body?['error'] ??
          body?['message'] ??
          'Server error ${response.statusCode}: $rawSnippet',
    );
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/core/constants/api_constants.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';

import '../models/order_models.dart';

class ListingService {
  static const String _baseUrl = ApiConstants.baseUrl;

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // ── GET /api/v1/listings/my ────────────────────────────────────────────
  static Future<List<ListingModel>> getMyListings({String? status}) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final uri = Uri.parse(
      '$_baseUrl/api/v1/listings/my',
    ).replace(queryParameters: status != null ? {'status': status} : null);
    final response = await http.get(uri, headers: _authHeader(token));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((j) => ListingModel.fromJson(j)).toList();
    }
    _throwFromResponse(response);
    return [];
  }

  // ── POST /api/v1/listings ─────────────────────────────────────────────
  // Sends multipart/form-data. Backend handles Cloudinary upload.
  // Returns the created listing in draft status.
  static Future<ListingModel> createListing({
    required String cropType,
    required String
    category, 
    required double quantityMaund,
    required double unitPricePkr,
    required String qualityGrade, 
    String? variety,
    String? description,
    String? expectedHarvestDt, 
    String? pickupLocation,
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
          ..fields['unit_price_pkr'] = unitPricePkr.toString()
          ..fields['quality_grade'] = qualityGrade;

    if (variety != null && variety.isNotEmpty)
      request.fields['variety'] = variety;
    if (description != null && description.isNotEmpty)
      request.fields['description'] = description;
    if (expectedHarvestDt != null)
      request.fields['expected_harvest_dt'] = expectedHarvestDt;
    if (pickupLocation != null && pickupLocation.isNotEmpty)
      request.fields['pickup_location'] = pickupLocation;

    if (image != null) {
      request.files.add(await http.MultipartFile.fromPath('image', image.path));
    }

    final streamed = await request.send();
    final body = jsonDecode(await streamed.stream.bytesToString());

    if (streamed.statusCode == 201) return ListingModel.fromJson(body);
    throw Exception(body['detail'] ?? 'Failed to create listing.');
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
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/mandate'),
      headers: _jsonHeader(token),
      body: jsonEncode({
        'reservation_price': reservationPrice,
        'preferred_price': preferredPrice,
        'deadline': deadline.toUtc().toIso8601String(),
        'auto_accept_enabled': autoAcceptEnabled,
        'split_order_allowed': splitOrderAllowed,
        if (minBuyerScore != null) 'min_buyer_score': minBuyerScore,
      }),
    );

    if (response.statusCode != 201) _throwFromResponse(response);
  }

  // ── POST /api/v1/listings/{id}/activate ───────────────────────────────
  // Mandate must be set first. Publishes listing to marketplace.
  static Future<ListingModel> activateListing(String listingId) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.post(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/activate'),
      headers: _jsonHeader(token),
    );

    if (response.statusCode == 200) {
      return ListingModel.fromJson(jsonDecode(response.body));
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── Helpers ───────────────────────────────────────────────────────────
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
    throw Exception(
      body?['detail'] ?? 'Request failed (${response.statusCode})',
    );
  }

  // ── GET /api/v1/market/my-orders  (BUYER ONLY) ────────────────────────
  static Future<MyOrdersResponse> getMyOrders() async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.get(
      Uri.parse('$_baseUrl/api/v1/market/my-orders'),
      headers: _authHeader(token),
    );

    if (response.statusCode == 200) {
      return MyOrdersResponse.fromJson(jsonDecode(response.body));
    }
    _throwFromResponse(response);
    throw Exception('Unreachable');
  }

  // ── GET /api/v1/listings/{id}/bids ────────────────────────────────────
// Returns all bids placed on a farmer's listing with agent responses.
  static Future<List<FarmerBidModel>> getListingBids(String listingId) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final response = await http.get(
      Uri.parse('$_baseUrl/api/v1/listings/$listingId/bids'),
      headers: _authHeader(token),
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((j) => FarmerBidModel.fromJson(j)).toList();
    }
    _throwFromResponse(response);
    return [];
  }

// ── POST /api/v1/listings/bids/{bid_id}/respond ───────────────────────
// [action] must be 'accept' or 'reject' (passed as query param per API docs).
  static Future<void> respondToBid({
    required String bidId,
    required String action,
  }) async {
    final token = await _getToken();
    if (token == null) throw Exception('Not authenticated');

    final uri = Uri.parse('$_baseUrl/api/v1/listings/bids/$bidId/respond')
        .replace(queryParameters: {'action': action});

    final response = await http.post(uri, headers: _authHeader(token));

    if (response.statusCode != 200) _throwFromResponse(response);
  }
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math';

Future<void> main() async {
  final baseUrl = 'https://zarailink-be.vercel.app/api/v1';
  final randomPhone = '+92300${Random().nextInt(9000000) + 1000000}';
  final password = 'Test@12345';

  final regRes = await http.post(
    Uri.parse('$baseUrl/auth/register'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'phone_number': randomPhone, 'password': password, 'full_name': 'Test Farmer', 'roles': ['farmer']}),
  );

  final verifyRes = await http.post(
    Uri.parse('$baseUrl/auth/verify-otp'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'phone_number': randomPhone, 'otp': '123456'}),
  );

  final token = jsonDecode(verifyRes.body)['access_token'];

  final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/listings'));
  req.headers['Authorization'] = 'Bearer $token';
  req.fields['crop_type'] = 'Wheat';
  req.fields['category'] = 'grains';
  req.fields['quantity_maund'] = '100.0';
  req.fields['min_partition_size_maund'] = '100.0';
  req.fields['unit_price_pkr'] = '5000.0';
  req.fields['quality_grade'] = 'Premium';
  req.fields['agent_auto_negotiate'] = 'true';
  req.fields['expected_harvest_dt'] = '2026-05-30';
  req.fields['pickup_location'] = 'Multan, Punjab';

  final createRes = await req.send();
  final createBody = await createRes.stream.bytesToString();
  final listingId = jsonDecode(createBody)['id'];

  // 4. Set Mandate with deadline without Z
  final mandateRes = await http.post(
    Uri.parse('$baseUrl/listings/$listingId/mandate'),
    headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
    body: jsonEncode({
      'reservation_price': 4300.0,
      'preferred_price': 5000.0,
      'deadline': "2026-05-30T23:59:59", // No Z
      'auto_accept_enabled': true,
      'split_order_allowed': false,
    }),
  );
  print('Set Mandate (Attempt 5): ${mandateRes.statusCode} - ${mandateRes.body}');
}

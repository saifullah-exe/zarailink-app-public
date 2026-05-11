import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class DiseaseResult {
  final bool success;
  final String cropVerified;
  final String diseaseDetected;
  final double confidence;
  final bool requiresTreatment;

  DiseaseResult({
    required this.success,
    required this.cropVerified,
    required this.diseaseDetected,
    required this.confidence,
    required this.requiresTreatment,
  });

  factory DiseaseResult.fromJson(Map<String, dynamic> json) {
    return DiseaseResult(
      success: json['success'] ?? false,
      cropVerified: json['crop_verified'] ?? '',
      diseaseDetected: json['disease_detected'] ?? '',
      confidence: (json['confidence'] as num).toDouble(),
      requiresTreatment: json['requires_treatment'] ?? false,
    );
  }
}

class DiseaseService {
  static const String _baseUrl =
      'https://bloodred01-zarailink-disease-detection.hf.space/predict/';

  /// Sends the image and crop name to the prediction API.
  static Future<DiseaseResult> predict({
    required File imageFile,
    required String cropName,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(_baseUrl));

    // Attach image as multipart file
    request.files.add(
      await http.MultipartFile.fromPath('file', imageFile.path),
    );

    // Attach crop name as form field
    request.fields['user_crop'] = cropName;

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 60),
    );

    final responseBody = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode == 200) {
      final json = jsonDecode(responseBody) as Map<String, dynamic>;
      return DiseaseResult.fromJson(json);
    } else {
      throw Exception(
        'API error ${streamedResponse.statusCode}: $responseBody',
      );
    }
  }
}

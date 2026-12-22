import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_error.dart';

/// Handles communication with the FastAPI PCOS backend.
class PcosApiService {
  static String get _baseUrl => ApiConfig.baseUrl;

  // ---- Test seam (overrideHttpClient) ------------------------------------
  static http.Client? _testClient;

  /// Swap the HTTP client behind /predict, for unit tests only (they
  /// must not touch the real network). Mirrors
  /// `HealthProfileService.overrideHttpClient`. Pass null to restore.
  @visibleForTesting
  static void overrideHttpClient(http.Client? client) {
    _testClient?.close();
    _testClient = client;
  }

  /// Sends the form data to the /predict endpoint and returns the parsed result.
  ///
  /// Throws an [Exception] with a user-friendly message if the request fails
  /// or the server returns an error.
  static Future<PcosResult> predict({
    required double ageYrs,
    required double weightKg,
    required double heightCm,
    required String cycleRegularity, // 'Regular' or 'Irregular'
    required double cycleLengthDays,
    required double prl,
    required double vitD3,
    required double prg,
    required double rbs,
    required double bpSystolic,
    required double bpDiastolic,
    required double follicleNoL,
    required double follicleNoR,
    required double avgFSizeL,
    required double avgFSizeR,
    required double endometrium,
    required String weightGain, // 'Yes' or 'No'
    required String hairGrowth,
    required String skinDarkening,
    required String hairLoss,
    required String pimples,
    required String fastFood,
    required String regularExercise,
  }) async {
    final uri = Uri.parse('$_baseUrl/predict');

    final body = jsonEncode({
      "age_yrs": ageYrs,
      "weight_kg": weightKg,
      "height_cm": heightCm,
      "cycle_regularity": cycleRegularity,
      "cycle_length_days": cycleLengthDays,
      "prl": prl,
      "vit_d3": vitD3,
      "prg": prg,
      "rbs": rbs,
      "bp_systolic": bpSystolic,
      "bp_diastolic": bpDiastolic,
      "follicle_no_l": follicleNoL,
      "follicle_no_r": follicleNoR,
      "avg_f_size_l": avgFSizeL,
      "avg_f_size_r": avgFSizeR,
      "endometrium": endometrium,
      "weight_gain": weightGain,
      "hair_growth": hairGrowth,
      "skin_darkening": skinDarkening,
      "hair_loss": hairLoss,
      "pimples": pimples,
      "fast_food": fastFood,
      "regular_exercise": regularExercise,
    });

    http.Response response;
    final client = _testClient ?? http.Client();

    try {
      response = await client
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      // Network failure, timeout, anything else: one friendly sentence,
      // no exception dumps.
      throw Exception(ApiError.friendly(e));
    } finally {
      if (_testClient == null) client.close();
    }

    if (response.statusCode == 200) {
      try {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return PcosResult.fromJson(data);
      } catch (e) {
        throw Exception(ApiError.friendly(e, orElse: ApiError.unreadable));
      }
    } else {
      // 422 means a value was out of range; the server says which one.
      if (response.statusCode == 422) {
        Object? body;
        try {
          body = jsonDecode(response.body);
        } catch (_) {}
        if (body is Map && body['detail'] is String) {
          throw Exception(body['detail']);
        }
      }
      // Show the status code (useful when reporting a problem) but never
      // the raw response body, which can be a whole HTML error page.
      throw Exception(
        'The server had a problem (HTTP ${response.statusCode}). '
        'Please try again shortly.',
      );
    }
  }
}

/// Parsed response from the /predict endpoint.
class PcosResult {
  final String prediction;
  final double pcosProbability;
  final String modelUsed;

  /// Honest development accuracy of the model that produced this result,
  /// supplied by the backend from its training metadata. Null when the
  /// server does not report one (older backends).
  final double? modelAccuracy;

  PcosResult({
    required this.prediction,
    required this.pcosProbability,
    required this.modelUsed,
    this.modelAccuracy,
  });

  factory PcosResult.fromJson(Map<String, dynamic> json) {
    return PcosResult(
      prediction: json['prediction'] as String? ?? 'Unknown',
      pcosProbability: (json['pcos_probability'] as num?)?.toDouble() ?? 0.0,
      modelUsed: json['model_used'] as String? ?? 'Unknown model',
      modelAccuracy: (json['model_accuracy'] as num?)?.toDouble(),
    );
  }
}

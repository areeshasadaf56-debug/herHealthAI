import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'auth_session.dart';
import 'premium_service.dart';
import 'health_store.dart';

class WeeklyInsight {
  final String title;
  final String body;
  const WeeklyInsight(this.title, this.body);

  Map<String, dynamic> toJson() => {'title': title, 'body': body};
}

class WeeklyInsights {
  final String headline;
  final List<WeeklyInsight> items;
  final bool seeDoctor;
  final String? seeDoctorReason;
  final DateTime createdAt;
  final String language;

  const WeeklyInsights({
    required this.headline,
    required this.items,
    required this.seeDoctor,
    required this.seeDoctorReason,
    required this.createdAt,
    required this.language,
  });

  factory WeeklyInsights.fromJson(Map<String, dynamic> j) => WeeklyInsights(
    headline: (j['headline'] as String?) ?? '',
    items: [
      for (final i in (j['insights'] as List? ?? const []))
        if (i is Map)
          WeeklyInsight('${i['title'] ?? ''}', '${i['body'] ?? ''}'),
    ],
    seeDoctor: j['see_doctor'] == true,
    seeDoctorReason: j['see_doctor_reason'] as String?,
    createdAt: DateTime.tryParse('${j['created_at'] ?? ''}') ?? DateTime.now(),
    language: (j['language'] as String?) ?? 'en',
  );

  Map<String, dynamic> toJson() => {
    'headline': headline,
    'insights': [for (final i in items) i.toJson()],
    'see_doctor': seeDoctor,
    'see_doctor_reason': seeDoctorReason,
    'created_at': createdAt.toIso8601String(),
    'language': language,
  };

  /// One fresh read per week is plenty, and it keeps AI calls low.
  bool isFresh(DateTime now, String lang) =>
      lang == language && now.difference(createdAt) < const Duration(days: 7);
}

class InsightsException implements Exception {
  final String message;
  const InsightsException(this.message);
  @override
  String toString() => message;
}

/// Fetches and caches the weekly "Saheli noticed" read from POST
/// /insights. Cached per account, so a shared phone never shows one
/// person's insights to another.
class InsightsService {
  static http.Client? _testClient;

  @visibleForTesting
  static void overrideHttpClient(http.Client? c) => _testClient = c;

  static String _key(String userId) => 'weekly_insights_$userId';

  Future<WeeklyInsights?> cached() async {
    await AuthSession.ensureLoaded();
    final uid = AuthSession.userId;
    if (uid == null) return null;
    final prefs = await HealthStore.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null) return null;
    try {
      return WeeklyInsights.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<WeeklyInsights> fetch({
    required Map<String, dynamic> summary,
    required String language,
  }) async {
    await AuthSession.ensureLoaded();
    final token = AuthSession.token;
    final uid = AuthSession.userId;
    if (token == null || uid == null || !AuthSession.isValid) {
      throw const InsightsException('Please sign in again to get insights.');
    }
    final client = _testClient ?? http.Client();
    http.Response r;
    try {
      r = await client
          .post(
            Uri.parse('${ApiConfig.baseUrl}/insights'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'summary': summary, 'language': language}),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const InsightsException(
        "Couldn't reach Saheli. Showing what your phone found instead.",
      );
    } finally {
      if (_testClient == null) client.close();
    }
    if (r.statusCode == 402) {
      // Premium ended (or was never on): resync the flag so the card
      // shows the upsell.
      unawaited(PremiumService.instance.refresh());
      throw const InsightsException('Weekly insights are part of Premium.');
    }
    if (r.statusCode != 200) {
      throw const InsightsException(
        "Saheli couldn't look at your patterns just now. Showing what your "
        'phone found instead.',
      );
    }
    final WeeklyInsights result;
    try {
      result = WeeklyInsights.fromJson({
        ...jsonDecode(r.body) as Map<String, dynamic>,
        'created_at': DateTime.now().toIso8601String(),
        'language': language,
      });
    } catch (_) {
      throw const InsightsException(
        "Saheli couldn't look at your patterns just now. Showing what your "
        'phone found instead.',
      );
    }
    if (result.items.isEmpty) {
      throw const InsightsException(
        "Saheli couldn't look at your patterns just now.",
      );
    }
    final prefs = await HealthStore.getInstance();
    await prefs.setString(_key(uid), jsonEncode(result.toJson()));
    return result;
  }
}

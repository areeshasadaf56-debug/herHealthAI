import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import 'auth_session.dart';

/// What Premium unlocks. The server enforces the ones marked so; the
/// rest run on the phone and are gated here.
enum PremiumFeature {
  /// The weekly "Saheli noticed" read (server: /insights is 402).
  weeklyInsights,

  /// The doctor report PDF (built on the phone).
  doctorReport,

  /// No daily cap on Saheli chat (server: /chat is 429 after the free
  /// allowance).
  unlimitedChat,
}

/// Result of a purchase attempt through a [PaymentProvider].
enum PurchaseOutcome { purchased, cancelled, notLive, failed }

/// The seam real payments plug into.
///
/// To go live, add an implementation that runs the store's purchase
/// flow -- Google Play Billing on Android, StoreKit on iPhone (the
/// `in_app_purchase` package covers both), or Stripe Checkout on the
/// web -- and sends the receipt to POST /premium/verify_purchase. The
/// server checks it with the store and only then turns Premium on.
/// See docs/PREMIUM_PAYMENTS.md.
abstract class PaymentProvider {
  bool get isLive;
  Future<PurchaseOutcome> buy(String planId);
}

/// Used until a real store is wired in: never charges, says so.
class NotLivePaymentProvider implements PaymentProvider {
  const NotLivePaymentProvider();

  @override
  bool get isLive => false;

  @override
  Future<PurchaseOutcome> buy(String planId) async => PurchaseOutcome.notLive;
}

/// Whether the signed-in account has Premium, mirrored from GET /premium
/// and cached per account so the app knows offline too. The server stays
/// the authority for everything it enforces.
class PremiumService extends ChangeNotifier {
  PremiumService._();
  static final PremiumService instance = PremiumService._();

  static http.Client? _testClient;

  @visibleForTesting
  static void overrideHttpClient(http.Client? c) => _testClient = c;

  PaymentProvider payments = const NotLivePaymentProvider();

  bool _premium = false;
  String? _plan;
  String? _source;
  DateTime? _expiresAt;
  int _freeChatPerDay = 15;
  bool _demoAvailable = false;
  String? _loadedFor;

  bool get isPremium => _premium;
  String? get plan => _plan;

  /// 'demo' while Premium came from the test switch.
  String? get source => _source;
  bool get isDemo => _source == 'demo';
  DateTime? get expiresAt => _expiresAt;
  int get freeChatPerDay => _freeChatPerDay;

  /// The server allows the clearly labelled test switch.
  bool get demoAvailable => _demoAvailable;

  bool has(PremiumFeature f) => _premium;

  @visibleForTesting
  void debugSet({bool premium = false, String? source, bool demo = false}) {
    _premium = premium;
    _source = premium ? (source ?? 'demo') : null;
    _plan = premium ? 'monthly' : null;
    _demoAvailable = demo;
    notifyListeners();
  }

  String _key(String uid) => 'premium_status:$uid';

  void _apply(Map<String, dynamic> j) {
    _premium = j['premium'] == true;
    _plan = j['plan'] as String?;
    _source = j['source'] as String?;
    _expiresAt = DateTime.tryParse('${j['expires_at'] ?? ''}');
    _freeChatPerDay = (j['free_chat_per_day'] as num?)?.toInt() ?? 15;
    _demoAvailable = j['demo_available'] == true;
  }

  /// Loads the cached status for whoever is signed in (cheap; call on
  /// app start and after sign-in), then refreshes from the server.
  Future<void> load() async {
    await AuthSession.ensureLoaded();
    final uid = AuthSession.userId;
    if (uid == null) {
      if (_premium || _loadedFor != null) {
        _premium = false;
        _source = _plan = null;
        _loadedFor = null;
        notifyListeners();
      }
      return;
    }
    if (_loadedFor != uid) {
      _loadedFor = uid;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(uid));
      _premium = false;
      _source = _plan = null;
      if (raw != null) {
        try {
          _apply(jsonDecode(raw) as Map<String, dynamic>);
        } catch (_) {}
      }
      notifyListeners();
    }
    unawaited(refresh());
  }

  Future<Map<String, dynamic>?> _call(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    await AuthSession.ensureLoaded();
    final token = AuthSession.token;
    if (token == null || !AuthSession.isValid) return null;
    final client = _testClient ?? http.Client();
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$path');
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };
      final r =
          await (method == 'GET'
                  ? client.get(uri, headers: headers)
                  : client.post(uri, headers: headers, body: jsonEncode(body)))
              .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      return jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    } finally {
      if (_testClient == null) client.close();
    }
  }

  Future<void> _store(Map<String, dynamic> j) async {
    final uid = AuthSession.userId;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid), jsonEncode(j));
  }

  /// Fresh status from the server. Keeps the cached value when offline.
  Future<bool> refresh() async {
    await AuthSession.ensureLoaded();
    final uid = AuthSession.userId;
    final j = await _call('GET', '/premium');
    // The answer belongs to whoever asked: she may have signed out since.
    if (j == null || AuthSession.userId != uid) return false;
    _apply(j);
    await _store(j);
    notifyListeners();
    return true;
  }

  /// TEST ONLY: turns Premium on or off without payment, where the
  /// server allows it. Returns false when it couldn't.
  Future<bool> setDemo(bool enabled, {String plan = 'monthly'}) async {
    await AuthSession.ensureLoaded();
    final uid = AuthSession.userId;
    final j = await _call('POST', '/premium/demo', {
      'enabled': enabled,
      'plan': plan,
    });
    // The answer belongs to whoever asked: she may have signed out since.
    if (j == null || AuthSession.userId != uid) return false;
    _apply(j);
    await _store(j);
    notifyListeners();
    return true;
  }

  /// Starts a real purchase through [payments].
  Future<PurchaseOutcome> buy(String planId) async {
    final outcome = await payments.buy(planId);
    if (outcome == PurchaseOutcome.purchased) await refresh();
    return outcome;
  }
}

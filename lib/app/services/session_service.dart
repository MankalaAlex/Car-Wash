import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';

import '../helpers/flutter_toast.dart';
import '../helpers/secure_store.dart';
import '../helpers/shared_preferences.dart';
import '../routes/app_routes.dart';

/// Owns everything related to the *session* (as opposed to device data).
///
/// Device-scoped data — saved addresses and the chosen language — is kept
/// deliberately out of [clearSession], so a logout no longer wipes it.
class SessionService {
  /// Preferences that only make sense while somebody is logged in.
  static const List<String> _authPrefKeys = [
    "customerUuid",
    "customerName",
    "customerEmail",
    "customerPhone",
  ];

  /// Guards against several parallel requests all answering 401 and pushing
  /// the login screen more than once.
  static bool _handlingExpiredSession = false;

  /// Routes where a 401 must never trigger "session expired" (the customer is
  /// not logged in yet or is in the middle of logging in).
  static const Set<String> _publicRoutes = {
    Routes.splash,
    Routes.langeSelection,
    Routes.login,
    Routes.otpPage,
  };

  /// Local cache prefix of the saved addresses (see `BookSlotController`).
  static const String _savedLocationsPrefix = "savedLocations_";

  /// SharedPreferences flag remembering that the one-time post-install
  /// Keychain cleanup already ran.
  static const String _installCleanupKey = "session_store_initialized";

  /// True when [token] carries an `exp` claim that is already in the past.
  ///
  /// A token without a readable `exp` is treated as valid: the server stays the
  /// only authority then, instead of logging out on a parsing quirk.
  static bool isExpired(String? token, {DateTime? now}) {
    if (token == null || token.isEmpty) return true;

    final expiry = _expiryOf(token);
    if (expiry == null) return false;

    return (now ?? DateTime.now()).isAfter(expiry);
  }

  static DateTime? _expiryOf(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      final exp = payload is Map ? payload['exp'] : null;
      if (exp is! num) return null;

      return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
    } catch (_) {
      return null;
    }
  }

  /// The stored access token, or null when nobody is signed in.
  static Future<String?> getAccessToken() async {
    try {
      final token = await FlutterSecureStore().getSingleValue(
        SharedPrefsHelper.accessToken,
      );
      if (token == null || token.trim().isEmpty) return null;
      return token;
    } catch (_) {
      return null;
    }
  }

  /// Reads the customer UUID (`id` claim) out of a JWT.
  static String? customerIdFromToken(String? token) {
    if (token == null || token.isEmpty) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is! Map) return null;

      for (final key in const ['id', 'customer_id', 'sub']) {
        final value = payload[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// The UUID of the signed-in customer.
  ///
  /// The JWT is the source of truth: if the cached profile is missing (or
  /// belongs to another account), the id is recovered from the token so the
  /// dashboard can never end up "logged in" without calling any API.
  static Future<String> currentCustomerId() async {
    final tokenId = customerIdFromToken(await getAccessToken());
    final stored = await SharedPrefsHelper.getString("customerUuid");

    if (tokenId != null && tokenId.isNotEmpty) {
      if (stored != tokenId) {
        await SharedPrefsHelper.setString("customerUuid", tokenId);
      }
      return tokenId;
    }

    return stored;
  }

  /// Drops a token left in the iOS Keychain by a previous installation.
  ///
  /// iOS keeps Keychain items after the app is deleted while SharedPreferences
  /// is wiped. Without this, a fresh install saw a valid-looking token and
  /// opened the dashboard with no cached profile — so no API was called at all.
  /// Existing installs (that already have a language or profile stored) are
  /// left untouched.
  static Future<void> clearStaleKeychainOnFirstRun() async {
    if (await SharedPrefsHelper.getBool(_installCleanupKey)) return;

    final language = await SharedPrefsHelper.getString(
      SharedPrefsHelper.languageCode,
    );
    final uuid = await SharedPrefsHelper.getString("customerUuid");
    if (language.isEmpty && uuid.isEmpty) {
      await FlutterSecureStore().deleteAllData();
    }

    await SharedPrefsHelper.setBool(_installCleanupKey, true);
  }

  /// Removes the token and the cached profile, nothing else.
  ///
  /// Saved addresses (`savedLocations_<customerUuid>`) and the language stay,
  /// so logging back in shows the same device data as before.
  static Future<void> clearSession() async {
    await FlutterSecureStore().deleteAllData();

    for (final key in _authPrefKeys) {
      await SharedPrefsHelper.remove(key);
    }
  }

  /// Deletes everything this device stored for the *logged in* customer —
  /// used when the account itself is deleted, not when logging out.
  static Future<void> clearSessionAndDeviceData() async {
    final customerUuid = await SharedPrefsHelper.getString("customerUuid");

    await clearSession();

    if (customerUuid.isNotEmpty) {
      await SharedPrefsHelper.remove("$_savedLocationsPrefix$customerUuid");
    }
  }

  /// Called when an authenticated request answers 401: the token is dead
  /// (expired, or the account was deleted), so the app must ask for a new OTP
  /// instead of leaving the customer on a screen where every call fails.
  static Future<void> handleExpiredSession() async {
    // Already handling it, or the customer is not logged in / still in the
    // login flow: a background 401 (e.g. the startup FCM token sync before
    // login) must never show "session expired" to a guest.
    if (_handlingExpiredSession || _publicRoutes.contains(Get.currentRoute)) {
      return;
    }
    if (await getAccessToken() == null) return;

    _handlingExpiredSession = true;

    try {
      await clearSession();

      Get.deleteAll(force: true);
      Get.offAllNamed(Routes.login);

      // Shown after the navigation so the banner lands on the login screen.
      errorToast('session_expired_login'.tr);
    } finally {
      _handlingExpiredSession = false;
    }
  }
}

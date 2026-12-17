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

  /// Local cache prefix of the saved addresses (see `BookSlotController`).
  static const String _savedLocationsPrefix = "savedLocations_";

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

      final payload =
          jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      final exp = payload is Map ? payload['exp'] : null;
      if (exp is! num) return null;

      return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
    } catch (_) {
      return null;
    }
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
    // Already asking for a new OTP: a late background call must not redirect
    // (and toast) again.
    if (_handlingExpiredSession || Get.currentRoute == Routes.login) return;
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

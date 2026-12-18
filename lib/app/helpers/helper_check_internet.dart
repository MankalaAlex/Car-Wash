import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Fast check of the device's network state.
///
/// Right after a cold start (and while the radio is still waking up) iOS can
/// return `none` or an empty list for a moment even though the phone is online.
/// Treating that as "no internet" is what popped a false No-Internet dialog on
/// every app launch, so we wait briefly before concluding the device is
/// offline. If the state stays unknown, let the actual HTTP request decide
/// instead of showing a wrong dialog.
Future<bool> isInternet() async {
  const int maxAttempts = 5;

  for (int attempt = 0; attempt < maxAttempts; attempt++) {
    try {
      final List<ConnectivityResult> resultList =
          await Connectivity().checkConnectivity();

      if (resultList.isEmpty) {
        if (attempt == maxAttempts - 1) {
          debugPrint("Network state unknown - letting the request try.");
          return true;
        }
      } else if (resultList.any((r) => r != ConnectivityResult.none)) {
        return true;
      } else if (attempt == maxAttempts - 1) {
        debugPrint("No internet connection. Please check your connection.");
        return false;
      }
    } catch (e) {
      debugPrint("Error checking internet connectivity: ${e.toString()}");
      if (attempt == maxAttempts - 1) {
        // Plugin unavailable / not ready: don't block the request with a
        // false "no internet" dialog.
        return true;
      }
    }

    await Future.delayed(const Duration(milliseconds: 400));
  }

  return true;
}

/// Real reachability check (interface state + DNS lookup).
///
/// Used by the No-Internet dialog's auto-close/reload logic, where being
/// connected to Wi-Fi without actual internet must stay "offline".
Future<bool> hasInternetConnection() async {
  if (!await isInternet()) return false;

  try {
    final result = await InternetAddress.lookup('example.com')
        .timeout(const Duration(seconds: 3));
    return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
  } catch (_) {
    return false;
  }
}

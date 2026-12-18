import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../routes/app_routes.dart';
import '../helpers/shared_preferences.dart';
import '../services/session_service.dart';

class SplashScreenController extends GetxController {
  /// Hard safety net so the app can never stay stuck on the splash screen,
  /// e.g. if the Lottie bundle fails to load on a very slow device.
  static const Duration _animationTimeout = Duration(seconds: 8);

  /// Completed once the intro animation reached its last frame (or failed).
  final Completer<void> _animationGate = Completer<void>();
  bool _navigated = false;

  @override
  void onInit() {
    super.onInit();
    _startFlow();
  }

  /// Called by [SplashScreenView] when the intro animation has finished.
  void onSplashAnimationComplete() {
    if (!_animationGate.isCompleted) {
      _animationGate.complete();
    }
  }

  Future<void> _startFlow() async {
    // Check token in secure storage (where OtpController saves it).
    final token = await SessionService.getAccessToken();

    // Fresh install shows language onboarding; if the customer already chose a
    // language (e.g. closed the app on the OTP screen) go straight to Login.
    final languageCode = await SharedPrefsHelper.getString(
      SharedPrefsHelper.languageCode,
    );
    final String loggedOutRoute =
        languageCode.isEmpty ? Routes.langeSelection : Routes.login;

    final String targetRoute;
    if (token == null) {
      targetRoute = loggedOutRoute;
    } else if (SessionService.isExpired(token)) {
      // The session JWT is dead: drop it up front so the app does not open on
      // the dashboard with every request failing with 401.
      await SessionService.clearSession();
      targetRoute = loggedOutRoute;
    } else {
      // Only treat the customer as signed in when we also know who they are;
      // the id can be recovered from the JWT if the cached profile is missing.
      final customerId = await SessionService.currentCustomerId();
      if (customerId.isEmpty) {
        await SessionService.clearSession();
        targetRoute = loggedOutRoute;
      } else {
        targetRoute = Routes.dashboard;
      }
    }

    // Never navigate before the splash animation has played to the end.
    await _waitForAnimation();

    _navigateTo(targetRoute);
  }

  Future<void> _waitForAnimation() async {
    try {
      await _animationGate.future.timeout(_animationTimeout);
    } on TimeoutException {
      if (kDebugMode) {
        print('Splash animation timed out — continuing to the app.');
      }
    }
  }

  void _navigateTo(String route) {
    if (_navigated) return;
    _navigated = true;
    Get.offAllNamed(route);
  }
}

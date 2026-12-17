import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:car_wash_customer_app/app/helpers/secure_store.dart';
import 'package:car_wash_customer_app/app/helpers/shared_preferences.dart';
import 'package:car_wash_customer_app/app/models/reward_progress_model.dart';
import 'package:car_wash_customer_app/app/repositories/coupon/coupon_repository.dart';

/// Home-screen progress towards "book the same service N times in a row".
///
/// The backend owns the rule (which service, how many bookings in a row, the
/// discount); this controller only fetches the numbers and exposes them for the
/// progress bar. Nothing here recalculates the streak.
class RewardProgressController extends GetxController {
  final CouponRepository _repository = CouponRepository();
  final FlutterSecureStore _store = FlutterSecureStore();

  final RxList<RewardProgressModel> rewards = <RewardProgressModel>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchProgress();
  }

  /// Refresh from the server.
  ///
  /// A failure keeps the last known values (the bar must not disappear on a
  /// flaky connection) and never surfaces an error to the customer.
  Future<void> fetchProgress() async {
    // Guests have no rewards. Skipping the request also avoids a 401, which the
    // API interceptor treats as an expired session and would send the customer
    // back to the login screen from the home tab.
    String? token;
    try {
      token = await _store.getSingleValue(SharedPrefsHelper.accessToken);
    } catch (e) {
      debugPrint('⚠️ Reward progress: cannot read token: $e');
      return;
    }

    if (token == null || token.isEmpty) {
      rewards.clear();
      return;
    }

    try {
      isLoading.value = true;

      final response = await _repository.fetchStreakProgress();
      final payload = response.data;
      final raw = payload is Map ? payload['data'] : payload;

      if (raw is List) {
        rewards.assignAll(
          raw
              .whereType<Map>()
              .map(
                (item) =>
                    RewardProgressModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .where((reward) => reward.streakLength > 0)
              // Only show the bar once the customer has at least ONE completed
              // booking of that service in the current run. A fresh customer (or
              // one whose run was broken) sees nothing.
              .where((reward) => reward.currentStreak > 0)
              // A one-time reward that was already earned can never be reached
              // again, so its bar would fill forever without paying out.
              .where((reward) => reward.repeat || !reward.hasEarnedBefore)
              .toList(),
        );

        debugPrint("✅ Reward progress loaded: ${rewards.length}");
      } else {
        rewards.clear();
        debugPrint("⚠️ Reward progress API returned unexpected data");
      }
    } catch (e) {
      debugPrint("❌ Reward progress error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  /// Clears the bar immediately (used on logout).
  void reset() {
    rewards.clear();
  }
}

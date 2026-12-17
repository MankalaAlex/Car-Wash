import 'package:get/get.dart';

/// Progress towards a "book the same service N times in a row" reward.
///
/// Returned by `GET /api/coupons/streak-progress` (one entry per active
/// campaign whose earning rule is a consecutive-service run).
///
/// The backend counts only COMPLETED bookings, newest first. A booking of a
/// different service — or a cancelled booking — restarts the run, so
/// [currentStreak] is always "how many of this service did I do in a row".
class RewardProgressModel {
  final String campaignId;

  /// Campaign name in English / Arabic (Arabic may be empty).
  final String campaignName;
  final String campaignNameAr;

  final String description;
  final String descriptionAr;

  /// Discount the reward grants. A JSON number that may have decimals.
  final double discountPercent;

  /// The service the customer must re-book (catalog id + names).
  final String serviceId;
  final String serviceName;
  final String serviceNameAr;

  /// How many bookings in a row are required (e.g. 3).
  final int streakLength;

  /// `true` = the reward is granted again on 2x, 3x… the length, for as long as
  /// the customer keeps booking the same service.
  final bool repeat;

  /// Bookings of this service completed in a row, right now.
  final int currentStreak;

  /// How far the customer is into the CURRENT cycle: 0..[streakLength]-1.
  /// After a reward is earned it goes back to 0.
  final int progressInCycle;

  /// Bookings still needed to earn the next reward.
  final int bookingsRemaining;

  /// How many coupons this customer already earned from this campaign.
  final int earnedCount;

  RewardProgressModel({
    required this.campaignId,
    this.campaignName = '',
    this.campaignNameAr = '',
    this.description = '',
    this.descriptionAr = '',
    this.discountPercent = 0,
    this.serviceId = '',
    this.serviceName = '',
    this.serviceNameAr = '',
    this.streakLength = 0,
    this.repeat = true,
    this.currentStreak = 0,
    this.progressInCycle = 0,
    this.bookingsRemaining = 0,
    this.earnedCount = 0,
  });

  static bool get _isArabicLocale {
    try {
      final code = Get.locale?.languageCode ?? 'en';
      return code.toLowerCase().startsWith('ar');
    } catch (_) {
      return false;
    }
  }

  /// Service name in the app language, falling back to the other one.
  String get displayServiceName {
    final arabic = _isArabicLocale;
    if (arabic && serviceNameAr.trim().isNotEmpty) return serviceNameAr.trim();
    if (serviceName.trim().isNotEmpty) return serviceName.trim();
    return serviceNameAr.trim();
  }

  /// Campaign name in the app language, falling back to the other one.
  String get displayCampaignName {
    final arabic = _isArabicLocale;
    if (arabic && campaignNameAr.trim().isNotEmpty) return campaignNameAr.trim();
    if (campaignName.trim().isNotEmpty) return campaignName.trim();
    return campaignNameAr.trim();
  }

  /// Description in the app language, falling back to the other one.
  String get displayDescription {
    final arabic = _isArabicLocale;
    if (arabic && descriptionAr.trim().isNotEmpty) return descriptionAr.trim();
    if (description.trim().isNotEmpty) return description.trim();
    return descriptionAr.trim();
  }

  /// `50` → "50", `12.5` → "12.5".
  String get discountLabel => _formatPercent(discountPercent);

  /// 0.0 – 1.0, for the progress bar.
  double get progressFraction {
    if (streakLength <= 0) return 0;
    final value = progressInCycle / streakLength;
    return value.clamp(0.0, 1.0);
  }

  bool get hasProgress => currentStreak > 0;

  /// Show the home progress bar only when the customer already completed a
  /// booking of this service in the current cycle. At 0 bookings (a fresh
  /// campaign) and right after a reward was earned the cycle restarts at 0, so
  /// the bar disappears until the next booking of the same service.
  bool get shouldShowProgressBar => streakLength > 0 && progressInCycle > 0;

  /// The reward was already earned at least once from this campaign.
  bool get hasEarnedBefore => earnedCount > 0;

  /// The reward was just earned and the campaign keeps rewarding (the bar
  /// restarted at 0). Requires the run to still be alive, otherwise an old
  /// coupon from long ago would make the card say "earned" forever.
  bool get isStartingNewCycle =>
      repeat && hasEarnedBefore && currentStreak > 0 && progressInCycle == 0;

  factory RewardProgressModel.fromJson(Map<String, dynamic> json) {
    return RewardProgressModel(
      campaignId: json['campaign_id']?.toString() ?? '',
      campaignName: json['campaign_name']?.toString() ?? '',
      campaignNameAr: json['campaign_name_ar']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      descriptionAr: json['description_ar']?.toString() ?? '',
      discountPercent: _toDouble(json['discount_percent']),
      serviceId: json['service_id']?.toString() ?? '',
      serviceName: json['service_name']?.toString() ?? '',
      serviceNameAr: json['service_name_ar']?.toString() ?? '',
      streakLength: _toInt(json['streak_length']),
      repeat: json['streak_repeat'] != false,
      currentStreak: _toInt(json['current_streak']),
      progressInCycle: _toInt(json['progress_in_cycle']),
      bookingsRemaining: _toInt(json['bookings_remaining']),
      earnedCount: _toInt(json['earned_count']),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _formatPercent(double value) {
    final rounded = double.parse(value.toStringAsFixed(2));
    var text = rounded.toStringAsFixed(2);
    if (text.contains('.')) {
      text = text.replaceAll(RegExp(r'0+$'), '');
      text = text.replaceAll(RegExp(r'\.$'), '');
    }
    return text;
  }
}

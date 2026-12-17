import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:car_wash_customer_app/app/custome_widgets/reward_progress_card.dart';
import 'package:car_wash_customer_app/app/models/reward_progress_model.dart';
import 'package:car_wash_customer_app/app/theme/app_theme.dart';

/// Full details of a "book the same service N times in a row" reward.
///
/// Opens when the customer taps the reward pill on the home page: the pill is
/// too narrow to fit the description and the remaining-bookings message.
class RewardDetailsDialog extends StatelessWidget {
  final RewardProgressModel reward;

  const RewardDetailsDialog({super.key, required this.reward});

  static void show(RewardProgressModel reward) {
    Get.dialog<void>(
      RewardDetailsDialog(reward: reward),
      barrierDismissible: true,
    );
  }

  String get _title {
    final service = reward.displayServiceName.trim();
    return service.isNotEmpty ? service : reward.displayCampaignName;
  }

  /// `trParams` does not resolve placeholders with this localization setup, so
  /// the count is substituted explicitly (same approach as the refund labels).
  String get _remainingLabel {
    final remaining = reward.bookingsRemaining;

    if (reward.isStartingNewCycle) {
      return remaining == 1
          ? 'reward_progress_again_one'.tr
          : 'reward_progress_again_many'.tr.replaceAll(
                '{{count}}',
                '$remaining',
              );
    }

    return remaining == 1
        ? 'reward_progress_need_one'.tr
        : 'reward_progress_need_many'.tr.replaceAll('{{count}}', '$remaining');
  }

  @override
  Widget build(BuildContext context) {
    final description = reward.displayDescription;
    final campaign = reward.displayCampaignName;
    final done = reward.progressInCycle;
    final total = reward.streakLength;

    return Dialog(
      backgroundColor: AppColors.bgLight,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.rewardBrownSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.card_giftcard_rounded,
                      size: 24,
                      color: AppColors.rewardBrown,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.rewardText,
                          ),
                        ),
                        if (campaign.isNotEmpty && campaign != _title)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              campaign,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textLightGrayLight,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Get.back(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textLightGrayLight,
                      ),
                    ),
                  ),
                ],
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.rewardPillBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'reward_description_label'.tr,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textLightGrayLight,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.rewardSubText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      value: '${reward.discountLabel}%',
                      label: 'reward_discount_label'.tr,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      value: total > 0 ? '$done/$total' : '-',
                      label: 'reward_progress_label'.tr,
                    ),
                  ),
                  if (reward.earnedCount > 0) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        value: '${reward.earnedCount}\u00D7',
                        label: 'reward_earned_label'.tr,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              RewardSegments(
                done: done,
                total: total,
                expanded: true,
                height: 10,
                gap: 4,
                maxVisible: 12,
              ),
              const SizedBox(height: 8),
              Text(
                _remainingLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textLightGrayLight,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondaryLight,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'reward_got_it'.tr,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textWhiteLight,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.rewardPillBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.rewardText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textLightGrayLight,
            ),
          ),
        ],
      ),
    );
  }
}

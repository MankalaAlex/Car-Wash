import 'package:flutter/material.dart';
import 'package:car_wash_customer_app/app/custome_widgets/reward_details_dialog.dart';
import 'package:car_wash_customer_app/app/models/reward_progress_model.dart';
import 'package:car_wash_customer_app/app/theme/app_theme.dart';

/// One rounded segment per required booking: filled up to the current position.
///
/// Long streaks are squeezed into [maxVisible] segments so the bar never
/// overflows; the filled count is then scaled proportionally.
class RewardSegments extends StatelessWidget {
  final int done;
  final int total;

  /// Height of one segment (the radius follows it, so the bar stays a pill).
  final double height;

  /// Fixed width of a segment. Ignored when [expanded] is `true`.
  final double width;
  final double gap;

  /// When `true` the segments share the available width (used inside dialogs).
  final bool expanded;
  final int maxVisible;

  const RewardSegments({
    super.key,
    required this.done,
    required this.total,
    this.height = 8,
    this.width = 16,
    this.gap = 3,
    this.expanded = false,
    this.maxVisible = 8,
  });

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();

    final visible = total > maxVisible ? maxVisible : total;
    final filled = ((done.clamp(0, total) * visible) / total).round();

    return Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      children: List.generate(visible, (index) {
        final segment = Container(
          height: height,
          width: expanded ? null : width,
          decoration: BoxDecoration(
            color: index < filled
                ? AppColors.rewardGreen
                : AppColors.rewardGreenSoft,
            borderRadius: BorderRadius.circular(height),
          ),
        );
        final isLast = index == visible - 1;

        if (expanded) {
          return Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(end: isLast ? 0 : gap),
              child: segment,
            ),
          );
        }

        return Padding(
          padding: EdgeInsetsDirectional.only(end: isLast ? 0 : gap),
          child: segment,
        );
      }),
    );
  }
}

/// Compact "book the same service N times in a row" pill.
///
/// Shows the service, one segment per required booking, `done/total` and the
/// discount chip. Tapping it opens [RewardDetailsDialog] with the full reward
/// details (name, description, discount, progress).
class RewardProgressCard extends StatelessWidget {
  final RewardProgressModel reward;

  const RewardProgressCard({super.key, required this.reward});

  String get _serviceName => reward.displayServiceName.trim().isNotEmpty
      ? reward.displayServiceName
      : reward.displayCampaignName;

  @override
  Widget build(BuildContext context) {
    final done = reward.progressInCycle;
    final total = reward.streakLength;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.rewardPillBg,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () => RewardDetailsDialog.show(reward),
          child: Ink(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: AppColors.borderLightGrayLight),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.rewardBrownSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    size: 19,
                    color: AppColors.rewardBrown,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _serviceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.rewardText,
                    ),
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(width: 8),
                  RewardSegments(done: done, total: total),
                  const SizedBox(width: 8),
                  Text(
                    '$done/$total',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.rewardSubText,
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.rewardBrownSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${reward.discountLabel}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.rewardBrown,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

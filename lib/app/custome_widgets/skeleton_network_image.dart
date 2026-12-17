import 'package:flutter/material.dart';

import 'skeleton_box.dart';

/// A network image that shows the app skeleton while it downloads.
///
/// Plain [Image.network] renders an empty (white) box until the first frame is
/// decoded, which is what made advertisement, service and offer cards flash
/// blank after their section skeleton disappeared. This widget keeps the
/// shimmer visible until the artwork is actually on screen.
class SkeletonNetworkImage extends StatelessWidget {
  const SkeletonNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 16,
    this.errorBuilder,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// Corner radius of the placeholder. The loaded image itself is not clipped;
  /// wrap this widget in a [ClipRRect] when rounded corners are needed.
  final double radius;

  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;

        // The builder replaces [RawImage], so the placeholder has to carry the
        // same explicit size the image would otherwise take.
        return SizedBox(
          width: width,
          height: height,
          child: SkeletonBox(radius: radius),
        );
      },
    );
  }
}

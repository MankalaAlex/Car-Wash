import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SkeletonBox extends StatelessWidget {
  /// Box width. When `null` the box fills the available (bounded) width, which
  /// is what image placeholders need since they don't know their own size.
  final double? width;

  /// Box height. When `null` the box fills the available (bounded) height.
  final double? height;

  final double radius;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.grey,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

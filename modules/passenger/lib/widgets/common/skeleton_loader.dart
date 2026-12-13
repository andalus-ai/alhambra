import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// A shimmering placeholder block, the modern alternative to a bare
/// `CircularProgressIndicator` for list/card content that's about to load.
/// Hand-rolled with a single `AnimationController` sweep (no `shimmer`
/// package needed) — same "no unnecessary dependency" philosophy as the
/// rest of this project's animations.
class SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const SkeletonBox({super.key, this.width = double.infinity, required this.height, this.borderRadius});

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: const [AppColors.surfaceMuted, Color(0xFFE4E3F0), AppColors.surfaceMuted],
              stops: const [0.35, 0.5, 0.65],
              begin: Alignment(-1 + _controller.value * 3, 0),
              end: Alignment(0 + _controller.value * 3, 0),
            ).createShader(bounds);
          },
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: widget.borderRadius ?? BorderRadius.circular(10),
            ),
          ),
        );
      },
    );
  }
}

/// A ready-made skeleton for a list row shaped like the app's common
/// "avatar + two lines of text" pattern (device sessions, notifications,
/// trip history) — drop in while the real data loads.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SkeletonBox(width: 40, height: 40, borderRadius: BorderRadius.circular(12)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(height: 13, width: 140),
                const SizedBox(height: 8),
                SkeletonBox(height: 11, width: MediaQuery.of(context).size.width * 0.4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Convenience: N skeleton rows stacked, for a whole loading list.
class SkeletonList extends StatelessWidget {
  final int count;
  const SkeletonList({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (_) => const SkeletonListTile()),
    );
  }
}

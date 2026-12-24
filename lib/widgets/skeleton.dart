import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Sweeps a soft highlight across its child. The loader shapes inside are plain
/// [SkeletonBox] pieces, so one animation drives a whole card.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final shift = _controller.value * 2 - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(-1.0 + shift, 0),
            end: Alignment(1.0 + shift, 0),
            colors: const [Color(0xFF202020), Color(0xFF363636), Color(0xFF202020)],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// A single grey placeholder shape.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = 10, this.circle = false});

  final double? width;
  final double? height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: AppColors.surface2,
          shape: circle ? const CircleBorder() : Squircle.plain(radius),
        ),
      ),
    );
  }
}

/// Loader that matches the shape of one work post.
class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key, this.showImage = true});

  final bool showImage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: AppColors.surface1,
        shape: Squircle.of(22, borderWidth: 0),
      ),
      child: Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SkeletonBox(width: 44, height: 44, circle: true),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(height: 15, width: 132, radius: 7),
                      SizedBox(height: 7),
                      SkeletonBox(height: 12, width: 76, radius: 6),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const SkeletonBox(width: 62, height: 24, radius: 8),
              ],
            ),
            const SizedBox(height: 16),
            const SkeletonBox(height: 20, width: 230, radius: 8),
            const SizedBox(height: 10),
            const SkeletonBox(height: 13, radius: 6),
            const SizedBox(height: 7),
            const SkeletonBox(height: 13, width: 190, radius: 6),
            if (showImage) ...[
              const SizedBox(height: 14),
              const AspectRatio(
                aspectRatio: 16 / 9,
                child: SkeletonBox(radius: 16),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Scrollable loader for the feed.
class PostListSkeleton extends StatelessWidget {
  const PostListSkeleton({super.key, this.count = 3, this.showImages = true});

  final int count;
  final bool showImages;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
        return ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 8, side, 28),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, _) => PostCardSkeleton(showImage: showImages),
        );
      },
    );
  }
}

/// One loader row for search results or the chat list.
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key, this.avatarSize = 50});

  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: AppColors.surface1,
        shape: Squircle.of(Squircle.lg, borderWidth: 0),
      ),
      child: Shimmer(
        child: Row(
          children: [
            SkeletonBox(width: avatarSize, height: avatarSize, circle: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: SkeletonBox(height: 15, radius: 7)),
                      const SizedBox(width: 28),
                      const SkeletonBox(width: 42, height: 11, radius: 5),
                    ],
                  ),
                  const SizedBox(height: 9),
                  const SkeletonBox(height: 12, radius: 6),
                  const SizedBox(height: 7),
                  const SkeletonBox(height: 12, width: 150, radius: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TileListSkeleton extends StatelessWidget {
  const TileListSkeleton({super.key, this.count = 4, this.avatarSize = 50});

  final int count;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
        return ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 8, side, 28),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, _) => SkeletonTile(avatarSize: avatarSize),
        );
      },
    );
  }
}

/// Loader for one chat. Bubbles sit on the sides where real messages will be.
class ChatSkeleton extends StatelessWidget {
  const ChatSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 720) / 2).clamp(10.0, 400.0);
        final maxBubble = constraints.maxWidth * 0.62;
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 18, side, 14),
          child: Shimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SkeletonBox(width: 74, height: 24, radius: 8)),
                const SizedBox(height: 22),
                _bubble(constraints, false, maxBubble * 0.72, 54),
                _bubble(constraints, true, maxBubble, 54),
                _bubble(constraints, false, maxBubble * 0.86, 40),
                _bubble(constraints, true, maxBubble * 0.58, 40),
                _bubble(constraints, false, maxBubble * 0.64, 68),
                _bubble(constraints, true, maxBubble * 0.78, 40),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bubble(BoxConstraints constraints, bool mine, double width, double height) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: SkeletonBox(width: width, height: height, radius: 16),
      ),
    );
  }
}

/// Loader for a profile page: header card and two work posts.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 680) / 2).clamp(16.0, 400.0);
        return ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 10, side, 30),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: ShapeDecoration(
                color: AppColors.surface1,
                shape: Squircle.of(Squircle.xl, borderWidth: 0),
              ),
              child: Shimmer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SkeletonBox(width: 76, height: 76, circle: true),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              const SkeletonBox(height: 24, width: 180, radius: 8),
                              const SizedBox(height: 12),
                              Row(
                                children: const [
                                  SkeletonBox(width: 74, height: 24, radius: 8),
                                  SizedBox(width: 6),
                                  SkeletonBox(width: 82, height: 24, radius: 8),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const SkeletonBox(width: 112, height: 44, radius: 14),
                    const SizedBox(height: 22),
                    const SkeletonBox(width: 64, height: 11, radius: 5),
                    const SizedBox(height: 12),
                    const SkeletonBox(height: 14, radius: 6),
                    const SizedBox(height: 8),
                    const SkeletonBox(height: 14, radius: 6),
                    const SizedBox(height: 8),
                    const SkeletonBox(height: 14, width: 210, radius: 6),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SkeletonBox(width: 84, height: 22, radius: 8),
            const SizedBox(height: 14),
            const PostCardSkeleton(),
            const SizedBox(height: 14),
            const PostCardSkeleton(showImage: false),
          ],
        );
      },
    );
  }
}

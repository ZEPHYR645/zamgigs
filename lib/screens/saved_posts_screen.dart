import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/post_card.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';

/// Work posts the signed-in member saved to read again.
class SavedPostsScreen extends StatefulWidget {
  const SavedPostsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends State<SavedPostsScreen> {
  List<WorkPost> _posts = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.state.repo.fetchSavedPosts(widget.state.userId);
      if (!mounted) return;
      setState(() {
        _posts = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
              child: Row(
                children: [
                  HitSlop(
                    tooltip: 'Back',
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: AppColors.surface2,
                        shape: Squircle.of(Squircle.sm),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(child: Text('Saved posts', style: AppText.h1)),
                  HitSlop(
                    tooltip: 'Refresh saved posts',
                    onTap: _load,
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: AppColors.surface2,
                        shape: Squircle.of(Squircle.sm),
                      ),
                      child: const Icon(Icons.refresh_rounded, size: 20, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const PostListSkeleton();
    }
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              const BalancedText('Saved posts could not load', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              BalancedText(_error!, style: AppText.bodyMuted, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    }
    if (_posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bookmark_border_rounded, size: 44, color: AppColors.textTertiary),
              const SizedBox(height: 14),
              const BalancedText('No saved posts yet', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              const BalancedText(
                'Tap Save on a post in the feed. It shows here for later.',
                style: AppText.bodyMuted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(side, 10, side, 28),
          itemCount: _posts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            final post = _posts[index];
            return PostCard(
              key: ValueKey(post.id),
              post: post,
              state: widget.state,
              onChanged: (updated) {
                if (!mounted) return;
                setState(() => _posts = [..._posts]..[index] = updated);
              },
            );
          },
        );
      },
    );
  }
}

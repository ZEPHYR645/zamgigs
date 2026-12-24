import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/command_menu.dart';
import '../widgets/job_card.dart';
import '../widgets/post_card.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';

/// Home news feed: work posted by freelancers, with infinite scroll.
class FeedScreen extends StatefulWidget {
  const FeedScreen({
    super.key,
    required this.state,
    required this.version,
    required this.onPostWork,
    required this.onOpenProfile,
    required this.onOpenCommandMenu,
  });

  final AppState state;

  /// Changes when the user posts new work, to reload the feed.
  final int version;
  final VoidCallback onPostWork;
  final ValueChanged<Profile> onOpenProfile;
  final VoidCallback onOpenCommandMenu;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _scroll = ScrollController();
  final List<WorkPost> _posts = [];
  List<JobPost> _jobs = const [];
  bool _firstLoad = true;
  bool _validating = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _reload();
  }

  @override
  void didUpdateWidget(covariant FeedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version) {
      _reload();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final pos = _scroll.position;
    if (pos.pixels >= pos.maxScrollExtent - 600) {
      _loadMore();
    }
  }

  /// Stale-while-validate: the current list stays on screen and can be used
  /// while fresh work loads. A skeleton is shown only when there is no list yet.
  Future<void> _reload() async {
    final gen = ++_generation;
    final hasContent = _posts.isNotEmpty;
    setState(() {
      _error = null;
      _validating = true;
      _hasMore = true;
      _loadingMore = false;
      if (!hasContent) _firstLoad = true;
    });
    try {
      final page = await widget.state.repo.fetchPosts(from: 0, viewerId: widget.state.userId);
      if (!mounted || gen != _generation) return;
      var jobs = const <JobPost>[];
      if (widget.state.isFreelancer) {
        final category = widget.state.profile?.category.trim() ?? '';
        if (category.isNotEmpty) {
          try {
            jobs = await widget.state.repo.fetchJobPostsForCategory(category);
          } catch (_) {
            // Job posts are optional. The work feed still loads.
          }
        }
      }
      if (!mounted || gen != _generation) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(page);
        _jobs = jobs;
        _hasMore = page.length == Repo.pageSize;
        _firstLoad = false;
        _validating = false;
      });
      _fillViewport();
      _precache(page);
    } catch (e) {
      if (!mounted || gen != _generation) return;
      final hadContent = _posts.isNotEmpty;
      setState(() {
        _firstLoad = false;
        _validating = false;
        if (!hadContent) _error = friendlyError(e);
      });
      if (hadContent) {
        showErrorToast(context, 'Could not refresh the feed. Showing older work.');
      }
    }
  }

  /// Preloads the first visible photos before they scroll into view.
  void _precache(List<WorkPost> posts) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final post in posts.take(3)) {
        if (post.imageUrl.isEmpty) continue;
        precacheImage(NetworkImage(post.imageUrl), context, onError: (_, _) {});
      }
    });
  }

  /// If the first page does not fill the screen, load the next page.
  void _fillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      if (_hasMore && !_loadingMore && _scroll.position.maxScrollExtent <= 4) {
        _loadMore();
      }
    });
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _firstLoad || _validating || _error != null) return;
    final gen = _generation;
    setState(() => _loadingMore = true);
    try {
      final page = await widget.state.repo.fetchPosts(from: _posts.length, viewerId: widget.state.userId);
      if (!mounted || gen != _generation) return;
      final known = _posts.map((p) => p.id).toSet();
      setState(() {
        _posts.addAll(page.where((p) => !known.contains(p.id)));
        _hasMore = page.length == Repo.pageSize;
        _loadingMore = false;
      });
      _fillViewport();
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() => _loadingMore = false);
      showErrorToast(context, friendlyError(e));
    }
  }

  Future<void> _messageClient(JobPost job) async {
    try {
      final chat = await widget.state.repo.startConversation(widget.state.userId, job.clientId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(state: widget.state, conversation: chat, other: job.client),
        ),
      );
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstName = (widget.state.profile?.fullName ?? '').trim().split(' ').first;
    final hasContent = _posts.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Work feed', style: AppText.h1),
                    const SizedBox(height: 3),
                    Text(
                      firstName.isEmpty ? 'Fresh work from Zambian freelancers' : 'Hello $firstName — fresh work from Zambian freelancers',
                      style: AppText.small,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (widget.state.isFreelancer) ...[
                const SizedBox(width: 8),
                AppButton(
                  label: 'Post work',
                  icon: Icons.add_rounded,
                  expand: false,
                  onPressed: widget.onPostWork,
                ),
              ],
              const SizedBox(width: 6),
              CommandTrigger(onTap: widget.onOpenCommandMenu),
            ],
          ),
        ),
        ValidatingBar(active: _validating && hasContent),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    final compact = SettingsScope.of(context).compactFeed;
    if (_firstLoad) {
      return PostListSkeleton(showImages: !compact);
    }
    if (_error != null && _posts.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              const BalancedText('The feed could not load', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              BalancedText(_error!, style: AppText.bodyMuted, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _reload),
            ],
          ),
        ),
      );
    }
    if (_posts.isEmpty && _jobs.isEmpty) {
      return RefreshIndicator(
        color: AppColors.red,
        backgroundColor: AppColors.surface2,
        onRefresh: _reload,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_library_outlined, size: 44, color: AppColors.textTertiary),
                      const SizedBox(height: 14),
                      const BalancedText('No work posted yet', style: AppText.h2, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      BalancedText(
                        widget.state.isFreelancer
                            ? 'Be the first. Share something you made or can do.'
                            : 'When freelancers post their work, it shows up here.',
                        style: AppText.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                      if (widget.state.isFreelancer) ...[
                        const SizedBox(height: 18),
                        AppButton(label: 'Post your first work', icon: Icons.add_rounded, expand: false, onPressed: widget.onPostWork),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final category = widget.state.profile?.category.trim() ?? '';
    final hasJobs = _jobs.isNotEmpty && widget.state.isFreelancer;
    final jobHeaderCount = hasJobs ? _jobs.length + 1 : 0;
    return RefreshIndicator(
      color: AppColors.red,
      backgroundColor: AppColors.surface2,
      onRefresh: _reload,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
          return ListView.separated(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(side, 8, side, 28),
            itemCount: jobHeaderCount + _posts.length + (_loadingMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              if (index < jobHeaderCount) {
                if (index == 0) {
                  return _JobSectionHeader(category: category, count: _jobs.length);
                }
                final job = _jobs[index - 1];
                return JobPostCard(
                  key: ValueKey(job.id),
                  job: job,
                  onMessage: () => _messageClient(job),
                );
              }
              final postIndex = index - jobHeaderCount;
              if (postIndex >= _posts.length) {
                return PostCardSkeleton(showImage: !compact);
              }
              final post = _posts[postIndex];
              final author = post.author;
              return PostCard(
                key: ValueKey(post.id),
                post: post,
                state: widget.state,
                onAuthorTap: author == null
                    ? null
                    : () => widget.onOpenProfile(author),
                onChanged: (updated) {
                  if (!mounted) return;
                  setState(() => _posts[postIndex] = updated);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _JobSectionHeader extends StatelessWidget {
  const _JobSectionHeader({required this.category, required this.count});

  final String category;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 2, right: 2),
      child: Row(
        children: [
          const Icon(Icons.work_outline_rounded, size: 19, color: AppColors.blue),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'Jobs for $category',
              style: AppText.h2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text('$count', style: AppText.small),
        ],
      ),
    );
  }
}

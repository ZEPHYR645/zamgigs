import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../state/settings.dart';
import '../theme.dart';
import 'comments_sheet.dart';
import 'ui.dart';

/// One piece of work in the home feed, with like, comment, share and save.
class PostCard extends StatefulWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onAuthorTap,
    this.state,
    this.onChanged,
  });

  final WorkPost post;
  final VoidCallback? onAuthorTap;

  /// Signed-in state, used for like, comment and save. When null those actions
  /// are shown but do nothing.
  final AppState? state;

  /// Called with the updated post after a like, comment or save.
  final ValueChanged<WorkPost>? onChanged;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late bool _liked;
  late bool _saved;
  late int _likeCount;
  late int _commentCount;
  bool _busyLike = false;
  bool _busySave = false;

  @override
  void initState() {
    super.initState();
    _syncFromPost();
  }

  @override
  void didUpdateWidget(covariant PostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final p = widget.post;
    if (oldWidget.post.id != p.id ||
        oldWidget.post.likeCount != p.likeCount ||
        oldWidget.post.commentCount != p.commentCount ||
        oldWidget.post.likedByMe != p.likedByMe ||
        oldWidget.post.savedByMe != p.savedByMe) {
      _syncFromPost();
    }
  }

  void _syncFromPost() {
    final p = widget.post;
    _liked = p.likedByMe;
    _saved = p.savedByMe;
    _likeCount = p.likeCount;
    _commentCount = p.commentCount;
  }

  WorkPost _current() => widget.post.copyWith(
        likedByMe: _liked,
        savedByMe: _saved,
        likeCount: _likeCount,
        commentCount: _commentCount,
      );

  Future<void> _toggleLike() async {
    final state = widget.state;
    if (state == null || _busyLike) return;
    final next = !_liked;
    final previousCount = _likeCount;
    setState(() {
      _liked = next;
      _likeCount = (_likeCount + (next ? 1 : -1)).clamp(0, 1 << 30);
      _busyLike = true;
    });
    widget.onChanged?.call(_current());
    try {
      await state.repo.setPostLike(widget.post.id, state.userId, next);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _liked = !next;
        _likeCount = previousCount;
      });
      widget.onChanged?.call(_current());
      showErrorToast(context, 'Could not update your like. Try again.');
    } finally {
      if (mounted) setState(() => _busyLike = false);
    }
  }

  Future<void> _toggleSave() async {
    if (widget.state == null || _busySave) return;
    await _applySave(!_saved, announce: true);
  }

  Future<void> _applySave(bool next, {required bool announce}) async {
    final state = widget.state;
    if (state == null) return;
    final previous = _saved;
    setState(() {
      _saved = next;
      _busySave = true;
    });
    widget.onChanged?.call(_current());
    try {
      await state.repo.setPostSaved(state.userId, widget.post.id, next);
      if (!mounted) return;
      if (announce) {
        showUndoToast(
          context,
          message: next ? 'Post saved to your list.' : 'Post removed from your saved list.',
          onUndo: () async {
            await _applySave(previous, announce: false);
          },
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saved = previous);
      widget.onChanged?.call(_current());
      showErrorToast(context, 'Could not update your saved posts. Try again.');
    } finally {
      if (mounted) setState(() => _busySave = false);
    }
  }

  Future<void> _share() async {
    final link = 'https://zamgigs.app/post/${widget.post.id}';
    final text = widget.post.title.isEmpty ? link : '${widget.post.title}\n$link';
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) showInfoToast(context, 'Link copied. Share it with anyone.');
    } catch (_) {
      if (mounted) showErrorToast(context, 'Could not copy the link.');
    }
  }

  Future<void> _openComments() async {
    final state = widget.state;
    if (state == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentsSheet(
        state: state,
        post: widget.post,
        onCountChanged: (count) {
          if (!mounted) return;
          setState(() => _commentCount = count);
          widget.onChanged?.call(_current());
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final author = post.author;
    final name = (author?.fullName.isNotEmpty ?? false) ? author!.fullName : 'ZamGigs member';
    final category = post.category.isNotEmpty ? post.category : (author?.category ?? '');
    final showImage = post.imageUrl.isNotEmpty && !SettingsScope.of(context).compactFeed;

    return SquircleBox(
      color: AppColors.surface1,
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: widget.onAuthorTap,
                behavior: HitTestBehavior.opaque,
                child: UserAvatar(name: name, url: author?.avatarUrl ?? '', size: 44),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: widget.onAuthorTap,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(timeAgo(post.createdAt), style: AppText.small),
                    ],
                  ),
                ),
              ),
              if (category.isNotEmpty) ...[
                const SizedBox(width: 8),
                CategoryBadge(label: category, dense: true),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            post.title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.2,
              letterSpacing: -0.25,
              fontFeatures: AppText.tnum,
            ),
          ),
          if (post.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(post.description, style: AppText.bodyMuted, maxLines: 6, overflow: TextOverflow.ellipsis),
          ],
          if (showImage) ...[
            const SizedBox(height: 14),
            AspectRatio(
              aspectRatio: 16 / 9,
              child: SquircleImage(
                url: post.imageUrl,
                blurHash: post.imageBlurhash,
                radius: 16,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ],
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  label: 'Like',
                  count: _likeCount,
                  active: _liked,
                  activeColor: AppColors.red,
                  onTap: widget.state == null ? null : _toggleLike,
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: Icons.mode_comment_outlined,
                  label: 'Comment',
                  count: _commentCount,
                  onTap: widget.state == null ? null : _openComments,
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: Icons.ios_share_rounded,
                  label: 'Share',
                  onTap: _share,
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  label: _saved ? 'Saved' : 'Save',
                  active: _saved,
                  activeColor: AppColors.teal,
                  onTap: widget.state == null ? null : _toggleSave,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    this.count,
    this.active = false,
    this.activeColor = AppColors.red,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int? count;
  final bool active;
  final Color activeColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? activeColor : AppColors.textSecondary;
    final showCount = count != null && count! > 0;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: showCount ? '$label, ${count!}' : label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.all(Radius.circular(Squircle.md)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 19, color: onTap == null && !active ? AppColors.textTertiary : color),
                  if (showCount) ...[
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        '$count',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: color,
                          fontFeatures: AppText.tnum,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

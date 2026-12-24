import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';

/// Bottom sheet with the comments of one work post and a box to add one.
class CommentsSheet extends StatefulWidget {
  const CommentsSheet({
    super.key,
    required this.state,
    required this.post,
    this.onCountChanged,
  });

  final AppState state;
  final WorkPost post;
  final ValueChanged<int>? onCountChanged;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  List<PostComment> _comments = const [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.state.repo.fetchComments(widget.post.id);
      if (!mounted) return;
      setState(() {
        _comments = list;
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

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final saved = await widget.state.repo.addComment(
        postId: widget.post.id,
        authorId: widget.state.userId,
        body: text,
      );
      if (!mounted) return;
      _input.clear();
      setState(() {
        _comments = [..._comments, saved];
        _sending = false;
      });
      widget.onCountChanged?.call(_comments.length);
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showErrorToast(context, 'Comment not sent. Try again.');
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: AppMotion.standard,
        curve: AppMotion.enter,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = ((media.size.height - media.viewInsets.bottom) * 0.75).clamp(260.0, 720.0);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Material(
        color: AppColors.surface1,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Squircle.xl)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: height,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _comments.isEmpty ? 'Comments' : 'Comments (${_comments.length})',
                          style: AppText.h2,
                        ),
                      ),
                      HitSlop(
                        tooltip: 'Close comments',
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: ShapeDecoration(
                            color: AppColors.surface2,
                            shape: Squircle.of(Squircle.sm),
                          ),
                          child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(child: _buildList()),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _input,
                          focusNode: _focus,
                          hint: 'Write a comment...',
                          maxLines: 3,
                          minLines: 1,
                          maxLength: 1000,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SendCommentButton(
                        enabled: _input.text.trim().isNotEmpty && !_sending,
                        sending: _sending,
                        onTap: _send,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const TileListSkeleton(count: 3, avatarSize: 36);
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.textTertiary),
              const SizedBox(height: 10),
              const BalancedText('Comments could not load', style: AppText.h3, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              BalancedText(_error!, style: AppText.small, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    }
    if (_comments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mode_comment_outlined, size: 38, color: AppColors.textTertiary),
              const SizedBox(height: 10),
              const BalancedText('No comments yet', style: AppText.h3, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              const BalancedText(
                'Ask a question or say something kind about this work.',
                style: AppText.bodyMuted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      itemCount: _comments.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final c = _comments[index];
        final name = (c.author?.fullName.isNotEmpty ?? false) ? c.author!.fullName : 'ZamGigs member';
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserAvatar(name: name, url: c.author?.avatarUrl ?? '', size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(name, style: AppText.h3.copyWith(fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Text(timeAgo(c.createdAt), style: AppText.small),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(c.body, style: AppText.body.copyWith(fontSize: 14)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SendCommentButton extends StatelessWidget {
  const _SendCommentButton({required this.enabled, required this.sending, required this.onTap});

  final bool enabled;
  final bool sending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: 'Send comment',
        child: Material(
          color: AppColors.red,
          shape: Squircle.of(Squircle.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                      )
                    : const Icon(Icons.send_rounded, size: 19, color: AppColors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

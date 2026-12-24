import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/post_card.dart';
import '../widgets/referrals_section.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';

/// Public page of a freelancer: details, portfolio link and their posted work.
class FreelancerProfileScreen extends StatefulWidget {
  const FreelancerProfileScreen({super.key, required this.state, required this.freelancerId});

  final AppState state;
  final String freelancerId;

  @override
  State<FreelancerProfileScreen> createState() => _FreelancerProfileScreenState();
}

class _FreelancerProfileScreenState extends State<FreelancerProfileScreen> {
  Profile? _profile;
  List<WorkPost> _posts = [];
  bool _loading = true;
  bool _validating = false;
  bool _startingChat = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Stale-while-validate: when the page already has details, a refresh keeps
  /// them on screen while fresh details and work load.
  Future<void> _load() async {
    final gen = ++_generation;
    final hasContent = _profile != null;
    setState(() {
      _loading = !hasContent;
      _validating = hasContent;
      _error = null;
    });
    try {
      final repo = widget.state.repo;
      final profile = await repo.fetchProfile(widget.freelancerId);
      final posts = await repo.fetchPostsByAuthor(widget.freelancerId, viewerId: widget.state.userId);
      if (!mounted || gen != _generation) return;
      setState(() {
        _profile = profile;
        _posts = posts;
        _loading = false;
        _validating = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      final message = friendlyError(e);
      final keepContent = _profile != null;
      setState(() {
        _loading = false;
        _validating = false;
        if (!keepContent) _error = message;
      });
      if (keepContent) {
        showErrorToast(context, 'Could not refresh this profile. Showing older details.');
      }
    }
  }

  Future<void> _startChat(Profile p) async {
    if (_startingChat) return;
    setState(() => _startingChat = true);
    try {
      final chat = await widget.state.repo.startConversation(widget.state.userId, p.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(state: widget.state, conversation: chat, other: p),
        ),
      );
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _startingChat = false);
    }
  }

  Future<void> _openPortfolio(String raw) async {
    var url = raw.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    final uri = Uri.tryParse(url);
    if (uri == null) {
      showErrorToast(context, 'That portfolio link is not valid.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) showErrorToast(context, 'Could not open the link.');
    } catch (_) {
      if (mounted) showErrorToast(context, 'Could not open the link.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
              child: Row(
                children: [
                  _BackButton(onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 6),
                  const BrandWordmark(size: 20),
                ],
              ),
            ),
            ValidatingBar(active: _validating),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const ProfileSkeleton();
    }
    if (_error != null || _profile == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_off_outlined, size: 42, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              BalancedText(
                _error ?? 'This freelancer does not exist.',
                style: AppText.bodyMuted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _load),
            ],
          ),
        ),
      );
    }

    final p = _profile!;
    final name = p.fullName.isEmpty ? 'ZamGigs member' : p.fullName;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 680) / 2).clamp(16.0, 400.0);
        return ListView(
          padding: EdgeInsets.fromLTRB(side, 10, side, 30),
          children: [
            SquircleBox(
              radius: Squircle.xl,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UserAvatar(name: name, url: p.avatarUrl, size: 76),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            BalancedText(name, style: AppText.h1),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                const CategoryBadge(label: 'Freelancer', color: AppColors.violet, dense: true),
                                if (p.category.isNotEmpty) CategoryBadge(label: p.category, color: AppColors.teal, dense: true),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (p.id != widget.state.userId) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppButton(
                        label: _startingChat ? 'Opening chat...' : 'Message',
                        icon: Icons.chat_bubble_outline_rounded,
                        loading: _startingChat,
                        expand: false,
                        onPressed: () => _startChat(p),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Text('ABOUT', style: AppText.label),
                  const SizedBox(height: 7),
                  Text(
                    p.bio.isNotEmpty ? p.bio : 'This freelancer has not written a bio yet.',
                    style: p.bio.isNotEmpty
                        ? AppText.body
                        : AppText.bodyMuted.copyWith(fontStyle: FontStyle.italic),
                  ),
                  if (p.portfolioUrl.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text('PORTFOLIO', style: AppText.label),
                    const SizedBox(height: 7),
                    Material(
                      color: AppColors.teal.withValues(alpha: 0.12),
                      shape: Squircle.of(Squircle.md, borderColor: AppColors.teal.withValues(alpha: 0.4)),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _openPortfolio(p.portfolioUrl),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              const Icon(Icons.link_rounded, size: 18, color: AppColors.teal),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  p.portfolioUrl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.teal,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    decoration: TextDecoration.underline,
                                    decorationColor: AppColors.teal,
                                  ),
                                ),
                              ),
                              const Icon(Icons.open_in_new_rounded, size: 16, color: AppColors.teal),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text('Work', style: AppText.h2),
                const SizedBox(width: 8),
                Text('${_posts.length}', style: AppText.small),
              ],
            ),
            const SizedBox(height: 12),
            if (_posts.isEmpty)
              SquircleBox(
                color: AppColors.surface1,
                radius: 20,
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    const Icon(Icons.photo_library_outlined, color: AppColors.textTertiary),
                    const SizedBox(width: 12),
                    Expanded(child: Text('$name has not posted any work yet.', style: AppText.bodyMuted)),
                  ],
                ),
              )
            else
              for (var i = 0; i < _posts.length; i++) ...[
                PostCard(
                  key: ValueKey(_posts[i].id),
                  post: _posts[i],
                  state: widget.state,
                  onChanged: (updated) {
                    if (!mounted) return;
                    setState(() => _posts = [..._posts]..[i] = updated);
                  },
                ),
                const SizedBox(height: 14),
              ],
            const SizedBox(height: 24),
            ReferralsSection(
              state: widget.state,
              freelancerId: p.id,
              canRefer: widget.state.profile?.isClient ?? false,
            ),
          ],
        );
      },
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HitSlop(
      tooltip: 'Back',
      onTap: onTap,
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
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/command_menu.dart';
import '../widgets/referrals_section.dart';
import '../widgets/ui.dart';
import 'saved_posts_screen.dart';
import 'settings_screen.dart';

/// Own profile: view and change details, category, links and profile picture.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.state, this.heroAvatar = false});

  final AppState state;

  /// True while this tab is visible, so the avatar can fly to Settings.
  final bool heroAvatar;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _category = TextEditingController();
  final _portfolio = TextEditingController();
  bool _editing = false;
  bool _saving = false;
  bool _savingAvatar = false;

  @override
  void initState() {
    super.initState();
    _fillControllers();
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _category.dispose();
    _portfolio.dispose();
    super.dispose();
  }

  void _fillControllers() {
    final p = widget.state.profile;
    _name.text = p?.fullName ?? '';
    _bio.text = p?.bio ?? '';
    _category.text = p?.category ?? '';
    _portfolio.text = p?.portfolioUrl ?? '';
  }

  void _startEdit() {
    _fillControllers();
    setState(() => _editing = true);
  }

  void _cancelEdit() {
    FocusScope.of(context).unfocus();
    setState(() => _editing = false);
  }

  Future<void> _pickAvatar() async {
    if (_savingAvatar) return;
    try {
      final picked = await pickImageFile(maxWidth: 700);
      if (picked == null || !mounted) return;
      final previousUrl = widget.state.profile?.avatarUrl ?? '';
      setState(() => _savingAvatar = true);
      await widget.state.saveAvatar(picked.bytes, picked.contentType);
      if (mounted) {
        showUndoToast(
          context,
          message: 'Profile picture updated.',
          onUndo: () async {
            try {
              await widget.state.restoreAvatar(previousUrl);
            } catch (e) {
              if (mounted) showErrorToast(context, friendlyError(e));
            }
          },
        );
      }
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _savingAvatar = false);
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      showErrorToast(context, 'Please enter your full name.');
      return;
    }
    final portfolio = _portfolio.text.trim();
    if (portfolio.isNotEmpty && !RegExp(r'^(https?://)?[\w.-]+\.[a-zA-Z]{2,}').hasMatch(portfolio)) {
      showErrorToast(context, 'Portfolio link looks wrong. Example: https://yourname.com');
      return;
    }
    final old = widget.state.profile;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.state.saveDetails(
        fullName: name,
        bio: _bio.text,
        category: _category.text,
        portfolioUrl: portfolio,
      );
      if (!mounted) return;
      setState(() => _editing = false);
      showUndoToast(
        context,
        message: 'Profile saved.',
        onUndo: () async {
          try {
            await widget.state.saveDetails(
              fullName: old?.fullName ?? '',
              bio: old?.bio ?? '',
              category: old?.category ?? '',
              portfolioUrl: old?.portfolioUrl ?? '',
            );
            if (mounted) {
              _fillControllers();
              setState(() {});
            }
          } catch (e) {
            if (mounted) showErrorToast(context, friendlyError(e));
          }
        },
      );
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SettingsScreen(state: widget.state)),
    );
  }

  void _openSaved() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SavedPostsScreen(state: widget.state)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final p = state.profile;
    final isFreelancer = state.isFreelancer;
    final name = (p?.fullName.isNotEmpty ?? false) ? p!.fullName : 'Your profile';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Row(
            children: [
              const Expanded(child: Text('Profile', style: AppText.h1)),
              if (!_editing) ...[
                HitSlop(
                  tooltip: 'Saved posts',
                  onTap: _openSaved,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: AppColors.surface2,
                      shape: Squircle.of(Squircle.sm),
                    ),
                    child: const Icon(Icons.bookmark_border_rounded, size: 20, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 4),
                HitSlop(
                  tooltip: 'Settings ($appShortcutModifier ,)',
                  onTap: _openSettings,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: AppColors.surface2,
                      shape: Squircle.of(Squircle.sm),
                    ),
                    child: const Icon(Icons.settings_outlined, size: 20, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 4),
                AppButton(
                  label: 'Edit profile',
                  icon: Icons.edit_outlined,
                  expand: false,
                  onPressed: _startEdit,
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
              return ListView(
                padding: EdgeInsets.fromLTRB(side, 6, side, 30),
                children: [
                  SquircleBox(
                    radius: Squircle.xl,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(name, isFreelancer, p?.avatarUrl ?? '', p?.category ?? '',
                            p?.role ?? 'client'),
                        const SizedBox(height: 22),
                        const Divider(height: 1),
                        const SizedBox(height: 20),
                        if (_editing) _buildEditForm(isFreelancer) else _buildDetails(p, isFreelancer),
                      ],
                    ),
                  ),
                  if (isFreelancer) ...[
                    const SizedBox(height: 22),
                    ReferralsSection(state: state, freelancerId: state.userId),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(String name, bool isFreelancer, String avatarUrl, String category, String role) {
    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            if (widget.heroAvatar)
              Hero(
                tag: 'my-avatar',
                child: UserAvatar(name: name, url: avatarUrl, size: 88),
              )
            else
              UserAvatar(name: name, url: avatarUrl, size: 88),
            if (_savingAvatar)
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(color: Color(0xAA0A0A0A), shape: BoxShape.circle),
                  child: const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.red),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: HitSlop(
                tooltip: 'Change profile picture',
                onTap: _savingAvatar ? null : _pickAvatar,
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: AppColors.red,
                    shape: Squircle.of(Squircle.sm),
                  ),
                  child: const Icon(Icons.photo_camera_outlined, size: 17, color: AppColors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BalancedText(name, style: AppText.h1, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  CategoryBadge(
                    label: isFreelancer ? 'Freelancer' : 'Client',
                    color: isFreelancer ? AppColors.violet : AppColors.blue,
                    dense: true,
                  ),
                  if (isFreelancer && category.isNotEmpty) CategoryBadge(label: category, color: AppColors.teal, dense: true),
                ],
              ),
              const SizedBox(height: 6),
              Text(widget.state.email, style: AppText.small, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetails(Profile? profile, bool isFreelancer) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('ABOUT', style: AppText.label),
        const SizedBox(height: 7),
        Text(
          (profile?.bio.isNotEmpty ?? false) ? profile!.bio : 'No bio yet. Tell clients who you are and what you do.',
          style: (profile?.bio.isNotEmpty ?? false)
              ? AppText.body
              : AppText.bodyMuted.copyWith(fontStyle: FontStyle.italic),
        ),
        if (isFreelancer) ...[
          const SizedBox(height: 20),
          const Text('CATEGORY', style: AppText.label),
          const SizedBox(height: 8),
          if ((profile?.category.isNotEmpty ?? false))
            CategoryBadge(label: profile!.category, color: AppColors.teal)
          else
            const Text('No category picked yet. Tap Edit profile to choose one.', style: AppText.bodyMuted),
        ],
        const SizedBox(height: 20),
        const Text('PORTFOLIO LINK', style: AppText.label),
        const SizedBox(height: 7),
        Text(
          (profile?.portfolioUrl.isNotEmpty ?? false) ? profile!.portfolioUrl : 'No link added yet.',
          style: (profile?.portfolioUrl.isNotEmpty ?? false)
              ? AppText.body.copyWith(color: AppColors.teal, fontWeight: FontWeight.w600)
              : AppText.bodyMuted.copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 22),
        SquircleBox(
          color: AppColors.surface2,
          radius: Squircle.md,
          borderWidth: 0,
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              const Icon(Icons.tips_and_updates_outlined, size: 18, color: AppColors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isFreelancer
                      ? 'Tap the camera on your picture to change it. Tap Edit profile to change your details or category.'
                      : 'Tap the camera on your picture to change it. Tap Edit profile to change your name, bio or portfolio link.',
                  style: AppText.small.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditForm(bool isFreelancer) {
    final categories = widget.state.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _name,
          label: 'Full name',
          hint: 'e.g. Chanda Mwale',
          prefixIcon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _bio,
          label: isFreelancer ? 'About you and what you do' : 'About you',
          hint: isFreelancer
              ? 'e.g. I build websites and fix laptops in Lusaka. 3 years of experience.'
              : 'e.g. I run a small bakery and hire designers for labels.',
          maxLines: 5,
          minLines: 4,
          maxLength: 800,
        ),
        if (isFreelancer) ...[
          const SizedBox(height: 16),
          AppTextField(
            controller: _category,
            label: 'Your category',
            hint: 'Pick one below or type your own',
            prefixIcon: Icons.category_outlined,
            maxLength: 40,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          if (categories.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in categories)
                  AppChip(
                    label: cat,
                    selected: _category.text.trim().toLowerCase() == cat.toLowerCase(),
                    color: AppColors.tealDeep,
                    onTap: () => setState(() => _category.text = cat),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Text(
            _category.text.trim().isEmpty
                ? 'Choose a category above, or type a new one. A new category is added to the list for everyone.'
                : 'Clients will find you under "${_category.text.trim()}".',
            style: AppText.small,
          ),
        ],
        const SizedBox(height: 16),
        AppTextField(
          controller: _portfolio,
          label: 'Portfolio link',
          hint: 'https://yourportfolio.com',
          prefixIcon: Icons.link_rounded,
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: _saving ? 'Saving...' : 'Save changes',
                icon: Icons.check_rounded,
                loading: _saving,
                onPressed: _save,
              ),
            ),
            const SizedBox(width: 12),
            AppButton(
              label: 'Cancel',
              kind: AppButtonKind.secondary,
              expand: false,
              onPressed: _saving ? null : _cancelEdit,
            ),
          ],
        ),
      ],
    );
  }
}

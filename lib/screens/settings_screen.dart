import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../state/app_state.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/command_menu.dart';
import '../widgets/ui.dart';

/// Settings page: text size, feed style, start tab and account actions.
/// Each change applies at once and offers Undo in the toast below.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  Future<void> _signOut(BuildContext context) async {
    try {
      await state.db.auth.signOut();
      if (context.mounted) Navigator.of(context).pop();
    } catch (e) {
      if (context.mounted) showErrorToast(context, friendlyError(e));
    }
  }

  Future<void> _setTextScale(BuildContext context, AppSettings settings, double value, String label) async {
    final old = settings.textScale;
    await settings.setTextScale(value);
    if (!context.mounted) return;
    showUndoToast(
      context,
      message: 'Text size set to $label.',
      onUndo: () async {
        try {
          await settings.setTextScale(old);
        } catch (_) {
          if (context.mounted) showErrorToast(context, 'Could not undo that change.');
        }
      },
    );
  }

  Future<void> _setCompactFeed(BuildContext context, AppSettings settings, bool value) async {
    final old = settings.compactFeed;
    await settings.setCompactFeed(value);
    if (!context.mounted) return;
    showUndoToast(
      context,
      message: value ? 'Compact feed is on.' : 'Compact feed is off.',
      onUndo: () async {
        try {
          await settings.setCompactFeed(old);
        } catch (_) {
          if (context.mounted) showErrorToast(context, 'Could not undo that change.');
        }
      },
    );
  }

  Future<void> _setStartTab(BuildContext context, AppSettings settings, String value) async {
    final old = settings.startTab;
    await settings.setStartTab(value);
    if (!context.mounted) return;
    showUndoToast(
      context,
      message: 'App will open on $value.',
      onUndo: () async {
        try {
          await settings.setStartTab(old);
        } catch (_) {
          if (context.mounted) showErrorToast(context, 'Could not undo that change.');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final profile = state.profile;
    final avatarName = (profile?.fullName.isNotEmpty ?? false) ? profile!.fullName : 'ZamGigs member';
    final mod = appShortcutModifier;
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
                  const Expanded(child: Text('Settings', style: AppText.h1)),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
                  return ListView(
                    padding: EdgeInsets.fromLTRB(side, 10, side, 30),
                    children: [
                      const _SectionTitle('Appearance'),
                      SquircleBox(
                        radius: Squircle.xl,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Text size', style: AppText.h3),
                            const SizedBox(height: 4),
                            const Text('Makes all words in the app bigger or smaller.', style: AppText.small),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final option in const [
                                  ('Small', 0.9),
                                  ('Normal', 1.0),
                                  ('Large', 1.15),
                                  ('Extra large', 1.3),
                                ])
                                  AppChip(
                                    label: option.$1,
                                    selected: (settings.textScale - option.$2).abs() < 0.01,
                                    onTap: () => _setTextScale(context, settings, option.$2, option.$1),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SquircleBox(
                              color: AppColors.surface2,
                              radius: Squircle.md,
                              borderWidth: 0,
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                'Example: Clients can find you on ZamGigs.',
                                style: AppText.body.copyWith(color: AppColors.textSecondary),
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Divider(height: 1),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Compact feed', style: AppText.h3),
                                      SizedBox(height: 3),
                                      Text('Hide photos in the work feed to save data.', style: AppText.small),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _RedSwitch(
                                  value: settings.compactFeed,
                                  onChanged: (value) => _setCompactFeed(context, settings, value),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const _SectionTitle('When the app opens'),
                      SquircleBox(
                        radius: Squircle.xl,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text('Start on', style: AppText.h3),
                            const SizedBox(height: 4),
                            const Text('Pick the page you see first.', style: AppText.small),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final tab in AppSettings.startTabs)
                                  AppChip(
                                    label: tab,
                                    selected: settings.startTab == tab,
                                    onTap: () => _setStartTab(context, settings, tab),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const _SectionTitle('Keyboard shortcuts'),
                      SquircleBox(
                        radius: Squircle.xl,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            _ShortcutRow(keys: [mod, 'K'], label: 'Open quick jump'),
                            const Divider(height: 22),
                            _ShortcutRow(keys: [mod, '1–5'], label: 'Switch tabs'),
                            const Divider(height: 22),
                            _ShortcutRow(keys: [mod, ','], label: 'Open Settings'),
                          ],
                        ),
                      ),
                      const _SectionTitle('Account'),
                      SquircleBox(
                        radius: Squircle.xl,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Hero(
                                  tag: 'my-avatar',
                                  child: UserAvatar(
                                    name: avatarName,
                                    url: profile?.avatarUrl ?? '',
                                    size: 46,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Signed in as', style: AppText.label),
                                      const SizedBox(height: 5),
                                      Text(state.email, style: AppText.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              state.isFreelancer
                                  ? 'Freelancer account. You can post work, see jobs in your category, refer clients and chat.'
                                  : 'Client account. You can find freelancers, post jobs, refer clients and chat.',
                              style: AppText.small,
                            ),
                            const SizedBox(height: 16),
                            AppButton(
                              label: 'Sign out',
                              kind: AppButtonKind.secondary,
                              icon: Icons.logout_rounded,
                              onPressed: () => _signOut(context),
                            ),
                          ],
                        ),
                      ),
                      const _SectionTitle('About'),
                      SquircleBox(
                        radius: Squircle.xl,
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            const BrandMark(size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('ZamGigs', style: AppText.h3),
                                  const SizedBox(height: 2),
                                  Text('Version 1.0.0 · Work and talent, all across Zambia.', style: AppText.small),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(label.toUpperCase(), style: AppText.label),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.keys, required this.label});

  final List<String> keys;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppText.bodyMuted.copyWith(color: AppColors.textPrimary))),
        const SizedBox(width: 10),
        ShortcutHint(keys: keys),
      ],
    );
  }
}

class _RedSwitch extends StatelessWidget {
  const _RedSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.white : AppColors.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? AppColors.red : AppColors.surface4,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    );
  }
}

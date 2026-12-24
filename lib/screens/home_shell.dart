import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../state/app_state.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/command_menu.dart';
import '../widgets/ui.dart';
import 'create_job_screen.dart';
import 'create_post_screen.dart';
import 'feed_screen.dart';
import 'freelancer_profile_screen.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class _NavEntry {
  const _NavEntry(this.label, this.icon, this.activeIcon, {this.badge = 0});

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badge;
}

/// App frame: bottom bar on phones, side rail on wide screens (web and tablets).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  int _feedVersion = 0;
  bool _startApplied = false;
  final _postKey = GlobalKey<CreatePostScreenState>();

  bool get _isFreelancer => widget.state.isFreelancer;

  List<_NavEntry> get _entries => [
        const _NavEntry('Feed', Icons.home_outlined, Icons.home_rounded),
        const _NavEntry('Search', Icons.search_outlined, Icons.search_rounded),
        _NavEntry('Messages', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded,
            badge: widget.state.unreadCount),
        if (_isFreelancer)
          const _NavEntry('Post', Icons.add_box_outlined, Icons.add_box_rounded)
        else
          const _NavEntry('Post job', Icons.work_outline_rounded, Icons.work_rounded),
        const _NavEntry('Profile', Icons.person_outline_rounded, Icons.person_rounded),
      ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startApplied) return;
    _startApplied = true;
    final tab = SettingsScope.of(context).startTab;
    final start = _entries.indexWhere((e) => e.label == tab);
    if (start >= 0) _index = start;
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SettingsScreen(state: widget.state)),
    );
  }

  void _openProfile(Profile p) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FreelancerProfileScreen(state: widget.state, freelancerId: p.id),
      ),
    );
  }

  void _selectTab(String label) {
    final i = _entries.indexWhere((e) => e.label == label);
    if (i >= 0 && mounted) setState(() => _index = i);
  }

  void _onPosted() {
    _postKey.currentState?.reset();
    setState(() {
      _feedVersion++;
      _index = 0;
    });
  }

  void _showUndo(String message, Future<void> Function() onUndo) {
    if (!mounted) return;
    showUndoToast(
      context,
      message: message,
      onUndo: () async {
        try {
          await onUndo();
        } catch (_) {
          if (mounted) showErrorToast(context, 'Could not undo that change.');
        }
      },
    );
  }

  double _nextTextScale(double current, {required bool larger}) {
    const options = [0.9, 1.0, 1.15, 1.3];
    if (larger) {
      for (final value in options) {
        if (value > current + 0.01) return value;
      }
      return options.last;
    }
    for (final value in options.reversed) {
      if (value < current - 0.01) return value;
    }
    return options.first;
  }

  void _openCommandMenu() {
    final settings = SettingsScope.read(context);
    final mod = appShortcutModifier;
    final tabs = [
      'Feed',
      'Search',
      'Messages',
      if (_isFreelancer) 'Post' else 'Post job',
      'Profile',
    ];
    const tabIcons = {
      'Feed': Icons.home_rounded,
      'Search': Icons.search_rounded,
      'Messages': Icons.chat_bubble_rounded,
      'Post': Icons.add_box_rounded,
      'Post job': Icons.work_rounded,
      'Profile': Icons.person_rounded,
    };
    const tabSubtitles = {
      'Feed': 'Fresh work and jobs for you',
      'Search': 'Find a freelancer by name, skill or category',
      'Messages': 'Open your chats',
      'Post': 'Share new work on the feed',
      'Post job': 'Tell freelancers what you need, by category',
      'Profile': 'View or edit your details',
    };
    final commands = <AppCommand>[
      for (var i = 0; i < tabs.length; i++)
        AppCommand(
          id: 'go-${tabs[i].toLowerCase()}',
          label: 'Go to ${tabs[i]}',
          subtitle: tabSubtitles[tabs[i]]!,
          icon: tabIcons[tabs[i]]!,
          shortcut: '$mod ${i + 1}',
          keywords: ['tab', 'page', 'open', tabs[i].toLowerCase()],
          onRun: () => _selectTab(tabs[i]),
        ),
      AppCommand(
        id: 'settings',
        label: 'Open Settings',
        subtitle: 'Text size, feed style, start tab and account',
        icon: Icons.settings_rounded,
        shortcut: '$mod ,',
        keywords: ['preferences', 'account', 'sign out', 'keyboard'],
        onRun: _openSettings,
      ),
      AppCommand(
        id: 'toggle-compact',
        label: settings.compactFeed ? 'Turn off compact feed' : 'Turn on compact feed',
        subtitle: settings.compactFeed ? 'Show photos in the feed again' : 'Hide photos in the feed to save data',
        icon: settings.compactFeed ? Icons.image_rounded : Icons.hide_image_rounded,
        keywords: ['data', 'photos', 'images', 'compact', 'feed'],
        onRun: () {
          final old = settings.compactFeed;
          final next = !old;
          settings.setCompactFeed(next);
          _showUndo('Compact feed ${next ? 'on' : 'off'}.', () => settings.setCompactFeed(old));
        },
      ),
      if (settings.textScale < AppSettings.maxTextScale - 0.01)
        AppCommand(
          id: 'text-larger',
          label: 'Make text larger',
          subtitle: 'Use a bigger text size across the app',
          icon: Icons.text_increase_rounded,
          keywords: ['font', 'size', 'zoom', 'accessibility', 'text'],
          onRun: () {
            final old = settings.textScale;
            final next = _nextTextScale(old, larger: true);
            settings.setTextScale(next);
            _showUndo('Text made larger.', () => settings.setTextScale(old));
          },
        ),
      if (settings.textScale > AppSettings.minTextScale + 0.01)
        AppCommand(
          id: 'text-smaller',
          label: 'Make text smaller',
          subtitle: 'Use a smaller text size across the app',
          icon: Icons.text_decrease_rounded,
          keywords: ['font', 'size', 'zoom', 'accessibility', 'text'],
          onRun: () {
            final old = settings.textScale;
            final next = _nextTextScale(old, larger: false);
            settings.setTextScale(next);
            _showUndo('Text made smaller.', () => settings.setTextScale(old));
          },
        ),
    ];
    showCommandMenu(context, commands);
  }

  Map<ShortcutActivator, VoidCallback> _shortcutBindings() {
    final bindings = <ShortcutActivator, VoidCallback>{};
    void add(LogicalKeyboardKey key, VoidCallback action) {
      bindings[SingleActivator(key, control: true)] = action;
      bindings[SingleActivator(key, meta: true)] = action;
    }

    add(LogicalKeyboardKey.keyK, _openCommandMenu);
    add(LogicalKeyboardKey.comma, _openSettings);
    final tabs = [
      'Feed',
      'Search',
      'Messages',
      if (_isFreelancer) 'Post' else 'Post job',
      'Profile',
    ];
    final digits = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
    ];
    for (var i = 0; i < tabs.length; i++) {
      add(digits[i], () => _selectTab(tabs[i]));
    }
    return bindings;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      FeedScreen(
        state: widget.state,
        version: _feedVersion,
        onPostWork: () => setState(() => _index = 1),
        onOpenProfile: _openProfile,
        onOpenCommandMenu: _openCommandMenu,
      ),
      SearchScreen(
        state: widget.state,
        onOpenProfile: _openProfile,
        onOpenCommandMenu: _openCommandMenu,
      ),
      MessagesScreen(state: widget.state, onOpenCommandMenu: _openCommandMenu),
      if (_isFreelancer)
        CreatePostScreen(key: _postKey, state: widget.state, onPosted: _onPosted)
      else
        CreateJobScreen(state: widget.state),
      ProfileScreen(state: widget.state, heroAvatar: _index == _entries.length - 1),
    ];
    final entries = _entries;
    final index = _index.clamp(0, pages.length - 1);
    final content = IndexedStack(index: index, children: pages);

    return CallbackShortcuts(
      bindings: _shortcutBindings(),
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            if (wide) {
              return Scaffold(
                body: Row(
                  children: [
                    SafeArea(
                      right: false,
                      child: _SideRail(
                        entries: entries,
                        index: index,
                        name: widget.state.profile?.fullName ?? '',
                        avatarUrl: widget.state.profile?.avatarUrl ?? '',
                        role: widget.state.profile?.role ?? 'client',
                        unread: widget.state.unreadCount,
                        onSelect: (i) => setState(() => _index = i),
                        onOpenSettings: _openSettings,
                        onOpenCommandMenu: _openCommandMenu,
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: SafeArea(left: false, child: content)),
                  ],
                ),
              );
            }
            return Scaffold(
              body: SafeArea(bottom: false, child: content),
              bottomNavigationBar: _BottomBar(
                entries: entries,
                index: index,
                onSelect: (i) => setState(() => _index = i),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.entries,
    required this.index,
    required this.name,
    required this.avatarUrl,
    required this.role,
    required this.unread,
    required this.onSelect,
    required this.onOpenSettings,
    required this.onOpenCommandMenu,
  });

  final List<_NavEntry> entries;
  final int index;
  final String name;
  final String avatarUrl;
  final String role;
  final int unread;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenCommandMenu;

  @override
  Widget build(BuildContext context) {
    final displayName = name.isEmpty ? 'ZamGigs member' : name;
    return Container(
      width: 254,
      color: AppColors.surface1,
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: BrandWordmark(size: 24),
          ),
          const SizedBox(height: 18),
          _RailCommandButton(onTap: onOpenCommandMenu),
          const SizedBox(height: 18),
          for (var i = 0; i < entries.length; i++) ...[
            _RailItem(
              entry: entries[i],
              selected: i == index,
              onTap: () => onSelect(i),
            ),
            const SizedBox(height: 6),
          ],
          const Spacer(),
          const Divider(height: 1),
          const SizedBox(height: 10),
          _SettingsRow(unread: unread, onTap: onOpenSettings),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: ShapeDecoration(
              color: AppColors.surface2,
              shape: Squircle.of(Squircle.md, borderWidth: 0),
            ),
            child: Row(
              children: [
                UserAvatar(name: displayName, url: avatarUrl, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(role == 'freelancer' ? 'Freelancer' : 'Client', style: AppText.small),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('ZamGigs · made for Zambia', style: AppText.small.copyWith(color: AppColors.textTertiary)),
          ),
        ],
      ),
    );
  }
}

class _RailCommandButton extends StatelessWidget {
  const _RailCommandButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = Squircle.of(Squircle.md);
    return Material(
      color: AppColors.surface2,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Quick jump',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                ),
                ShortcutHint(keys: [appShortcutModifier, 'K'], dense: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.entry, required this.selected, required this.onTap});

  final _NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = Squircle.of(Squircle.md, borderWidth: 0);
    final color = selected ? AppColors.textPrimary : AppColors.textSecondary;
    return Material(
      color: selected ? AppColors.red.withValues(alpha: 0.16) : Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(selected ? entry.activeIcon : entry.icon, size: 21, color: selected ? AppColors.redLight : color),
                const SizedBox(width: 12),
                Text(
                  entry.label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
                const Spacer(),
                if (entry.badge > 0) _UnreadBadge(count: entry.badge),
                if (selected) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      alignment: Alignment.center,
      decoration: ShapeDecoration(color: AppColors.red, shape: Squircle.plain(Squircle.sm)),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: AppColors.white,
          height: 1.2,
          fontFeatures: AppText.tnum,
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.unread, required this.onTap});

  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: Squircle.of(Squircle.md, borderWidth: 0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                const Icon(Icons.settings_outlined, size: 20, color: AppColors.textSecondary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Settings',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                  ),
                ),
                if (unread > 0) _UnreadBadge(count: unread),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.entries, required this.index, required this.onSelect});

  final List<_NavEntry> entries;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface1,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(
            children: [
              for (var i = 0; i < entries.length; i++)
                Expanded(
                  child: _BottomItem(
                    entry: entries[i],
                    selected: i == index,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({required this.entry, required this.selected, required this.onTap});

  final _NavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: Squircle.plain(Squircle.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: AppMotion.fast,
                    curve: AppMotion.enter,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    decoration: ShapeDecoration(
                      color: selected ? AppColors.red.withValues(alpha: 0.18) : Colors.transparent,
                      shape: Squircle.plain(Squircle.sm),
                    ),
                    child: Icon(
                      selected ? entry.activeIcon : entry.icon,
                      size: 22,
                      color: selected ? AppColors.redLight : AppColors.textTertiary,
                    ),
                  ),
                  if (entry.badge > 0)
                    Positioned(
                      right: -4,
                      top: -5,
                      child: _UnreadBadge(count: entry.badge),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                entry.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.textPrimary : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'motion.dart';
import 'ui.dart';

/// The key shown on shortcut hints for the main modifier.
String get appShortcutModifier {
  final apple = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;
  return apple ? '⌘' : 'Ctrl';
}

/// One action in the command menu.
class AppCommand {
  const AppCommand({
    required this.id,
    required this.label,
    required this.icon,
    required this.onRun,
    this.subtitle = '',
    this.shortcut,
    this.keywords = const [],
  });

  final String id;
  final String label;
  final String subtitle;
  final IconData icon;

  /// Shortcut text shown on the right, for example "Ctrl K".
  final String? shortcut;
  final List<String> keywords;
  final VoidCallback onRun;
}

/// Opens the command menu. Wide screens get a centred dialog; phones get a
/// bottom sheet that can be dragged down to dismiss.
Future<void> showCommandMenu(BuildContext context, List<AppCommand> commands) async {
  final wide = MediaQuery.sizeOf(context).width >= 700;
  if (wide) {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close quick jump',
      barrierColor: const Color(0xB3000000),
      transitionDuration: AppMotion.standard,
      pageBuilder: (dialogContext, _, _) {
        return SafeArea(
          child: Align(
            alignment: const Alignment(0, -0.72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: _CommandMenuPanel(
                  commands: commands,
                  onClose: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.enter,
          reverseCurve: AppMotion.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, -0.05), end: Offset.zero).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: true,
    isDismissible: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xB3000000),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: _CommandMenuPanel(
          commands: commands,
          onClose: () => Navigator.of(sheetContext).pop(),
          sheet: true,
        ),
      );
    },
  );
}

class _CommandMenuPanel extends StatefulWidget {
  const _CommandMenuPanel({
    required this.commands,
    required this.onClose,
    this.sheet = false,
  });

  final List<AppCommand> commands;
  final VoidCallback onClose;
  final bool sheet;

  @override
  State<_CommandMenuPanel> createState() => _CommandMenuPanelState();
}

class _CommandMenuPanelState extends State<_CommandMenuPanel> {
  final _query = TextEditingController();
  int _selected = 0;
  bool _running = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<AppCommand> get _filtered {
    final words = _query.text.toLowerCase().trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return widget.commands;
    return widget.commands.where((command) {
      final haystack = [
        command.label,
        command.subtitle,
        command.shortcut ?? '',
        ...command.keywords,
      ].join(' ').toLowerCase();
      return words.every(haystack.contains);
    }).toList();
  }

  void _move(int delta) {
    final count = _filtered.length;
    if (count == 0) return;
    setState(() => _selected = (_selected + delta + count) % count);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _move(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _move(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape && event is KeyDownEvent) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _runSelected() {
    final list = _filtered;
    if (list.isEmpty) return;
    _run(list[_selected.clamp(0, list.length - 1)]);
  }

  void _run(AppCommand command) {
    if (_running) return;
    _running = true;
    widget.onClose();
    // Let the menu close first, then run the action on the app underneath.
    Future<void>.delayed(Duration.zero, command.onRun);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final selected = filtered.isEmpty ? -1 : _selected.clamp(0, filtered.length - 1);
    final maxHeight = widget.sheet ? MediaQuery.sizeOf(context).height * 0.78 : 480.0;

    final shape = widget.sheet
        ? RoundedSuperellipseBorder(borderRadius: const BorderRadius.vertical(top: Radius.circular(28)))
        : Squircle.of(Squircle.xl, borderColor: AppColors.border);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Material(
        color: AppColors.surface1,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.sheet)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 2),
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: ShapeDecoration(
                      color: AppColors.surface4,
                      shape: Squircle.plain(3),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(14, widget.sheet ? 4 : 10, 10, 8),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, size: 21, color: AppColors.textTertiary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _query,
                        autofocus: true,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                          fontFeatures: AppText.tnum,
                        ),
                        cursorColor: AppColors.red,
                        textInputAction: TextInputAction.go,
                        onSubmitted: (_) => _runSelected(),
                        onChanged: (_) => setState(() => _selected = 0),
                        decoration: const InputDecoration(
                          hintText: 'Jump to a page or run an action',
                          hintStyle: TextStyle(fontSize: 15, color: AppColors.textTertiary),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    if (widget.sheet)
                      HitSlop(
                        tooltip: 'Close',
                        onTap: widget.onClose,
                        minSize: 40,
                        child: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: ShortcutHint(keys: ['Esc'], dense: true),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.fromLTRB(24, 30, 24, 34),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.search_off_rounded, size: 34, color: AppColors.textTertiary),
                            SizedBox(height: 10),
                            Text('No matching action', style: AppText.h3, textAlign: TextAlign.center),
                            SizedBox(height: 4),
                            Text(
                              'Try a page name like Messages or Settings.',
                              style: AppText.small,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(8),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final command = filtered[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: _CommandRow(
                              command: command,
                              selected: index == selected,
                              onTap: () => _run(command),
                              onHover: () {
                                if (_selected != index) setState(() => _selected = index);
                              },
                            ),
                          );
                        },
                      ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 14, 10),
                child: Row(
                  children: [
                    if (widget.sheet)
                      const Text('Swipe down to close', style: AppText.small)
                    else ...[
                      const ShortcutHint(keys: ['↑', '↓'], dense: true),
                      const SizedBox(width: 6),
                      const Text('move', style: AppText.small),
                      const SizedBox(width: 12),
                      const ShortcutHint(keys: ['↵'], dense: true),
                      const SizedBox(width: 6),
                      const Text('open', style: AppText.small),
                    ],
                    const Spacer(),
                    Text(
                      '${filtered.length} action${filtered.length == 1 ? '' : 's'}',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({
    required this.command,
    required this.selected,
    required this.onTap,
    required this.onHover,
  });

  final AppCommand command;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final shape = Squircle.of(Squircle.md, borderWidth: 0);
    return MouseRegion(
      onEnter: (_) => onHover(),
      child: Material(
        color: selected ? AppColors.red.withValues(alpha: 0.14) : Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: selected ? AppColors.red.withValues(alpha: 0.22) : AppColors.surface2,
                      shape: Squircle.plain(10),
                    ),
                    child: Icon(
                      command.icon,
                      size: 18,
                      color: selected ? AppColors.redLight : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          command.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (command.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            command.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.small,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (command.shortcut != null) ...[
                    const SizedBox(width: 10),
                    ShortcutHint(keys: command.shortcut!.split(' '), dense: true),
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

/// Small button that opens the command menu. Used in page headers.
class CommandTrigger extends StatelessWidget {
  const CommandTrigger({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: HitSlop(
        tooltip: 'Quick jump ($appShortcutModifier K)',
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: AppColors.surface2,
            shape: Squircle.of(Squircle.sm),
          ),
          child: const Icon(Icons.search_rounded, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

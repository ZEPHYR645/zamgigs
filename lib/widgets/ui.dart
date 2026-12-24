import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_blurhash/flutter_blurhash.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'motion.dart';

/// A squircle surface with optional border and tap handling.
class SquircleBox extends StatelessWidget {
  const SquircleBox({
    super.key,
    required this.child,
    this.color = AppColors.surface1,
    this.radius = Squircle.lg,
    this.borderColor,
    this.borderWidth = 1,
    this.padding,
    this.onTap,
    this.clip = true,
  });

  final Widget child;
  final Color color;
  final double radius;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final shape = Squircle.of(radius, borderColor: borderColor ?? AppColors.border, borderWidth: borderWidth);
    final content = Padding(padding: padding ?? EdgeInsets.zero, child: child);
    final surface = Material(
      color: color,
      shape: shape,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      child: onTap == null
          ? content
          : InkWell(onTap: onTap, customBorder: shape, child: content),
    );
    if (onTap == null) return surface;
    return PressScale(child: surface);
  }
}

/// Primary, secondary and ghost buttons in squircle shape.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.kind = AppButtonKind.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final accent = color ?? AppColors.red;
    late final Color bg;
    late final Color fg;
    late final BorderSide side;

    switch (kind) {
      case AppButtonKind.primary:
        bg = enabled ? accent : AppColors.surface3;
        fg = enabled ? AppColors.white : AppColors.textTertiary;
        side = BorderSide.none;
      case AppButtonKind.secondary:
        bg = AppColors.surface2;
        fg = enabled ? AppColors.textPrimary : AppColors.textTertiary;
        side = const BorderSide(color: AppColors.borderStrong);
      case AppButtonKind.ghost:
        bg = Colors.transparent;
        fg = enabled ? AppColors.textSecondary : AppColors.textTertiary;
        side = BorderSide.none;
    }

    final shape = RoundedSuperellipseBorder(
      borderRadius: const BorderRadius.all(Radius.circular(Squircle.md)),
      side: side,
    );

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: 18, color: fg),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg, fontFeatures: AppText.tnum),
          ),
        ),
      ],
    );

    return PressScale(
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.75,
        child: Material(
          color: bg,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                child: Center(widthFactor: 1, heightFactor: 1, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum AppButtonKind { primary, secondary, ghost }

/// Text field inside a squircle border.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.obscure = false,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.prefixIcon,
    this.suffix,
    this.enabled = true,
    this.maxLength,
    this.autofillHints,
    this.focusNode,
  });

  final TextEditingController controller;
  final String? hint;
  final String? label;
  final bool obscure;
  final int maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool enabled;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final field = SquircleBox(
      color: AppColors.surface2,
      radius: Squircle.md,
      borderColor: AppColors.border,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscure,
        enabled: enabled,
        maxLines: obscure ? 1 : maxLines,
        minLines: obscure ? 1 : minLines,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        onChanged: onChanged,
        autofillHints: autofillHints,
        style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, fontFeatures: AppText.tnum),
        cursorColor: AppColors.red,
        decoration: InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.textTertiary, fontSize: 15),
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          prefixIcon: prefixIcon == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: 14, right: 6),
                  child: Icon(prefixIcon, size: 20, color: AppColors.textSecondary),
                ),
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          suffixIcon: suffix == null
              ? null
              : Padding(padding: const EdgeInsets.only(right: 6), child: suffix),
          suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        ),
      ),
    );

    if (label == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 7),
          child: Text(label!.toUpperCase(), style: AppText.label),
        ),
        field,
      ],
    );
  }
}

/// Selectable chip in squircle shape.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.color = AppColors.red,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.white : AppColors.textSecondary;
    return PressScale(
      enabled: onTap != null,
      child: Material(
        color: selected ? color : AppColors.surface2,
        shape: Squircle.of(
          Squircle.sm,
          borderColor: selected ? color : AppColors.border,
          borderWidth: 1,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg, fontFeatures: AppText.tnum),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gives a small visual control a full 48 x 48 touch area. The visual stays the
/// same size, and the empty space around it also responds to taps.
class HitSlop extends StatelessWidget {
  const HitSlop({
    super.key,
    required this.child,
    this.onTap,
    this.tooltip,
    this.semanticLabel,
    this.minSize = 48,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;
  final String? semanticLabel;
  final double minSize;

  @override
  Widget build(BuildContext context) {
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    );
    content = Semantics(
      button: onTap != null,
      enabled: onTap != null,
      label: semanticLabel ?? tooltip,
      child: content,
    );
    if (tooltip != null) {
      content = Tooltip(message: tooltip!, child: content);
    }
    content = MouseRegion(
      cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      child: content,
    );
    if (onTap == null) return content;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: content);
  }
}

/// Small keycap labels, for example [Ctrl] [K]. They show shortcuts in the
/// command menu, side rail and settings page.
class ShortcutHint extends StatelessWidget {
  const ShortcutHint({super.key, required this.keys, this.dense = false});

  final List<String> keys;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Container(
            constraints: BoxConstraints(minWidth: dense ? 20 : 24),
            padding: EdgeInsets.symmetric(horizontal: dense ? 5 : 6, vertical: dense ? 2 : 3),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: AppColors.surface3,
              shape: Squircle.of(Squircle.xs, borderColor: AppColors.borderStrong, borderWidth: 1),
            ),
            child: Text(
              keys[i],
              style: TextStyle(
                fontSize: dense ? 10 : 11,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: AppColors.textSecondary,
                fontFeatures: AppText.tnum,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A headline that wraps its lines to a similar length. It finds the smallest
/// width that keeps the same number of lines, so the last line does not hold
/// one lonely word.
class BalancedText extends StatelessWidget {
  const BalancedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || constraints.maxWidth <= 0 || text.trim().isEmpty) {
          return Text(text, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
        }
        final maxWidth = constraints.maxWidth;

        TextPainter layoutAt(double width) {
          return TextPainter(
            text: TextSpan(text: text, style: effectiveStyle),
            maxLines: maxLines,
            textDirection: textDirection,
            textScaler: textScaler,
            locale: locale,
            textAlign: textAlign,
          )..layout(maxWidth: width);
        }

        final original = layoutAt(maxWidth);
        final lineCount = original.computeLineMetrics().length;
        final limit = maxLines;
        if (lineCount > 1 && (limit == null || lineCount < limit)) {
          var low = 0.0;
          var high = maxWidth;
          for (var i = 0; i < 10; i++) {
            final mid = (low + high) / 2;
            final lines = layoutAt(mid).computeLineMetrics().length;
            if (lines <= lineCount) {
              high = mid;
            } else {
              low = mid;
            }
          }
          final balanced = (high + 0.5).clamp(0.0, maxWidth).toDouble();
          // Very narrow results read worse than normal wrapping.
          if (balanced >= maxWidth * 0.35) {
            final alignment = switch (textAlign) {
              TextAlign.center => Alignment.center,
              TextAlign.right || TextAlign.end => Alignment.centerRight,
              _ => Alignment.centerLeft,
            };
            return Align(
              alignment: alignment,
              child: SizedBox(
                width: balanced,
                child: Text(text, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow),
              ),
            );
          }
        }
        return Text(text, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
      },
    );
  }
}

/// Thin bar that shows old content is still on screen while fresh data loads.
class ValidatingBar extends StatelessWidget {
  const ValidatingBar({super.key, required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSize(
        duration: AppMotion.standard,
        curve: AppMotion.enter,
        alignment: Alignment.topCenter,
        child: active
            ? const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.red,
                backgroundColor: AppColors.surface2,
              )
            : const SizedBox(height: 2, width: double.infinity),
      ),
    );
  }
}

/// Small coloured badge for a category or role.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.label, this.color, this.dense = false});

  final String label;
  final Color? color;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? AppColors.accentFor(label);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: ShapeDecoration(
        color: accent.withValues(alpha: 0.16),
        shape: Squircle.plain(Squircle.sm),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: dense ? 11 : 12,
          fontWeight: FontWeight.w700,
          color: accent == AppColors.redLight ? const Color(0xFFFF8A80) : accent,
          fontFeatures: AppText.tnum,
        ),
      ),
    );
  }
}

/// Round profile picture. Falls back to initials on a coloured background.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url = '', this.size = 44});

  final String name;
  final String url;
  final double size;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(name);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.22),
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: size * 0.38,
          fontWeight: FontWeight.w800,
          color: accent,
          fontFeatures: AppText.tnum,
        ),
      ),
    );

    if (url.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
      ),
    );
  }
}

/// Image picked by the user: local bytes preview or network URL.
/// Network photos fade in over a BlurHash placeholder when a hash is known.
class SquircleImage extends StatelessWidget {
  const SquircleImage({
    super.key,
    this.url = '',
    this.bytes,
    this.blurHash = '',
    this.radius = Squircle.lg,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String url;
  final Uint8List? bytes;
  final String blurHash;
  final double radius;
  final double? width;
  final double? height;
  final BoxFit fit;

  Widget _fadeFrame(BuildContext context, Widget child, int? frame, bool wasSynchronouslyLoaded) {
    if (wasSynchronouslyLoaded) return child;
    return AnimatedOpacity(
      opacity: frame == null ? 0 : 1,
      duration: AppMotion.standard,
      curve: AppMotion.enter,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (bytes != null) {
      content = Image.memory(bytes!, fit: fit, width: width, height: height, gaplessPlayback: true, frameBuilder: _fadeFrame);
    } else if (url.isNotEmpty) {
      if (blurHash.isNotEmpty) {
        content = BlurHash(
          hash: blurHash,
          image: url,
          imageFit: fit,
          color: AppColors.surface2,
          duration: AppMotion.standard,
          curve: AppMotion.enter,
          optimizationMode: BlurHashOptimizationMode.approximation,
          errorBuilder: (_, _, _) => _fallback(),
        );
      } else {
        content = Stack(
          fit: StackFit.expand,
          children: [
            _fallback(loading: true),
            Image.network(
              url,
              fit: fit,
              width: width,
              height: height,
              frameBuilder: _fadeFrame,
              errorBuilder: (_, _, _) => _fallback(),
            ),
          ],
        );
      }
    } else {
      content = _fallback();
    }
    return Squircle.clip(
      radius: radius,
      child: SizedBox(width: width, height: height, child: content),
    );
  }

  Widget _fallback({bool loading = false}) {
    return Container(
      width: width,
      height: height,
      color: loading ? AppColors.surface2 : AppColors.surface3,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        color: loading ? AppColors.surface4 : AppColors.textTertiary,
      ),
    );
  }
}

/// Brand mark: red squircle with white letter Z.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        shape: Squircle.plain(size * 0.3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF0000), AppColors.redDark],
        ),
      ),
      child: Text(
        'Z',
        style: TextStyle(
          fontSize: size * 0.58,
          fontWeight: FontWeight.w900,
          color: AppColors.white,
          height: 1,
        ),
      ),
    );
  }
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: size * 1.35),
        const SizedBox(width: 10),
        Text(
          'Zam',
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
        ),
        Text(
          'Gigs',
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: AppColors.red),
        ),
      ],
    );
  }
}

/// Shows an error message toast at the bottom of the screen.
void showErrorToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showInfoToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Shows a short message with an Undo button. [onUndo] should put the old
/// value back and save it again.
void showUndoToast(
  BuildContext context, {
  required String message,
  required FutureOr<void> Function() onUndo,
  Duration duration = const Duration(seconds: 6),
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        persist: false,
        content: Text(message),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppColors.redLight,
          onPressed: () async {
            await onUndo();
          },
        ),
      ),
    );
}

/// Picks one image from gallery (Android) or file chooser (web).
Future<PickedImage?> pickImageFile({int maxWidth = 1400}) async {
  final picker = ImagePicker();
  final file = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: maxWidth.toDouble(),
    imageQuality: 82,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  var contentType = file.mimeType ?? '';
  if (contentType.isEmpty) {
    final lower = file.name.toLowerCase();
    if (lower.endsWith('.png')) {
      contentType = 'image/png';
    } else if (lower.endsWith('.webp')) {
      contentType = 'image/webp';
    } else if (lower.endsWith('.gif')) {
      contentType = 'image/gif';
    } else {
      contentType = 'image/jpeg';
    }
  }
  return PickedImage(bytes: bytes, contentType: contentType);
}

class PickedImage {
  const PickedImage({required this.bytes, required this.contentType});

  final Uint8List bytes;
  final String contentType;
}

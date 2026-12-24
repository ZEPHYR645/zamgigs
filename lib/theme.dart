import 'package:material_ui/material_ui.dart';

/// Colour tokens. Based on the Globo Codex design system, dark-first,
/// with the requested palette: red primary, blue and violet complementary,
/// blue-green accent.
class AppColors {
  // Primary: red.
  static const red = Color(0xFFFF0000);
  static const redDark = Color(0xFFCC0000);
  static const redLight = Color(0xFFFF3333);

  // Complementary: blue and violet.
  static const blue = Color(0xFF1E88E5);
  static const blueDeep = Color(0xFF1565C0);
  static const blueSoft = Color(0xFFE3F2FD);
  static const violet = Color(0xFF6C4DF6);
  static const violetLight = Color(0xFF9C85FF);

  // Accent: blue-green.
  static const teal = Color(0xFF00BFA5);
  static const tealDeep = Color(0xFF00897B);

  // Dark surfaces.
  static const bg = Color(0xFF0A0A0A);
  static const surface1 = Color(0xFF141414);
  static const surface2 = Color(0xFF1E1E1E);
  static const surface3 = Color(0xFF282828);
  static const surface4 = Color(0xFF333333);
  static const border = Color(0xFF2A2A2A);
  static const borderStrong = Color(0xFF404040);

  // Text.
  static const textPrimary = Color(0xFFF5F5F5);
  static const textSecondary = Color(0xFFB3B3B3);
  static const textTertiary = Color(0xFF757575);
  static const white = Color(0xFFFFFFFF);

  // Feedback.
  static const success = Color(0xFF00C853);
  static const warning = Color(0xFFFFB300);
  static const error = Color(0xFFE53935);

  // Accent set for category badges and tags.
  static const accents = <Color>[blue, violet, teal, redLight, blueDeep, violetLight];

  static Color accentFor(String text) {
    if (text.isEmpty) return teal;
    final hash = text.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
    return accents[hash % accents.length];
  }
}

/// Shared motion tokens. The same short, soft curves are used for page changes,
/// sheets, toasts and press feedback so the app feels steady.
class AppMotion {
  static const fast = Duration(milliseconds: 140);
  static const standard = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 340);

  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;
  static const move = Curves.easeOutQuart;
  static const spring = Curves.easeOutBack;
}

/// Squircle (superellipse) shape helpers. All rounded rectangles in the app
/// use these continuous corners instead of circular corner arcs.
class Squircle {
  static const double xs = 7;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 26;

  static ShapeBorder of(
    double radius, {
    Color borderColor = AppColors.border,
    double borderWidth = 1,
  }) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      side: borderWidth <= 0
          ? BorderSide.none
          : BorderSide(color: borderColor, width: borderWidth),
    );
  }

  static ShapeBorder plain(double radius) {
    return RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
    );
  }

  static ClipPath clip({required double radius, required Widget child}) {
    return ClipPath(clipper: ShapeBorderClipper(shape: plain(radius)), child: child);
  }
}

class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.red,
      onPrimary: AppColors.white,
      secondary: AppColors.violet,
      onSecondary: AppColors.white,
      tertiary: AppColors.teal,
      onTertiary: Color(0xFF00201C),
      error: AppColors.error,
      onError: AppColors.white,
      surface: AppColors.surface1,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.surface3,
      outline: AppColors.borderStrong,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.bg,
      fontFamily: 'InterDisplay',
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
    );

    final textTheme = base.textTheme.apply(
      fontFamily: 'InterDisplay',
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
      fontFeatures: AppText.tnum,
    );

    return base.copyWith(
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: _SoftFadePageTransitionsBuilder(),
          TargetPlatform.linux: _SoftFadePageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.surface4),
        radius: const Radius.circular(8),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surface3,
        actionTextColor: AppColors.redLight,
        closeIconColor: AppColors.textSecondary,
        contentTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontFeatures: AppText.tnum,
        ),
        behavior: SnackBarBehavior.floating,
        shape: Squircle.of(14, borderWidth: 0),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: ShapeDecoration(
          color: AppColors.surface4,
          shape: Squircle.of(Squircle.sm, borderWidth: 0),
        ),
        textStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.red,
        selectionColor: Color(0x55FF0000),
        selectionHandleColor: AppColors.red,
      ),
    );
  }
}

/// Soft fade-through page change for desktop and web. Android keeps the
/// predictive back transition; Apple platforms use the native swipe transition.
class _SoftFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _SoftFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: AppMotion.enter,
      reverseCurve: AppMotion.exit,
    );
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.exit,
      reverseCurve: AppMotion.enter,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(enter),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0.88).animate(leave),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.025, 0),
            end: Offset.zero,
          ).animate(enter),
          child: child,
        ),
      ),
    );
  }
}

/// Common text styles built from the Codex type scale.
/// Every style uses tabular figures so times, counts and prices keep their width.
class AppText {
  static const List<FontFeature> tnum = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.8,
    height: 1.08,
    fontFeatures: tnum,
  );
  static const h1 = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.45,
    height: 1.15,
    fontFeatures: tnum,
  );
  static const h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
    height: 1.2,
    fontFeatures: tnum,
  );
  static const h3 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.1,
    height: 1.25,
    fontFeatures: tnum,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.45,
    fontFeatures: tnum,
  );
  static const bodyMuted = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.45,
    fontFeatures: tnum,
  );
  static const small = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textTertiary,
    height: 1.3,
    fontFeatures: tnum,
  );
  static const label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
    color: AppColors.textSecondary,
    fontFeatures: tnum,
  );
}

/// Relative time text, for example "5m ago".
String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inSeconds < 45) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

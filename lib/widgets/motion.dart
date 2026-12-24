import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Press feedback that can change direction at any moment. If a finger lifts
/// or the pointer leaves before the press animation ends, it reverses from
/// its current value instead of jumping to the end.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.scale = 0.975,
    this.enabled = true,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    reverseDuration: const Duration(milliseconds: 90),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent _) {
    if (widget.enabled) _controller.forward();
  }

  void _up([PointerEvent? _]) {
    if (_controller.value > 0) _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = CurvedAnimation(parent: _controller, curve: AppMotion.enter).value;
          final value = reduceMotion ? 1.0 : 1.0 - (1.0 - widget.scale) * t;
          return Transform.scale(scale: value, child: child);
        },
      ),
    );
  }
}

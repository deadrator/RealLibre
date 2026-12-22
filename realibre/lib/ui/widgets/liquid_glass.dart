import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Ambient aurora backdrop that subtly shifts hue with [accent], giving
/// translucent glass surfaces rich color refraction behind them.
class LiquidGlassBackdrop extends StatelessWidget {
  const LiquidGlassBackdrop({
    super.key,
    required this.accent,
    required this.child,
  });

  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF0A0812) : const Color(0xFFEEF1F8);
    final secondary = theme.colorScheme.secondary;
    final tertiary = theme.colorScheme.tertiary;

    return ColoredBox(
      color: baseColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Top-left primary orb driven by the active noise mode accent.
          AnimatedPositioned(
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            top: -110,
            left: -80,
            child: _GlowOrb(
              size: 320,
              color: accent.withAlpha(isDark ? 95 : 85),
            ),
          ),
          // Mid-right secondary orb for depth & refraction contrast.
          AnimatedPositioned(
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            top: 180,
            right: -120,
            child: _GlowOrb(
              size: 300,
              color: secondary.withAlpha(isDark ? 70 : 65),
            ),
          ),
          // Bottom-left subtle warm tertiary wash.
          Positioned(
            bottom: -140,
            left: -60,
            child: _GlowOrb(
              size: 340,
              color: tertiary.withAlpha(isDark ? 48 : 55),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withAlpha(0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frosted liquid glass surface with backdrop blur, multi-stop specular
/// tint, crisp rim border, and subtle elevation glow.
class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.tintColor,
    this.blurSigma = 20,
    this.borderOpacity = 1.0,
    this.height,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? tintColor;
  final double blurSigma;
  final double borderOpacity;
  final double? height;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    final tint = tintColor ?? (isDark ? Colors.white : Colors.white);

    final topColor = isDark
        ? Color.alphaBlend(tint.withAlpha(24), Colors.white.withAlpha(22))
        : Color.alphaBlend(tint.withAlpha(28), Colors.white.withAlpha(185));
    final bottomColor = isDark
        ? Colors.white.withAlpha(8)
        : Colors.white.withAlpha(125);

    final rimColor = isDark
        ? Colors.white.withAlpha((52 * borderOpacity).round())
        : Colors.white.withAlpha((210 * borderOpacity).round());
    final shadowColor = isDark
        ? Colors.black.withAlpha(90)
        : Colors.black.withAlpha(18);

    Widget content = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          height: height,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topColor, bottomColor],
            ),
            border: Border.all(color: rimColor, width: 1.0),
          ),
          child: child,
        ),
      ),
    );

    content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          if (tintColor != null)
            BoxShadow(
              color: tintColor!.withAlpha(isDark ? 42 : 30),
              blurRadius: 28,
              spreadRadius: -4,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: content,
    );

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }
    return content;
  }
}

/// Option descriptor for [LiquidModeSlider].
class LiquidModeOption<T> {
  const LiquidModeOption({
    required this.value,
    required this.label,
    this.icon,
    this.accent,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Color? accent;
}

/// Fluid pill-shaped segmented slider supporting both tap-to-switch and
/// continuous drag-to-scrub with a glossy, stretching liquid glass thumb.
class LiquidModeSlider<T> extends StatefulWidget {
  const LiquidModeSlider({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.accentColor,
    this.height = 56,
    this.compact = false,
  });

  final List<LiquidModeOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;
  final Color? accentColor;
  final double height;
  final bool compact;

  @override
  State<LiquidModeSlider<T>> createState() => _LiquidModeSliderState<T>();
}

class _LiquidModeSliderState<T> extends State<LiquidModeSlider<T>>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  double _currentPos = 0;
  double _startPos = 0;
  double _targetPos = 0;
  bool _dragging = false;
  int _lastHapticIndex = 0;

  int get _selectedIndex {
    final idx = widget.options.indexWhere((o) => o.value == widget.value);
    return idx < 0 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _currentPos = _selectedIndex.toDouble();
    _targetPos = _currentPos;
    _lastHapticIndex = _selectedIndex;
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(() {
        if (!_dragging) {
          final t = Curves.easeOutBack.transform(_anim.value);
          setState(() {
            _currentPos = _startPos + (_targetPos - _startPos) * t;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant LiquidModeSlider<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIdx = _selectedIndex;
    if (!_dragging && (newIdx.toDouble() - _targetPos).abs() > 0.001) {
      _animateTo(newIdx.toDouble());
    }
  }

  void _animateTo(double target) {
    _startPos = _currentPos;
    _targetPos = target;
    _anim
      ..reset()
      ..forward();
  }

  void _handleDragStart(DragStartDetails details) {
    if (widget.onChanged == null || widget.options.length < 2) return;
    _anim.stop();
    setState(() => _dragging = true);
    _lastHapticIndex = _currentPos.round().clamp(0, widget.options.length - 1);
  }

  void _handleDragUpdate(DragUpdateDetails details, double trackWidth) {
    if (!_dragging || widget.onChanged == null) return;
    final count = widget.options.length;
    final segmentWidth = trackWidth / count;
    if (segmentWidth <= 0) return;
    final rawPos = (details.localPosition.dx / segmentWidth) - 0.5;
    final clamped = rawPos.clamp(0.0, (count - 1).toDouble());
    setState(() => _currentPos = clamped);
    final nearest = clamped.round().clamp(0, count - 1);
    if (nearest != _lastHapticIndex) {
      _lastHapticIndex = nearest;
      HapticFeedback.selectionClick();
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    final count = widget.options.length;
    final nearest = _currentPos.round().clamp(0, count - 1);
    setState(() => _dragging = false);
    _animateTo(nearest.toDouble());
    final selected = widget.options[nearest].value;
    if (selected != widget.value) {
      HapticFeedback.lightImpact();
      widget.onChanged?.call(selected);
    }
  }

  void _handleTap(int index) {
    if (widget.onChanged == null) return;
    HapticFeedback.selectionClick();
    _animateTo(index.toDouble());
    final selected = widget.options[index].value;
    if (selected != widget.value) {
      widget.onChanged?.call(selected);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final count = widget.options.length;
    final enabled = widget.onChanged != null;
    final clampedPos = _currentPos.clamp(0.0, (count - 1).toDouble());
    final nearestIdx = clampedPos.round().clamp(0, count - 1);
    final activeAccent = widget.options[nearestIdx].accent ??
        widget.accentColor ??
        theme.colorScheme.primary;

    // Slight liquid stretch when thumb is mid-flight or being dragged.
    final motionFactor = _dragging
        ? 0.08
        : (1.0 - (_anim.value - 0.5).abs() * 2.0).clamp(0.0, 1.0) *
            (_anim.isAnimating ? 0.07 : 0.0);

    final trackRadius = BorderRadius.circular(widget.height / 2);

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const trackPad = 4.0;
          final innerWidth = (constraints.maxWidth - trackPad * 2).clamp(0.0, double.infinity);
          final segmentWidth = count > 0 ? innerWidth / count : innerWidth;
          final extraWidth = segmentWidth * motionFactor;
          final thumbWidth = (segmentWidth + extraWidth).clamp(0.0, innerWidth);
          final maxLeft = (innerWidth - thumbWidth).clamp(0.0, innerWidth);
          final rawLeft = clampedPos * segmentWidth - extraWidth / 2;
          final thumbLeft = rawLeft.clamp(0.0, maxLeft);

          return GestureDetector(
            onHorizontalDragStart: enabled ? _handleDragStart : null,
            onHorizontalDragUpdate:
                enabled ? (d) => _handleDragUpdate(d, innerWidth) : null,
            onHorizontalDragEnd: enabled ? _handleDragEnd : null,
            onHorizontalDragCancel: enabled
                ? () {
                    setState(() => _dragging = false);
                    _animateTo(_selectedIndex.toDouble());
                  }
                : null,
            child: ClipRRect(
              borderRadius: trackRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  height: widget.height,
                  padding: const EdgeInsets.all(trackPad),
                  decoration: BoxDecoration(
                    borderRadius: trackRadius,
                    color: isDark
                        ? Colors.white.withAlpha(14)
                        : Colors.black.withAlpha(12),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withAlpha(32)
                          : Colors.white.withAlpha(170),
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Liquid glass sliding thumb.
                      Positioned(
                        left: thumbLeft,
                        top: 0,
                        bottom: 0,
                        width: thumbWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular((widget.height - trackPad * 2) / 2),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                activeAccent.withAlpha(isDark ? 175 : 195),
                                activeAccent.withAlpha(isDark ? 110 : 140),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white.withAlpha(isDark ? 115 : 210),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: activeAccent.withAlpha(isDark ? 110 : 85),
                                blurRadius: _dragging ? 18 : 12,
                                spreadRadius: _dragging ? 1 : -1,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          // Top specular gloss reflection.
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              height: (widget.height - trackPad * 2) * 0.42,
                              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withAlpha(isDark ? 72 : 110),
                                    Colors.white.withAlpha(0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Labels + icons on top.
                      Row(
                        children: [
                          for (int i = 0; i < count; i++)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: enabled ? () => _handleTap(i) : null,
                                child: Center(
                                  child: _SegmentLabel(
                                    option: widget.options[i],
                                    selected: i == nearestIdx,
                                    compact: widget.compact,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SegmentLabel<T> extends StatelessWidget {
  const _SegmentLabel({
    required this.option,
    required this.selected,
    required this.compact,
  });

  final LiquidModeOption<T> option;
  final bool selected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = selected
        ? Colors.white
        : theme.colorScheme.onSurface.withAlpha(185);
    final icon = option.icon;

    if (icon == null || compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          option.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: fg,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.1,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: selected ? 1.08 : 0.94,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Icon(icon, size: 18, color: fg),
          ),
          const SizedBox(height: 2),
          Text(
            option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              color: fg,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom liquid glass toggle switch with a glowing translucent track and a
/// squishy droplet thumb that stretches horizontally mid-transition.
class LiquidSwitch extends StatefulWidget {
  const LiquidSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  @override
  State<LiquidSwitch> createState() => _LiquidSwitchState();
}

class _LiquidSwitchState extends State<LiquidSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: widget.value ? 1.0 : 0.0,
  );
  bool _pressed = false;

  @override
  void didUpdateWidget(covariant LiquidSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      if (widget.value) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (widget.onChanged == null) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final enabled = widget.onChanged != null;
    final activeColor = widget.activeColor ?? theme.colorScheme.secondary;

    const width = 56.0;
    const height = 32.0;
    const pad = 3.0;
    const baseThumb = height - pad * 2; // 26.0

    return Semantics(
      toggled: widget.value,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.4,
        child: GestureDetector(
          onTap: enabled ? _toggle : null,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onHorizontalDragEnd: enabled
              ? (details) {
                  final v = details.primaryVelocity ?? 0;
                  if (v > 60 && !widget.value) {
                    _toggle();
                  } else if (v < -60 && widget.value) {
                    _toggle();
                  }
                }
              : null,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_controller.value);
              // Droplet stretch peaking at midpoint or while pressed.
              final midStretch = (1.0 - (t - 0.5).abs() * 2.0).clamp(0.0, 1.0);
              final thumbWidth =
                  baseThumb + midStretch * 9.0 + (_pressed ? 4.0 : 0.0);
              final travel = width - pad * 2 - thumbWidth;
              final thumbLeft = pad + travel * t;

              final trackColor = Color.lerp(
                isDark
                    ? Colors.white.withAlpha(24)
                    : Colors.black.withAlpha(20),
                activeColor.withAlpha(isDark ? 170 : 195),
                t,
              )!;

              final borderColor = Color.lerp(
                isDark
                    ? Colors.white.withAlpha(46)
                    : Colors.white.withAlpha(185),
                Colors.white.withAlpha(isDark ? 120 : 210),
                t,
              )!;

              return Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height / 2),
                  color: trackColor,
                  border: Border.all(color: borderColor, width: 1),
                  boxShadow: [
                    if (t > 0.05)
                      BoxShadow(
                        color: activeColor.withAlpha((85 * t).round()),
                        blurRadius: 14,
                        spreadRadius: -2,
                      ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Specular gloss highlight across the top edge of the liquid track.
                    Positioned(
                      left: 6,
                      right: 6,
                      top: 2,
                      height: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withAlpha(isDark ? 48 : 85),
                              Colors.white.withAlpha(0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Droplet thumb.
                    Positioned(
                      left: thumbLeft,
                      top: pad,
                      width: thumbWidth,
                      height: baseThumb,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(baseThumb / 2),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withAlpha(245),
                              Color.lerp(
                                Colors.white.withAlpha(210),
                                activeColor.withAlpha(220),
                                0.12 * t,
                              )!,
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withAlpha(230),
                            width: 0.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(isDark ? 95 : 42),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Align(
                          alignment: const Alignment(-0.35, -0.45),
                          child: Container(
                            width: 8,
                            height: 4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              color: Colors.white.withAlpha(230),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

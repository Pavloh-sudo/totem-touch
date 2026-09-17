import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/animations/app_motion.dart';
import '../../core/audio/sound_controller.dart';
import '../../core/audio/sound_effect.dart';
import '../../core/configuration/kiosk_configuration.dart';
import '../../core/layout/kiosk_layout.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

enum GpaButtonState { normal, pressed, loading, disabled, success }

class GpaPrimaryButton extends StatelessWidget {
  const GpaPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.state = GpaButtonState.normal,
    this.expand = false,
    this.sound = SoundEffect.tap,
    this.unlockSound = false,
    this.height = KioskConfiguration.primaryControlHeight,
    this.trailingIcon = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GpaButtonState state;
  final bool expand;
  final SoundEffect sound;
  final bool unlockSound;
  final double height;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return _GpaButtonSurface(
      label: label,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _GpaButtonVariant.primary,
      expand: expand,
      sound: sound,
      unlockSound: unlockSound,
      height: height,
      trailingIcon: trailingIcon,
    );
  }
}

class GpaSecondaryButton extends StatelessWidget {
  const GpaSecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.state = GpaButtonState.normal,
    this.expand = false,
    this.sound = SoundEffect.tap,
    this.height = KioskConfiguration.primaryControlHeight,
    this.trailingIcon = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GpaButtonState state;
  final bool expand;
  final SoundEffect sound;
  final double height;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return _GpaButtonSurface(
      label: label,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _GpaButtonVariant.secondary,
      expand: expand,
      sound: sound,
      height: height,
      trailingIcon: trailingIcon,
    );
  }
}

class GpaDangerButton extends StatelessWidget {
  const GpaDangerButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.state = GpaButtonState.normal,
    this.expand = false,
    this.sound = SoundEffect.warning,
    this.height = KioskConfiguration.primaryControlHeight,
    this.trailingIcon = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final GpaButtonState state;
  final bool expand;
  final SoundEffect sound;
  final double height;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return _GpaButtonSurface(
      label: label,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _GpaButtonVariant.danger,
      expand: expand,
      sound: sound,
      height: height,
      trailingIcon: trailingIcon,
    );
  }
}

class GpaIconButton extends StatelessWidget {
  const GpaIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.state = GpaButtonState.normal,
    this.sound = SoundEffect.tap,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final GpaButtonState state;
  final SoundEffect sound;

  @override
  Widget build(BuildContext context) {
    return _GpaButtonSurface(
      label: semanticLabel,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _GpaButtonVariant.icon,
      sound: sound,
      semanticLabel: semanticLabel,
    );
  }
}

enum _GpaButtonVariant { primary, secondary, danger, icon }

class _GpaButtonSurface extends StatefulWidget {
  const _GpaButtonSurface({
    required this.label,
    required this.onPressed,
    required this.state,
    required this.variant,
    required this.sound,
    this.icon,
    this.expand = false,
    this.unlockSound = false,
    this.semanticLabel,
    this.height = KioskConfiguration.primaryControlHeight,
    this.trailingIcon = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final GpaButtonState state;
  final _GpaButtonVariant variant;
  final bool expand;
  final SoundEffect sound;
  final bool unlockSound;
  final String? semanticLabel;
  final double height;
  final bool trailingIcon;

  @override
  State<_GpaButtonSurface> createState() => _GpaButtonSurfaceState();
}

class _GpaButtonSurfaceState extends State<_GpaButtonSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;
  Offset _rippleOrigin = Offset.zero;
  bool _pressed = false;

  bool get _enabled {
    return widget.onPressed != null &&
        widget.state != GpaButtonState.disabled &&
        widget.state != GpaButtonState.loading;
  }

  bool get _visuallyPressed {
    return _pressed || widget.state == GpaButtonState.pressed;
  }

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: AppMotion.ripple,
    );
  }

  void _handleTapDown(TapDownDetails details) {
    if (!_enabled) return;
    setState(() {
      _pressed = true;
      _rippleOrigin = details.localPosition;
    });
    _rippleController.forward(from: 0);
  }

  void _handleTapUp(TapUpDetails details) {
    if (!_enabled) return;
    setState(() => _pressed = false);
    _activate();
  }

  void _handleTapCancel() {
    if (!_pressed) return;
    setState(() => _pressed = false);
  }

  void _activate() {
    final controller = SoundControllerScope.maybeOf(context);
    if (controller != null) {
      if (widget.unlockSound) {
        unawaited(controller.unlock(firstSound: widget.sound));
      } else {
        unawaited(controller.play(widget.sound));
      }
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final compact = KioskLayoutScope.of(context).isCompact;
    final style = _GpaButtonStyle.resolve(
      widget.variant,
      widget.state,
      _enabled,
    );
    final duration = _visuallyPressed ? AppMotion.touchDown : AppMotion.touchUp;
    final height = widget.variant == _GpaButtonVariant.icon
        ? compact
              ? KioskConfiguration.minimumTouchTarget
              : KioskConfiguration.iconControlSize
        : widget.height;
    final width = widget.variant == _GpaButtonVariant.icon ? height : null;
    final radius = BorderRadius.circular(
      widget.variant == _GpaButtonVariant.icon ? 18 : 18,
    );

    Widget content = _ButtonContent(
      label: widget.label,
      icon: widget.icon,
      state: widget.state,
      variant: widget.variant,
      foregroundColor: style.foreground,
      trailingIcon: widget.trailingIcon,
      compact: compact,
    );
    content = Padding(
      padding: widget.variant == _GpaButtonVariant.icon
          ? EdgeInsets.zero
          : EdgeInsets.symmetric(horizontal: compact ? 10 : 28),
      child: content,
    );

    final button = Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? _handleTapDown : null,
        onTapUp: _enabled ? _handleTapUp : null,
        onTapCancel: _enabled ? _handleTapCancel : null,
        child: AnimatedSlide(
          duration: duration,
          curve: AppMotion.standardCurve,
          offset: Offset(0, _visuallyPressed ? 2 / height : 0),
          child: AnimatedScale(
            duration: duration,
            curve: AppMotion.standardCurve,
            scale: _visuallyPressed ? 0.975 : 1,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standardCurve,
              width: width,
              height: height,
              constraints: const BoxConstraints(
                minWidth: KioskConfiguration.minimumTouchTarget,
              ),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: style.background,
                borderRadius: radius,
                border: Border.all(color: style.border, width: 1.25),
                boxShadow:
                    widget.variant == _GpaButtonVariant.danger && _enabled
                    ? [
                        BoxShadow(
                          color: AppColors.brightCrimson.withValues(
                            alpha: 0.22,
                          ),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedBuilder(
                    animation: _rippleController,
                    builder: (context, child) {
                      return CustomPaint(
                        painter: _GpaRipplePainter(
                          origin: _rippleOrigin,
                          progress: Curves.easeOut.transform(
                            _rippleController.value,
                          ),
                          color: style.ripple,
                        ),
                      );
                    },
                  ),
                  Center(child: content),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (!widget.expand) return button;
    return SizedBox(width: double.infinity, child: button);
  }

  @override
  void dispose() {
    _rippleController.dispose();
    super.dispose();
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    required this.label,
    required this.icon,
    required this.state,
    required this.variant,
    required this.foregroundColor,
    required this.trailingIcon,
    required this.compact,
  });

  final String label;
  final IconData? icon;
  final GpaButtonState state;
  final _GpaButtonVariant variant;
  final Color foregroundColor;
  final bool trailingIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (state == GpaButtonState.loading) {
      return SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: foregroundColor,
        ),
      );
    }

    final resolvedIcon = state == GpaButtonState.success
        ? Icons.check_rounded
        : icon;
    if (variant == _GpaButtonVariant.icon) {
      return Icon(resolvedIcon, color: foregroundColor, size: 28);
    }

    final iconWidget = resolvedIcon == null
        ? null
        : Icon(resolvedIcon, color: foregroundColor, size: compact ? 21 : 24);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (iconWidget != null && !trailingIcon) ...[
          iconWidget,
          SizedBox(width: compact ? 6 : 12),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.button.copyWith(
              color: foregroundColor,
              fontSize: compact ? 15 : null,
            ),
          ),
        ),
        if (iconWidget != null && trailingIcon) ...[
          SizedBox(width: compact ? 6 : 12),
          iconWidget,
        ],
      ],
    );
  }
}

class _GpaButtonStyle {
  const _GpaButtonStyle({
    required this.background,
    required this.foreground,
    required this.border,
    required this.ripple,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final Color ripple;

  static _GpaButtonStyle resolve(
    _GpaButtonVariant variant,
    GpaButtonState state,
    bool enabled,
  ) {
    final filled =
        variant == _GpaButtonVariant.primary ||
        variant == _GpaButtonVariant.danger;
    if (!enabled || state == GpaButtonState.disabled) {
      return _GpaButtonStyle(
        background: filled
            ? AppColors.steel.withValues(alpha: 0.65)
            : AppColors.steel.withValues(alpha: 0.10),
        foreground: filled ? AppColors.pureWhite : AppColors.steel,
        border: AppColors.steel.withValues(alpha: 0.28),
        ripple: Colors.transparent,
      );
    }

    if (state == GpaButtonState.success) {
      return _GpaButtonStyle(
        background: filled ? AppColors.successGreen : AppColors.pureWhite,
        foreground: filled ? AppColors.pureWhite : AppColors.successGreen,
        border: AppColors.successGreen,
        ripple: AppColors.pureWhite.withValues(alpha: 0.10),
      );
    }

    return switch (variant) {
      _GpaButtonVariant.primary => _GpaButtonStyle(
        background: AppColors.gpaCrimson,
        foreground: AppColors.pureWhite,
        border: AppColors.gpaCrimson,
        ripple: AppColors.pureWhite.withValues(alpha: 0.11),
      ),
      _GpaButtonVariant.secondary => _GpaButtonStyle(
        background: AppColors.pureWhite,
        foreground: AppColors.gpaCrimson,
        border: AppColors.gpaCrimson.withValues(alpha: 0.72),
        ripple: AppColors.gpaCrimson.withValues(alpha: 0.07),
      ),
      _GpaButtonVariant.danger => _GpaButtonStyle(
        background: const Color(0xFFC9141D),
        foreground: AppColors.pureWhite,
        border: AppColors.brightCrimson,
        ripple: AppColors.pureWhite.withValues(alpha: 0.14),
      ),
      _GpaButtonVariant.icon => _GpaButtonStyle(
        background: AppColors.pureWhite,
        foreground: AppColors.carbon,
        border: AppColors.steel.withValues(alpha: 0.28),
        ripple: AppColors.gpaCrimson.withValues(alpha: 0.07),
      ),
    };
  }
}

class _GpaRipplePainter extends CustomPainter {
  const _GpaRipplePainter({
    required this.origin,
    required this.progress,
    required this.color,
  });

  final Offset origin;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || color.a == 0) return;

    final farthestX = math.max(origin.dx, size.width - origin.dx);
    final farthestY = math.max(origin.dy, size.height - origin.dy);
    final maxRadius = math.sqrt(
      (farthestX * farthestX) + (farthestY * farthestY),
    );
    final paint = Paint()
      ..color = color.withValues(alpha: color.a * (1 - progress));
    canvas.drawCircle(origin, maxRadius * progress, paint);
  }

  @override
  bool shouldRepaint(covariant _GpaRipplePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.origin != origin ||
        oldDelegate.color != color;
  }
}

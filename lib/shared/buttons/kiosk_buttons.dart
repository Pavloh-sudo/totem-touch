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

enum KioskButtonState { normal, pressed, loading, disabled, success }

class KioskPrimaryButton extends StatelessWidget {
  const KioskPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.state = KioskButtonState.normal,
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
  final KioskButtonState state;
  final bool expand;
  final SoundEffect sound;
  final bool unlockSound;
  final double height;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return _KioskButtonSurface(
      label: label,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _KioskButtonVariant.primary,
      expand: expand,
      sound: sound,
      unlockSound: unlockSound,
      height: height,
      trailingIcon: trailingIcon,
    );
  }
}

class KioskSecondaryButton extends StatelessWidget {
  const KioskSecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.state = KioskButtonState.normal,
    this.expand = false,
    this.sound = SoundEffect.tap,
    this.height = KioskConfiguration.primaryControlHeight,
    this.trailingIcon = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final KioskButtonState state;
  final bool expand;
  final SoundEffect sound;
  final double height;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return _KioskButtonSurface(
      label: label,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _KioskButtonVariant.secondary,
      expand: expand,
      sound: sound,
      height: height,
      trailingIcon: trailingIcon,
    );
  }
}

class KioskDangerButton extends StatelessWidget {
  const KioskDangerButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.state = KioskButtonState.normal,
    this.expand = false,
    this.sound = SoundEffect.warning,
    this.height = KioskConfiguration.primaryControlHeight,
    this.trailingIcon = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final KioskButtonState state;
  final bool expand;
  final SoundEffect sound;
  final double height;
  final bool trailingIcon;

  @override
  Widget build(BuildContext context) {
    return _KioskButtonSurface(
      label: label,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _KioskButtonVariant.danger,
      expand: expand,
      sound: sound,
      height: height,
      trailingIcon: trailingIcon,
    );
  }
}

class KioskIconButton extends StatelessWidget {
  const KioskIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.state = KioskButtonState.normal,
    this.sound = SoundEffect.tap,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final KioskButtonState state;
  final SoundEffect sound;

  @override
  Widget build(BuildContext context) {
    return _KioskButtonSurface(
      label: semanticLabel,
      icon: icon,
      onPressed: onPressed,
      state: state,
      variant: _KioskButtonVariant.icon,
      sound: sound,
      semanticLabel: semanticLabel,
    );
  }
}

enum _KioskButtonVariant { primary, secondary, danger, icon }

class _KioskButtonSurface extends StatefulWidget {
  const _KioskButtonSurface({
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
  final KioskButtonState state;
  final _KioskButtonVariant variant;
  final bool expand;
  final SoundEffect sound;
  final bool unlockSound;
  final String? semanticLabel;
  final double height;
  final bool trailingIcon;

  @override
  State<_KioskButtonSurface> createState() => _KioskButtonSurfaceState();
}

class _KioskButtonSurfaceState extends State<_KioskButtonSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleController;
  Offset _rippleOrigin = Offset.zero;
  bool _pressed = false;

  bool get _enabled {
    return widget.onPressed != null &&
        widget.state != KioskButtonState.disabled &&
        widget.state != KioskButtonState.loading;
  }

  bool get _visuallyPressed {
    return _pressed || widget.state == KioskButtonState.pressed;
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
    final style = _KioskButtonStyle.resolve(
      widget.variant,
      widget.state,
      _enabled,
    );
    final duration = _visuallyPressed ? AppMotion.touchDown : AppMotion.touchUp;
    final height = widget.variant == _KioskButtonVariant.icon
        ? compact
              ? KioskConfiguration.minimumTouchTarget
              : KioskConfiguration.iconControlSize
        : widget.height;
    final width = widget.variant == _KioskButtonVariant.icon ? height : null;
    final radius = BorderRadius.circular(
      widget.variant == _KioskButtonVariant.icon ? 18 : 18,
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
      padding: widget.variant == _KioskButtonVariant.icon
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
                    widget.variant == _KioskButtonVariant.danger && _enabled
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
                        painter: _KioskRipplePainter(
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
  final KioskButtonState state;
  final _KioskButtonVariant variant;
  final Color foregroundColor;
  final bool trailingIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (state == KioskButtonState.loading) {
      return SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: foregroundColor,
        ),
      );
    }

    final resolvedIcon = state == KioskButtonState.success
        ? Icons.check_rounded
        : icon;
    if (variant == _KioskButtonVariant.icon) {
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

class _KioskButtonStyle {
  const _KioskButtonStyle({
    required this.background,
    required this.foreground,
    required this.border,
    required this.ripple,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final Color ripple;

  static _KioskButtonStyle resolve(
    _KioskButtonVariant variant,
    KioskButtonState state,
    bool enabled,
  ) {
    final filled =
        variant == _KioskButtonVariant.primary ||
        variant == _KioskButtonVariant.danger;
    if (!enabled || state == KioskButtonState.disabled) {
      return _KioskButtonStyle(
        background: filled
            ? AppColors.steel.withValues(alpha: 0.65)
            : AppColors.steel.withValues(alpha: 0.10),
        foreground: filled ? AppColors.pureWhite : AppColors.steel,
        border: AppColors.steel.withValues(alpha: 0.28),
        ripple: Colors.transparent,
      );
    }

    if (state == KioskButtonState.success) {
      return _KioskButtonStyle(
        background: filled ? AppColors.successGreen : AppColors.pureWhite,
        foreground: filled ? AppColors.pureWhite : AppColors.successGreen,
        border: AppColors.successGreen,
        ripple: AppColors.pureWhite.withValues(alpha: 0.10),
      );
    }

    return switch (variant) {
      _KioskButtonVariant.primary => _KioskButtonStyle(
        background: AppColors.brandPrimary,
        foreground: AppColors.pureWhite,
        border: AppColors.brandPrimary,
        ripple: AppColors.pureWhite.withValues(alpha: 0.11),
      ),
      _KioskButtonVariant.secondary => _KioskButtonStyle(
        background: AppColors.pureWhite,
        foreground: AppColors.brandPrimary,
        border: AppColors.brandPrimary.withValues(alpha: 0.72),
        ripple: AppColors.brandPrimary.withValues(alpha: 0.07),
      ),
      _KioskButtonVariant.danger => _KioskButtonStyle(
        background: const Color(0xFFC9141D),
        foreground: AppColors.pureWhite,
        border: AppColors.brightCrimson,
        ripple: AppColors.pureWhite.withValues(alpha: 0.14),
      ),
      _KioskButtonVariant.icon => _KioskButtonStyle(
        background: AppColors.pureWhite,
        foreground: AppColors.carbon,
        border: AppColors.steel.withValues(alpha: 0.28),
        ripple: AppColors.brandPrimary.withValues(alpha: 0.07),
      ),
    };
  }
}

class _KioskRipplePainter extends CustomPainter {
  const _KioskRipplePainter({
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
  bool shouldRepaint(covariant _KioskRipplePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.origin != origin ||
        oldDelegate.color != color;
  }
}

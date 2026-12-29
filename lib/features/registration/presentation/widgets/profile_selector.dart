import 'package:flutter/material.dart';

import '../../../../core/audio/sound_effect.dart';
import '../../../../core/layout/kiosk_layout.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/visitor_registration.dart';
import '../../../../shared/buttons/kiosk_buttons.dart';

class ProfileSelector extends StatelessWidget {
  const ProfileSelector({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final VisitorProfile? selected;
  final ValueChanged<VisitorProfile> onSelected;

  @override
  Widget build(BuildContext context) {
    if (KioskLayoutScope.of(context).isCompact) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const spacing = 8.0;
          final buttonWidth = (constraints.maxWidth - (spacing * 2)) / 3;
          return SizedBox(
            height: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Soy', style: AppTypography.label),
                const SizedBox(height: 6),
                Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final profile in VisitorProfile.values)
                      SizedBox(
                        width: buttonWidth,
                        child: selected == profile
                            ? KioskPrimaryButton(
                                label: profile.label,
                                height: 56,
                                sound: SoundEffect.selection,
                                onPressed: () => onSelected(profile),
                              )
                            : KioskSecondaryButton(
                                label: profile.label,
                                height: 56,
                                sound: SoundEffect.selection,
                                onPressed: () => onSelected(profile),
                              ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    }

    return SizedBox(
      height: 80,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Soy', style: AppTypography.label),
          const SizedBox(height: 4),
          Expanded(
            child: Row(
              children: [
                for (
                  var index = 0;
                  index < VisitorProfile.values.length;
                  index++
                ) ...[
                  Expanded(
                    child: selected == VisitorProfile.values[index]
                        ? KioskPrimaryButton(
                            label: VisitorProfile.values[index].label,
                            height: 56,
                            sound: SoundEffect.selection,
                            onPressed: () =>
                                onSelected(VisitorProfile.values[index]),
                          )
                        : KioskSecondaryButton(
                            label: VisitorProfile.values[index].label,
                            height: 56,
                            sound: SoundEffect.selection,
                            onPressed: () =>
                                onSelected(VisitorProfile.values[index]),
                          ),
                  ),
                  if (index < VisitorProfile.values.length - 1)
                    const SizedBox(width: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

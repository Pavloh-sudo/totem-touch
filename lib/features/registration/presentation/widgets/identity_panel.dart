import 'package:flutter/material.dart';

import '../../../../core/animations/app_motion.dart';
import '../../../../core/audio/sound_effect.dart';
import '../../../../core/layout/kiosk_layout.dart';
import '../../../../data/models/visitor_registration.dart';
import '../../../../shared/buttons/kiosk_buttons.dart';
import '../../../../shared/inputs/kiosk_touch_field.dart';
import '../../../../shared/mascot/mascot.dart';
import 'profile_selector.dart';
import 'registration_heading.dart';

class IdentityPanel extends StatelessWidget {
  const IdentityPanel({
    required this.profile,
    required this.nameController,
    required this.nameFocus,
    required this.nameError,
    required this.nameValid,
    required this.organizationController,
    required this.organizationFocus,
    required this.organizationError,
    required this.identityValid,
    required this.onSelectProfile,
    required this.onNameTap,
    required this.onOrganizationTap,
    required this.onBack,
    required this.onContinue,
    super.key,
  });

  final VisitorProfile? profile;
  final TextEditingController nameController;
  final FocusNode nameFocus;
  final String? nameError;
  final bool nameValid;
  final TextEditingController organizationController;
  final FocusNode organizationFocus;
  final String? organizationError;
  final bool identityValid;
  final ValueChanged<VisitorProfile> onSelectProfile;
  final VoidCallback onNameTap;
  final VoidCallback onOrganizationTap;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final organizationLabel = profile?.organizationLabel;
    final showOrganization = profile != VisitorProfile.other;

    if (KioskLayoutScope.of(context).isCompact) {
      return SingleChildScrollView(
        child: Column(
          key: const ValueKey('registration-identity-panel'),
          children: [
            const RegistrationHeading(
              title: 'Primero, queremos conocerte.',
              subtitle:
                  'Déjanos tus datos para personalizar la información que encontrarás.',
              mascotState: MascotState.thinking,
            ),
            const SizedBox(height: 6),
            ProfileSelector(selected: profile, onSelected: onSelectProfile),
            const SizedBox(height: 10),
            KioskTouchField(
              controller: nameController,
              focusNode: nameFocus,
              label: 'Nombre',
              hint: 'Escribe tu nombre',
              errorText: nameError,
              isValid: nameValid,
              onTap: onNameTap,
            ),
            if (showOrganization) ...[
              const SizedBox(height: 4),
              KioskTouchField(
                key: ValueKey(organizationLabel ?? 'organization'),
                controller: organizationController,
                focusNode: organizationFocus,
                label: organizationLabel ?? 'Empresa / institución',
                hint: profile == null
                    ? 'Selecciona primero quién eres'
                    : 'Escribe el nombre',
                enabled: profile != null,
                errorText: organizationError,
                isValid: organizationController.text.trim().isNotEmpty,
                onTap: onOrganizationTap,
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: KioskSecondaryButton(
                    label: 'Volver',
                    icon: Icons.arrow_back_rounded,
                    height: 60,
                    sound: SoundEffect.back,
                    onPressed: onBack,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KioskPrimaryButton(
                    label: 'Continuar',
                    icon: Icons.arrow_forward_rounded,
                    trailingIcon: true,
                    height: 60,
                    sound: SoundEffect.selection,
                    onPressed: identityValid ? onContinue : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    }

    return Column(
      key: const ValueKey('registration-identity-panel'),
      children: [
        const RegistrationHeading(
          title: 'Primero, queremos conocerte.',
          subtitle:
              'Déjanos tus datos para personalizar la información que encontrarás.',
          mascotState: MascotState.thinking,
        ),
        const SizedBox(height: 8),
        ProfileSelector(selected: profile, onSelected: onSelectProfile),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KioskTouchField(
                controller: nameController,
                focusNode: nameFocus,
                label: 'Nombre',
                hint: 'Escribe tu nombre',
                errorText: nameError,
                isValid: nameValid,
                onTap: onNameTap,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AnimatedSwitcher(
                duration: AppMotion.standard,
                child: showOrganization
                    ? KioskTouchField(
                        key: ValueKey(organizationLabel ?? 'organization'),
                        controller: organizationController,
                        focusNode: organizationFocus,
                        label: organizationLabel ?? 'Empresa / institución',
                        hint: profile == null
                            ? 'Selecciona primero quién eres'
                            : 'Escribe el nombre',
                        enabled: profile != null,
                        errorText: organizationError,
                        isValid: organizationController.text.trim().isNotEmpty,
                        onTap: onOrganizationTap,
                      )
                    : const SizedBox(key: ValueKey('no-organization-field')),
              ),
            ),
          ],
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 170,
              child: KioskSecondaryButton(
                label: 'Volver',
                icon: Icons.arrow_back_rounded,
                height: 64,
                sound: SoundEffect.back,
                onPressed: onBack,
              ),
            ),
            SizedBox(
              width: 220,
              child: KioskPrimaryButton(
                label: 'Continuar',
                icon: Icons.arrow_forward_rounded,
                trailingIcon: true,
                height: 64,
                sound: SoundEffect.selection,
                onPressed: identityValid ? onContinue : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

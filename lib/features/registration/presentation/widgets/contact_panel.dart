import 'package:flutter/material.dart';

import '../../../../core/audio/sound_effect.dart';
import '../../../../core/layout/kiosk_layout.dart';
import '../../../../shared/buttons/kiosk_buttons.dart';
import '../../../../shared/inputs/kiosk_consent_checkbox.dart';
import '../../../../shared/inputs/kiosk_touch_field.dart';
import '../../../../shared/mascot/mascot.dart';
import 'registration_heading.dart';

class ContactPanel extends StatelessWidget {
  const ContactPanel({
    required this.emailController,
    required this.emailFocus,
    required this.emailError,
    required this.emailValid,
    required this.phoneController,
    required this.phoneFocus,
    required this.phoneError,
    required this.phoneValid,
    required this.acceptsInformation,
    required this.openingNextScreen,
    required this.contactValid,
    required this.onEmailTap,
    required this.onPhoneTap,
    required this.onConsentChanged,
    required this.onBack,
    required this.onContinue,
    super.key,
  });

  final TextEditingController emailController;
  final FocusNode emailFocus;
  final String? emailError;
  final bool emailValid;
  final TextEditingController phoneController;
  final FocusNode phoneFocus;
  final String? phoneError;
  final bool phoneValid;
  final bool acceptsInformation;
  final bool openingNextScreen;
  final bool contactValid;
  final VoidCallback onEmailTap;
  final VoidCallback onPhoneTap;
  final ValueChanged<bool> onConsentChanged;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    if (KioskLayoutScope.of(context).isCompact) {
      return SingleChildScrollView(
        child: Column(
          key: const ValueKey('registration-contact-panel'),
          children: [
            const RegistrationHeading(
              title: 'Queremos conocerte',
              subtitle: '¿Dónde podemos compartirte información?',
              mascotState: MascotState.guide,
            ),
            const SizedBox(height: 6),
            KioskTouchField(
              controller: emailController,
              focusNode: emailFocus,
              label: 'Correo electrónico',
              hint: 'nombre@correo.com',
              errorText: emailError,
              isValid: emailValid,
              onTap: onEmailTap,
            ),
            const SizedBox(height: 4),
            KioskTouchField(
              controller: phoneController,
              focusNode: phoneFocus,
              label: 'Teléfono',
              hint: '(614) 123-4567',
              errorText: phoneError,
              isValid: phoneValid,
              onTap: onPhoneTap,
            ),
            const SizedBox(height: 4),
            KioskConsentCheckbox(
              value: acceptsInformation,
              onChanged: onConsentChanged,
            ),
            const SizedBox(height: 12),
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
                    label: openingNextScreen ? 'Continuando' : 'Continuar',
                    icon: Icons.arrow_forward_rounded,
                    trailingIcon: true,
                    height: 60,
                    state: openingNextScreen
                        ? KioskButtonState.loading
                        : KioskButtonState.normal,
                    sound: SoundEffect.selection,
                    onPressed: contactValid && !openingNextScreen
                        ? onContinue
                        : null,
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
      key: const ValueKey('registration-contact-panel'),
      children: [
        const RegistrationHeading(
          title: 'Queremos conocerte',
          subtitle: '¿Dónde podemos compartirte información?',
          mascotState: MascotState.guide,
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: KioskTouchField(
                controller: emailController,
                focusNode: emailFocus,
                label: 'Correo electrónico',
                hint: 'nombre@correo.com',
                errorText: emailError,
                isValid: emailValid,
                onTap: onEmailTap,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: KioskTouchField(
                controller: phoneController,
                focusNode: phoneFocus,
                label: 'Teléfono',
                hint: '(614) 123-4567',
                errorText: phoneError,
                isValid: phoneValid,
                onTap: onPhoneTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        KioskConsentCheckbox(
          value: acceptsInformation,
          onChanged: onConsentChanged,
        ),
        const SizedBox(height: 12),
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
                label: openingNextScreen ? 'Continuando' : 'Continuar',
                icon: Icons.arrow_forward_rounded,
                trailingIcon: true,
                height: 64,
                state: openingNextScreen
                    ? KioskButtonState.loading
                    : KioskButtonState.normal,
                sound: SoundEffect.selection,
                onPressed: contactValid && !openingNextScreen
                    ? onContinue
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

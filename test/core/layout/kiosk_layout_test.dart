import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiosco_demo/core/layout/kiosk_layout.dart';

void main() {
  test('conserva exactamente el lienzo maestro de 1024 por 768', () {
    final layout = KioskLayoutData.resolve(const Size(1024, 768));

    expect(layout.formFactor, KioskFormFactor.standard);
    expect(layout.canvasSize, const Size(1024, 768));
    expect(layout.horizontalMargin, 48);
    expect(layout.bottomMargin, 36);
  });

  test('aprovecha monitores 16 por 9 sin deformar el diseño', () {
    final fullHd = KioskLayoutData.resolve(const Size(1920, 1080));
    final ultraHd = KioskLayoutData.resolve(const Size(3840, 2160));

    expect(fullHd.formFactor, KioskFormFactor.wide);
    expect(fullHd.canvasSize.height, 768);
    expect(fullHd.canvasSize.width, closeTo(1365.33, 0.01));
    expect(ultraHd.canvasSize, fullHd.canvasSize);
  });

  test('limita monitores ultrapanorámicos para conservar legibilidad', () {
    final layout = KioskLayoutData.resolve(const Size(3440, 1440));

    expect(layout.formFactor, KioskFormFactor.wide);
    expect(layout.canvasSize, const Size(1536, 768));
  });

  test('usa composición compacta en móvil vertical y horizontal', () {
    final portrait = KioskLayoutData.resolve(const Size(390, 844));
    final landscape = KioskLayoutData.resolve(const Size(844, 390));

    expect(portrait.formFactor, KioskFormFactor.compact);
    expect(portrait.canvasSize, const Size(390, 844));
    expect(portrait.isCompactLandscape, isFalse);
    expect(landscape.formFactor, KioskFormFactor.compact);
    expect(landscape.canvasSize, const Size(844, 390));
    expect(landscape.isCompactLandscape, isTrue);
    expect(landscape.effectiveHeaderHeight(188), 64);
  });
}

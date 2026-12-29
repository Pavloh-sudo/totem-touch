# Kiosco interactivo

Aplicación Flutter Web para el kiosco interactivo de demostración.

La interfaz se diseña primero para una pantalla táctil horizontal de **1024 × 768 px**. La base del proyecto mantiene separadas la aplicación, la configuración común, los datos, las funciones y los componentes reutilizables.

## Ejecutar el proyecto

```bash
flutter pub get
flutter run -d chrome
```

## Revisiones rápidas

```bash
flutter analyze
flutter test
flutter build web
```

## Organización

```text
lib/
├── app/       # Inicio, navegación y contenedor del kiosco
├── core/      # Tema, configuración y servicios comunes
├── data/      # Modelos, almacenamiento, repositorios y exportación
├── features/  # Pantallas separadas por función
└── shared/    # Controles y componentes reutilizables
```

La marca, los textos y los datos son de demostración. El logotipo está en `assets/branding`.

La tipografía Manrope y su licencia están alojadas localmente en `assets/fonts/manrope`; la aplicación no descarga fuentes ni imágenes desde un CDN.

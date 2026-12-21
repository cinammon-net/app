<p align="center">
  <img src="assets/icon/app-icon.png" alt="Cinammon" width="112">
</p>

<h1 align="center">App de Cinammon</h1>

<p align="center">
  Tu hosting, tu cuenta y la comunidad de Cinammon en una sola app nativa.<br>
  Android · Windows · macOS · Linux
</p>

<p align="center">
  <a href="https://github.com/cinammon-net/app/releases/latest"><img alt="Última versión" src="https://img.shields.io/github/v/release/cinammon-net/app?label=versi%C3%B3n&color=0090ff"></a>
  <a href="https://cinammon.net/app"><img alt="Descargar" src="https://img.shields.io/badge/descargar-cinammon.net%2Fapp-0090ff"></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white">
</p>

<p align="center">
  <img src="docs/capturas/ordenador-inicio.jpg" alt="La app en el ordenador" width="820">
</p>

<p align="center">
  <img src="docs/capturas/inicio.jpg" alt="Inicio" width="15%">
  <img src="docs/capturas/servidores.jpg" alt="Servidores" width="15%">
  <img src="docs/capturas/consola.jpg" alt="Consola" width="15%">
  <img src="docs/capturas/tickets.jpg" alt="Tickets" width="15%">
  <img src="docs/capturas/economia.jpg" alt="Economía" width="15%">
  <img src="docs/capturas/tienda.jpg" alt="Tienda" width="15%">
</p>

<p align="center"><sub>Inicio · Servidores · Consola · Tickets · Economía · Tienda (capturas con datos de ejemplo)</sub></p>

---

## Descargar

La forma más fácil es **[cinammon.net/app](https://cinammon.net/app)**, que detecta tu sistema. También tienes todos los instaladores en **[Releases](https://github.com/cinammon-net/app/releases)**, con su `SHA256SUMS.txt` para comprobarlos.

| Sistema | Archivo |
|---|---|
| Android | `Cinammon-<versión>.apk` |
| Windows | `Cinammon-<versión>-Setup.exe` (instalador) o `-Windows-portable.zip` |
| macOS (Apple Silicon e Intel) | `Cinammon_<versión>_universal.dmg` |
| Linux | `Cinammon_<versión>_amd64.AppImage` o `cinammon_<versión>_amd64.deb` |

La app avisa sola cuando hay una versión nueva.

## Qué puedes hacer

- **Servidores**: encender, apagar y reiniciar, consola en directo, archivos y uso de recursos.
- **Tienda y pagos**: planes, cinetas, rangos VIP, subir de plan y facturas.
- **Tickets**: chat con el equipo de soporte, con fotos y el aspecto de Discord.
- **Bots de Discord**: tus servidores, `/configurar`, comandos propios, música, radio, noticias y seguridad.
- **Economía**: cartera, mascotas, tradeos, Torre de Babel, tienda de roles, títulos y marcos.
- **Comunidad**: ranking, sugerencias y fallos con comentarios, partners, sorteos, eventos y Soy Cinammon.
- **Herramientas**: calculadora de precios, crear webs con IA, contraseñas guardadas, correos y claves SSH.
- **Gestión** (staff): usuarios, tickets y reportes según tu rol.
- **Temporadas**: colores, icono de la app y adornos que cambian con la estación y las fiestas (nieve en invierno, hojas en otoño…).
- **Avisos**: tickets, renovaciones y anuncios del equipo, como notificación.
- **Idiomas y países**: textos traducidos y precios en tu moneda.

## Compilar

Hace falta [Flutter](https://docs.flutter.dev/get-started/install) **3.50.3** (canal estable).

```bash
flutter pub get
flutter run                     # en el dispositivo o escritorio conectado
flutter test                    # pruebas
flutter analyze
```

Versiones para publicar:

```bash
flutter build apk --release     # Android (necesita android/key.properties y la clave de firma)
flutter build linux --release
flutter build windows --release
flutter build macos --release
```

Windows, macOS y Linux se compilan solos con **GitHub Actions** en cada push a `main` (`.github/workflows/`). Los instaladores quedan como artefactos de cada ejecución.

> La clave de firma de Android y `key.properties` **no** están en el repositorio ni deben subirse nunca.

## Estructura

```
lib/
  main.dart          arranque, menú y secciones
  api.dart           cliente de la API de panel.cinammon.net (/api/app/v1)
  ui.dart            colores, tema y piezas comunes (Box, Portada, Loader…)
  season.dart        colores de la temporada que manda el panel
  adornos.dart       adornos de temporada (hojas, nieve, pétalos…)
  nieve.dart         nieve sobre botones, insignias y banners, e icono de carga
  icono.dart         icono de la app con los colores de la temporada
  i18n.dart          traducciones (textos en textos.dart)
  update.dart        aviso de versión nueva (appVersion = versión de pubspec.yaml)
  screens/           una pantalla por sección
assets/              logos, iconos y letras (Inter y Orbitron)
test/                pruebas y capturas de referencia (test/capturas)
tool/                iconos, manifiesto y textos para traducir
```

## Publicar una versión

1. Sube la versión en `pubspec.yaml` y en `appVersion` de `lib/update.dart` (la prueba `test/version_test.dart` comprueba que coinciden).
2. Si has cambiado textos, ejecuta `cd tool/textos && dart run textos.dart`.
3. Haz commit en `main` empezando el mensaje por la versión (`1.9.1: …`) y espera a que terminen las Actions.
4. Copia los instaladores a la web de descargas y crea el release con sus archivos y `SHA256SUMS.txt`.

## Enlaces

- Web: [cinammon.net](https://cinammon.net) · Panel: [panel.cinammon.net](https://panel.cinammon.net) · Tienda: [billing.cinammon.net](https://billing.cinammon.net)
- Novedades: [changelog.cinammon.net](https://changelog.cinammon.net)
- Estado: [status.cinammon.net](https://status.cinammon.net)
